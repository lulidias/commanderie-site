-- =====================================================================
-- 2026-12-23 · Boas Festas: e-mail em azul (como o cartão), estrelas animadas no topo, saudação PT/FR juntas
-- Corrige o "{nome_fr}" que aparecia no e-mail. Assinaturas dos Mestres em imagem
-- (sem a do Mestre que recebe). Só atualiza o modelo e a função de envio. 100% reexecutável.
-- =====================================================================
update public.email_modelos set
  assunto = 'Boas Festas · Joyeuses Fêtes — Commanderie de Bordeaux',
  titulo  = 'Boas Festas · Joyeuses Fêtes',
  corpo   = '<table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="background:#121a38;border:1px solid #b08a3a;border-radius:6px;"><tr><td style="padding:6px;"><table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="border:1px solid #6f5a2c;border-radius:4px;"><tr><td style="padding:0;"><img src="https://commanderiedebordeaux.com.br/img/email-boas-festas.gif" width="100%" alt="Boas Festas &amp; Joyeuses F&#234;tes &#8212; Commanderie de Bordeaux do Brasil" style="display:block;border:0;width:100%;max-width:100%;height:auto;border-radius:3px 3px 0 0;"></td></tr><tr><td align="center" style="font-family:Georgia,serif;font-style:italic;font-size:20px;color:#f6e7bd;padding:12px 26px 6px;">{nome},</td></tr><tr><td align="center" style="font-family:Georgia,serif;font-size:16px;line-height:1.6;color:#e9dfc6;padding:4px 30px;">Neste fim de ano, erguemos as nossas ta&#231;as a voc&#234; e aos seus. Que o Natal traga a alegria das mesas partilhadas e que 2027 seja um grande mill&#233;sime: rico em encontros, em amizade e em belos vinhos de Bordeaux.</td></tr><tr><td align="center" style="font-family:Georgia,serif;font-size:13px;letter-spacing:2px;color:#d2b26a;padding:10px 26px 4px;">FELIZ NATAL E UM PR&#211;SPERO ANO NOVO!</td></tr><tr><td align="center" style="color:#d2b26a;font-size:14px;padding:14px 0;">&#10022;</td></tr><tr><td align="center" style="font-family:Georgia,serif;font-size:16px;line-height:1.6;color:#e9dfc6;padding:0 30px;" lang="fr">En cette fin d&#8217;ann&#233;e, nous levons nos verres &#224; vous et aux v&#244;tres. Que No&#235;l vous apporte la joie des tables partag&#233;es et que 2027 soit un grand mill&#233;sime : riche en rencontres, en amiti&#233; et en beaux vins de Bordeaux.</td></tr><tr><td align="center" style="font-family:Georgia,serif;font-size:13px;letter-spacing:2px;color:#d2b26a;padding:10px 26px 4px;">JOYEUX NO&#203;L ET TR&#200;S BELLE ANN&#201;E 2027 !</td></tr><tr><td align="center" style="padding:26px 20px 0;"><img src="https://commanderiedebordeaux.com.br/img/assinatura-manu-ouro.png" width="170" alt="Manu B." style="display:block;border:0;width:170px;height:auto;"></td></tr><tr><td align="center" style="font-family:Georgia,serif;font-size:15px;letter-spacing:2px;color:#f6e7bd;padding:4px 20px 0;">MANU BRAND&#195;O</td></tr><tr><td align="center" style="font-family:Georgia,serif;font-size:14px;color:#e9dfc6;padding:2px 20px 0;">Gr&#227;o-Mestre</td></tr>[[MESTRES]]<tr><td align="center" style="font-family:Georgia,serif;font-size:13px;letter-spacing:4px;color:#e7cf8f;padding:24px 20px 30px;">&#8212; BORDEAUX, TOUJOURS BORDEAUX &#8212;</td></tr></table></td></tr></table>',
  cta_label = 'Abrir o meu cartão · Ouvrir ma carte'
where chave = 'boas_festas';

