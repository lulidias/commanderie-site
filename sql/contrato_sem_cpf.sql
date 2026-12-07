-- =====================================================================
-- 2026-12-07 · Contrato das importadoras sem o CPF do representante
-- A assinatura passa a exigir só o nome completo do representante.
-- 100% reexecutável.
-- =====================================================================
create or replace function public.assinar_contrato_importadora(p jsonb)
returns jsonb language plpgsql security definer set search_path = public as $f$
declare v_imp text := nullif(p->>'importadora_id',''); v_insc uuid; v_id uuid; v_tok uuid; d jsonb := coalesce(p->'dados','{}'::jsonb);
begin
  if coalesce(btrim(p->>'assinado_nome'),'') = '' then
    raise exception 'Informe o nome completo do representante.'; end if;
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
          p->>'assinatura_img', btrim(p->>'assinado_nome'), nullif(public._so_digitos(p->>'assinado_cpf'),''), auth.uid(), left(p->>'user_agent',300))
  returning id, token into v_id, v_tok;
  perform public._contrato_contra_assinar(v_id);
  return jsonb_build_object('id', v_id, 'token', v_tok);
end $f$;

select 'ok: contrato sem CPF' as resultado;
