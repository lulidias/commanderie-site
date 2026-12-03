-- =====================================================================
-- 2026-12-03 · Conciliação com o banco
-- O Manu ou o Luli digitam o saldo do extrato (com a data); o site compara
-- com o "Saldo em conta (estimado)" e guarda o histórico das conferências.
-- Conselho e contador VEEM; só Manu e Luli gravam. 100% reexecutável.
-- =====================================================================
create table if not exists public.conciliacao_banco (
  id          bigserial primary key,
  data        date not null,
  saldo_banco numeric(12,2) not null,
  estimado    numeric(12,2),
  obs         text,
  criado_por  uuid default auth.uid(),
  created_at  timestamptz not null default now()
);
alter table public.conciliacao_banco enable row level security;

drop policy if exists conc_le on public.conciliacao_banco;
create policy conc_le on public.conciliacao_banco for select to authenticated
  using (public.is_conselho() or public.is_contador());
drop policy if exists conc_grava on public.conciliacao_banco;
create policy conc_grava on public.conciliacao_banco for all to authenticated
  using (public.is_admin_total()) with check (public.is_admin_total());

select 'ok: conciliação com o banco pronta' as resultado;