-- Bloco das assinaturas dos Mestres (sem a do Mestre que recebe: p_sem = 0..4, ou -1)
create or replace function public._bf_mestres(p_sem int)
returns text language plpgsql immutable as $fn$
declare
  nm text[] := array['Luli Dias','Leandro Almeida','Tito Dias','Abner Almeida','Jadir Engers'];
  fi text[] := array['luli','leandro','tito','abner','jadir'];
  nu text[] := array['S&#227;o Paulo','Rio de Janeiro','Recife','Curitiba','Porto Alegre'];
  i int; h text; alt int;
begin
  h := '<tr><td align="center" style="padding:18px 20px 0;"><div style="border-top:1px solid #4a3f26;height:12px;line-height:12px;font-size:1px;">&nbsp;</div>';
  for i in 1..5 loop
    if i-1 = coalesce(p_sem,-1) then continue; end if;
    alt := case when fi[i]='jadir' then 46 else 36 end;
    h := h || '<div style="display:inline-block;vertical-align:top;width:150px;margin:6px 4px;text-align:center;">'
        || '<img src="https://commanderiedebordeaux.com.br/img/assinatura-' || fi[i] || '-ouro.png" height="' || alt || '" alt="" style="display:block;border:0;margin:0 auto;height:' || alt || 'px;width:auto;max-width:150px;">'
        || '<div style="font-family:Georgia,serif;font-size:12px;letter-spacing:1.5px;color:#f6e7bd;padding-top:4px;">' || upper(nm[i]) || '</div>'
        || '<div style="font-family:Georgia,serif;font-size:13px;color:#e9dfc6;">Mestre</div>'
        || '<div style="font-family:Georgia,serif;font-style:italic;font-size:12.5px;color:#cbbf9f;">' || nu[i] || '</div></div>';
  end loop;
  return h || '</td></tr>';
end $fn$;

-- itens = [{"id":"<uuid>","pt":"Caro Comendador Jaime","fr":"Cher Commandeur Jaime","sem":-1,"link":"https://commanderiedebordeaux.com.br/boas-festas.html?..."}]
-- Monta o e-mail de cada um num modelo auxiliar ("boas_festas_envio") e envia.
create or replace function public.boas_festas_enviar(p_itens jsonb)
returns integer language plpgsql security definer set search_path = public as $fn$
declare it jsonb; m record; n integer := 0; lk text; base public.email_modelos; sem int;
begin
  if not public.is_conselho() then raise exception 'Apenas o Conselho pode enviar o cartão'; end if;
  select * into base from public.email_modelos where chave = 'boas_festas';
  if base.chave is null then raise exception 'Modelo boas_festas não encontrado: rode o SQL boas_festas_2026.sql'; end if;
  for it in select * from jsonb_array_elements(coalesce(p_itens,'[]'::jsonb)) loop
    select id, nome, email into m from public.membros where id = (it->>'id')::uuid;
    if m.id is null or coalesce(m.email,'') = '' then continue; end if;
    lk := coalesce(it->>'link','');
    if lk not like 'https://commanderiedebordeaux.com.br/boas-festas.html%' then
      lk := 'https://commanderiedebordeaux.com.br/boas-festas.html';
    end if;
    sem := coalesce(nullif(it->>'sem','')::int, -1);
    insert into public.email_modelos (chave,nome,assunto,titulo,corpo,cta_label,ordem)
    values ('boas_festas_envio','Boas Festas (uso interno do envio — não editar)',base.assunto,base.titulo,
            replace(base.corpo,'[[MESTRES]]',public._bf_mestres(sem)),base.cta_label,999)
    on conflict (chave) do update set assunto=excluded.assunto, titulo=excluded.titulo, corpo=excluded.corpo, cta_label=excluded.cta_label;
    perform public.enviar_modelo(m.email, 'boas_festas_envio', jsonb_build_object(
      'nome', left(coalesce(nullif(it->>'pt',''), 'Caro amigo') || ' · ' || coalesce(nullif(it->>'fr',''), 'Cher ami'), 160),
      'link', lk));
    insert into public.festas_envios(membro_id, canal) values (m.id, 'email');
    n := n + 1;
  end loop;
  return n;
end $fn$;
grant execute on function public.boas_festas_enviar(jsonb) to authenticated;

select chave, assunto, length(corpo) as tamanho from public.email_modelos where chave = 'boas_festas';
