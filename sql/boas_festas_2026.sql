-- =====================================================================
-- 2026-12-23 · Cartão de Boas Festas (PT/FR) personalizado por membro
-- 1) Modelo de e-mail "boas_festas" (editável em Conselho > E-mails).
-- 2) Tabela festas_envios: registra a quem já foi enviado (e-mail/WhatsApp).
-- 3) RPC boas_festas_enviar(itens): só o Conselho; envia o e-mail a cada
--    membro escolhido com a saudação e o link do cartão dele.
-- Não apaga nada. 100% reexecutável. Corpo em entidades HTML.
-- =====================================================================

insert into public.email_modelos (chave,nome,assunto,titulo,corpo,cta_label,ordem) values
('boas_festas','Boas Festas - cartão de fim de ano (PT/FR)',
 'Boas Festas · Joyeuses Fêtes — Commanderie de Bordeaux',
 'Boas Festas · Joyeuses Fêtes',
 '<p><i>{nome},</i></p>'
 '<p>Neste fim de ano, erguemos as nossas ta&ccedil;as a voc&ecirc; e aos seus. Que o Natal traga a alegria das mesas partilhadas e que 2027 seja um grande mill&eacute;sime: rico em encontros, em amizade e em belos vinhos de Bordeaux.</p>'
 '<p style="color:#9c7c38;">Feliz Natal e um pr&oacute;spero Ano Novo!</p>'
 '<p style="text-align:center;color:#b08a3a;">&#10022;</p>'
 '<p><i>{nome_fr},</i></p>'
 '<p>En cette fin d&rsquo;ann&eacute;e, nous levons nos verres &agrave; vous et aux v&ocirc;tres. Que No&euml;l vous apporte la joie des tables partag&eacute;es et que 2027 soit un grand mill&eacute;sime&nbsp;: riche en rencontres, en amiti&eacute; et en beaux vins de Bordeaux.</p>'
 '<p style="color:#9c7c38;">Joyeux No&euml;l et tr&egrave;s belle ann&eacute;e 2027&nbsp;!</p>'
 '<p style="margin-top:18px;">Manu Brand&atilde;o, Gr&atilde;o-Mestre &middot; Grand Ma&icirc;tre<br>e os Mestres &middot; et les Ma&icirc;tres: Luli Dias, Leandro Almeida, Tito Dias, Abner Almeida, Jadir Engers</p>'
 '<p style="font-style:italic;color:#9c7c38;">Bordeaux, toujours Bordeaux.</p>',
 'Abrir o meu cartão · Ouvrir ma carte', 45)
on conflict (chave) do nothing;   -- não sobrescreve um texto já ajustado no painel

create table if not exists public.festas_envios(
  id bigserial primary key,
  membro_id uuid not null,
  canal text not null check (canal in ('email','whatsapp')),
  ano int not null default 2026,
  created_at timestamptz not null default now());
alter table public.festas_envios enable row level security;
drop policy if exists festas_envios_sel on public.festas_envios;
create policy festas_envios_sel on public.festas_envios for select to authenticated using (public.is_conselho());
drop policy if exists festas_envios_ins on public.festas_envios;
create policy festas_envios_ins on public.festas_envios for insert to authenticated with check (public.is_conselho());

-- itens = [{"id":"<uuid>","pt":"Caro Comendador Jaime","fr":"Cher Commandeur Jaime","link":"https://commanderiedebordeaux.com.br/boas-festas.html?..."}]
create or replace function public.boas_festas_enviar(p_itens jsonb)
returns integer language plpgsql security definer set search_path = public as $fn$
declare it jsonb; m record; n integer := 0; lk text;
begin
  if not public.is_conselho() then raise exception 'Apenas o Conselho pode enviar o cartão'; end if;
  for it in select * from jsonb_array_elements(coalesce(p_itens,'[]'::jsonb)) loop
    select id, nome, email into m from public.membros where id = (it->>'id')::uuid;
    if m.id is null or coalesce(m.email,'') = '' then continue; end if;
    lk := coalesce(it->>'link','');
    if lk not like 'https://commanderiedebordeaux.com.br/boas-festas.html%' then
      lk := 'https://commanderiedebordeaux.com.br/boas-festas.html';
    end if;
    perform public.enviar_modelo(m.email, 'boas_festas', jsonb_build_object(
      'nome',    left(coalesce(nullif(it->>'pt',''), 'Caro amigo'), 80),
      'nome_fr', left(coalesce(nullif(it->>'fr',''), 'Cher ami'), 80),
      'link',    lk));
    insert into public.festas_envios(membro_id, canal) values (m.id, 'email');
    n := n + 1;
  end loop;
  return n;
end $fn$;
grant execute on function public.boas_festas_enviar(jsonb) to authenticated;

select chave, assunto from public.email_modelos where chave = 'boas_festas';
