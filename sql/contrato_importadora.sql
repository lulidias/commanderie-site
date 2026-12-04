-- =====================================================================
-- 2026-12-04 · Contrato de Adesão das Importadoras Oficiais (assinatura no site)
-- A importadora assina na página contrato-importadora.html (PT · FR · EN):
--   · importadora nova: logo depois de enviar o comprovante do PIX na inscrição;
--   · importadora existente: pelo Painel do Importador (card Anuidade → Contrato).
-- A assinatura da Commanderie (Presidente + selo) entra sozinha quando a
-- importadora estiver aprovada e com a anuidade paga. A importadora recebe e-mail.
-- 100% reexecutável.
-- =====================================================================

create table if not exists public.importadora_contratos (
  id              uuid primary key default gen_random_uuid(),
  token           uuid not null default gen_random_uuid(),
  importadora_id  text,
  inscricao_id    uuid,
  idioma          text not null default 'pt',
  versao          text not null default '2026-12',
  cota            text,
  valor_eur       numeric,
  dados           jsonb not null default '{}'::jsonb,   -- razao, cnpj, endereco, cidade, representante, cpf, cargo, email
  texto_hash      text,
  assinatura_img  text,                                -- PNG (data URL) desenhado pelo representante
  assinado_nome   text,
  assinado_cpf    text,
  assinado_em     timestamptz not null default now(),
  assinado_por    uuid,
  user_agent      text,
  commanderie_em  timestamptz,
  created_at      timestamptz not null default now()
);
alter table public.importadora_contratos enable row level security;
revoke all on public.importadora_contratos from anon;

drop policy if exists contrato_le on public.importadora_contratos;
create policy contrato_le on public.importadora_contratos for select to authenticated
  using ( public.is_conselho()
          or exists (select 1 from public.importadoras i
                      where i.id::text = importadora_contratos.importadora_id and i.owner_user_id = auth.uid()) );
-- gravação só pelas funções abaixo

create or replace function public._so_digitos(t text) returns text language sql immutable as $f$
  select regexp_replace(coalesce(t,''), '\D', '', 'g');
$f$;

-- importadora ligada ao contrato (pelo id ou pelo CNPJ)
create or replace function public._contrato_importadora(c public.importadora_contratos)
returns public.importadoras language sql stable security definer set search_path = public as $f$
  select i.* from public.importadoras i
   where i.id::text = c.importadora_id
      or (public._so_digitos(i.cnpj) <> '' and public._so_digitos(i.cnpj) = public._so_digitos(c.dados->>'cnpj'))
   order by (i.id::text = c.importadora_id) desc
   limit 1;
$f$;

insert into public.email_modelos (chave,nome,assunto,titulo,corpo,cta_label,ordem) values
('contrato_importadora','Contrato da importadora assinado pelas duas partes',
 'Contrato de Ades&atilde;o &middot; Importadora Oficial &middot; Commanderie de Bordeaux',
 'Contrato assinado',
 '<p>Prezado(a) {nome},</p><p>O <b>Contrato de Ades&atilde;o ao Programa das Importadoras Oficiais</b> da {descricao} est&aacute; assinado pelas duas partes: a importadora e a Commanderie de Bordeaux do Brasil.</p><p>Clique no bot&atilde;o abaixo para ver o contrato e baix&aacute;-lo em PDF. Ele tamb&eacute;m fica dispon&iacute;vel no Painel do Importador.</p><p><i>Bordeaux, toujours Bordeaux!</i></p>',
 'Ver o contrato',60)
on conflict (chave) do update set assunto=excluded.assunto, titulo=excluded.titulo, corpo=excluded.corpo, cta_label=excluded.cta_label;

-- marca a assinatura da Commanderie (uma vez) e avisa a importadora por e-mail
create or replace function public._contrato_contra_assinar(p_id uuid)
returns void language plpgsql security definer set search_path = public as $f$
declare c public.importadora_contratos; i public.importadoras;
begin
  select * into c from public.importadora_contratos where id = p_id;
  if not found or c.commanderie_em is not null then return; end if;
  i := public._contrato_importadora(c);
  if i.id is null or not coalesce(i.anuidade_paga,false) then return; end if;
  update public.importadora_contratos
     set commanderie_em = now(), importadora_id = coalesce(importadora_id, i.id::text)
   where id = p_id;
  begin
    if coalesce(c.dados->>'email','') <> '' then
      perform public.enviar_modelo(c.dados->>'email', 'contrato_importadora', jsonb_build_object(
        'nome', coalesce(c.assinado_nome, c.dados->>'representante', ''),
        'descricao', coalesce(c.dados->>'razao', i.nome, 'importadora'),
        'link', 'https://commanderiedebordeaux.com.br/contrato-importadora.html?id='||c.id||'&k='||c.token));
    end if;
  exception when others then null; end;
end $f$;

