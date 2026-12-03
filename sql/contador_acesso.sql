-- =====================================================================
-- 2026-12-03 · Acesso de CONTADOR (somente leitura do Financeiro)
-- Membro marcado com acesso_contador vê o Financeiro do Painel do Conselho
-- (números, anexos, PDFs, histórico), sem poder alterar nada.
-- O Grão-Mestre (administrador total) liga/desliga na página Membros.
-- Rodar 1 vez no SQL Editor. Reexecutável.
-- =====================================================================
alter table public.membros add column if not exists acesso_contador boolean not null default false;

create or replace function public.is_contador()
returns boolean language sql stable security definer set search_path=public as $f$
  select exists (select 1 from public.membros where user_id = auth.uid() and coalesce(acesso_contador,false));
$f$;
grant execute on function public.is_contador() to authenticated;

create or replace function public.definir_acesso_contador(p_membro uuid, p_ativo boolean)
returns void language plpgsql security definer set search_path=public as $f$
begin
  if not public.is_admin_total() then raise exception 'Apenas o administrador total'; end if;
  update public.membros set acesso_contador = coalesce(p_ativo,false) where id = p_membro;
end $f$;
grant execute on function public.definir_acesso_contador(uuid,boolean) to authenticated;

-- leitura (SELECT) para o contador nas tabelas que o Financeiro usa — só leitura, nenhuma escrita
do $$
declare t text;
begin
  foreach t in array array['despesas','receitas','membros','eventos','evento_rsvp','parametros','anuidade_comprovantes',
                           'fin_historico','reembolso_gm','adega_compras','adega_vinhos','adega_saidas','adega_saida_itens',
                           'importadoras','balancetes','eventos_cortesia','evento_presenca','inst_presencas','estoque'] loop
    if to_regclass('public.'||t) is not null then
      execute format('drop policy if exists contador_le on public.%I', t);
      execute format('create policy contador_le on public.%I for select to authenticated using (public.is_contador())', t);
    end if;
  end loop;
end $$;

select 'ok: acesso de contador pronto' as resultado;
