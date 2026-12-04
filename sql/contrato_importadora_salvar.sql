-- =====================================================================
-- 2026-12-04 (2) · Completar e SALVAR os dados do contrato sem assinar
-- Os dados vão para o cadastro da importadora (Painel das Importadoras) e
-- voltam preenchidos quando o contrato for aberto de novo.
-- =====================================================================
alter table public.importadoras add column if not exists representante_cpf   text;
alter table public.importadoras add column if not exists representante_cargo text;

create or replace function public.salvar_dados_contrato_importadora(p_imp text, d jsonb)
returns boolean language plpgsql security definer set search_path = public as $f$
declare i public.importadoras;
begin
  select * into i from public.importadoras where id::text = p_imp;
  if not found then raise exception 'Importadora não encontrada.'; end if;
  if not (public.is_conselho() or i.owner_user_id = auth.uid()) then raise exception 'Sem permissão.'; end if;
  update public.importadoras set
    razao_social        = coalesce(nullif(btrim(d->>'razao'),''), razao_social),
    cnpj                = coalesce(nullif(btrim(d->>'cnpj'),''), cnpj),
    endereco            = coalesce(nullif(btrim(d->>'endereco'),''), endereco),
    cidade              = coalesce(nullif(btrim(d->>'cidade'),''), cidade),
    responsavel_nome    = coalesce(nullif(btrim(d->>'representante'),''), responsavel_nome),
    representante_email = coalesce(nullif(btrim(d->>'email'),''), representante_email),
    representante_cpf   = coalesce(nullif(public._so_digitos(d->>'cpf'),''), representante_cpf),
    representante_cargo = coalesce(nullif(btrim(d->>'cargo'),''), representante_cargo)
  where id::text = p_imp;
  return true;
end $f$;
revoke all on function public.salvar_dados_contrato_importadora(text,jsonb) from public;
grant execute on function public.salvar_dados_contrato_importadora(text,jsonb) to authenticated;

select 'ok: salvar dados do contrato' as resultado;