-- 1) assinar (importadora nova, sem login, ou existente, logada no Painel do Importador)
create or replace function public.assinar_contrato_importadora(p jsonb)
returns jsonb language plpgsql security definer set search_path = public as $f$
declare v_imp text := nullif(p->>'importadora_id',''); v_insc uuid; v_id uuid; v_tok uuid; d jsonb := coalesce(p->'dados','{}'::jsonb);
begin
  if coalesce(btrim(p->>'assinado_nome'),'') = '' or length(public._so_digitos(p->>'assinado_cpf')) <> 11 then
    raise exception 'Informe o nome completo e o CPF do representante.'; end if;
  if coalesce(p->>'assinatura_img','') not like 'data:image/png;base64,%' or length(p->>'assinatura_img') > 600000 then
    raise exception 'Assinatura inválida.'; end if;
  if length(public._so_digitos(d->>'cnpj')) <> 14 or coalesce(btrim(d->>'razao'),'') = '' then
    raise exception 'Informe a razão social e o CNPJ da importadora.'; end if;
  if v_imp is not null and not ( public.is_conselho()
       or exists (select 1 from public.importadoras i where i.id::text = v_imp and i.owner_user_id = auth.uid()) ) then
    raise exception 'Sem permissão para assinar por esta importadora.'; end if;
  if v_imp is null then
    select id into v_insc from public.importadora_inscricoes
     where public._so_digitos(cnpj) = public._so_digitos(d->>'cnpj') or lower(btrim(email)) = lower(btrim(d->>'email'))
     order by created_at desc limit 1;
  end if;
  insert into public.importadora_contratos (importadora_id, inscricao_id, idioma, versao, cota, valor_eur, dados, texto_hash,
         assinatura_img, assinado_nome, assinado_cpf, assinado_por, user_agent)
  values (v_imp, v_insc, coalesce(nullif(p->>'idioma',''),'pt'), coalesce(nullif(p->>'versao',''),'2026-12'),
          p->>'cota', nullif(p->>'valor_eur','')::numeric, d, p->>'texto_hash',
          p->>'assinatura_img', btrim(p->>'assinado_nome'), public._so_digitos(p->>'assinado_cpf'), auth.uid(), left(p->>'user_agent',300))
  returning id, token into v_id, v_tok;
  perform public._contrato_contra_assinar(v_id);
  return jsonb_build_object('id', v_id, 'token', v_tok);
end $f$;

-- 2) ver um contrato (pelo link com token, ou logado como dono / Conselho)
create or replace function public.ver_contrato_importadora(p_id uuid, p_token uuid default null)
returns jsonb language plpgsql security definer set search_path = public as $f$
declare c public.importadora_contratos;
begin
  select * into c from public.importadora_contratos where id = p_id;
  if not found then return null; end if;
  if not ( (p_token is not null and c.token = p_token) or public.is_conselho()
           or exists (select 1 from public.importadoras i where i.id::text = c.importadora_id and i.owner_user_id = auth.uid()) ) then
    return null; end if;
  if c.commanderie_em is null then perform public._contrato_contra_assinar(c.id); select * into c from public.importadora_contratos where id = p_id; end if;
  return to_jsonb(c);
end $f$;

-- 3) Painel do Importador: o contrato desta importadora (ou os dados para preencher um novo)
create or replace function public.contrato_da_importadora(p_imp text)
returns jsonb language plpgsql security definer set search_path = public as $f$
declare i public.importadoras; c public.importadora_contratos;
begin
  select * into i from public.importadoras where id::text = p_imp;
  if not found then return null; end if;
  if not (public.is_conselho() or i.owner_user_id = auth.uid()) then return null; end if;
  select * into c from public.importadora_contratos
   where importadora_id = p_imp
      or (public._so_digitos(i.cnpj) <> '' and public._so_digitos(dados->>'cnpj') = public._so_digitos(i.cnpj))
   order by assinado_em desc limit 1;
  return jsonb_build_object('importadora', to_jsonb(i), 'contrato', case when c.id is null then null else jsonb_build_object('id',c.id,'token',c.token) end);
end $f$;

-- quando o Conselho confirma a anuidade, os contratos da importadora recebem a assinatura da Commanderie
create or replace function public._importadora_paga_contrato() returns trigger language plpgsql security definer set search_path = public as $f$
declare r record;
begin
  if coalesce(new.anuidade_paga,false) and not coalesce(old.anuidade_paga,false) then
    for r in select id from public.importadora_contratos
              where commanderie_em is null
                and (importadora_id = new.id::text
                     or (public._so_digitos(new.cnpj) <> '' and public._so_digitos(dados->>'cnpj') = public._so_digitos(new.cnpj))) loop
      perform public._contrato_contra_assinar(r.id);
    end loop;
  end if;
  return new;
end $f$;
drop trigger if exists importadora_paga_contrato on public.importadoras;
create trigger importadora_paga_contrato after update of anuidade_paga on public.importadoras
  for each row execute function public._importadora_paga_contrato();

revoke all on function public.assinar_contrato_importadora(jsonb), public.ver_contrato_importadora(uuid,uuid), public.contrato_da_importadora(text) from public;
grant execute on function public.assinar_contrato_importadora(jsonb), public.ver_contrato_importadora(uuid,uuid) to anon, authenticated;
grant execute on function public.contrato_da_importadora(text) to authenticated;
revoke all on function public._contrato_contra_assinar(uuid), public._contrato_importadora(public.importadora_contratos) from public, anon, authenticated;

select 'ok: contrato das importadoras pronto' as resultado;
