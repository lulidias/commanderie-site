-- =====================================================================
-- 2026-12-03 · Reembolso à Luli (mesma conta corrente do Grão-Mestre)
-- A tabela reembolso_gm passa a dizer A QUEM a Commanderie deve:
--   'manu' (Grão-Mestre, padrão — tudo o que já existe) ou 'luli'.
-- Acesso continua restrito a Manu e Luli (policies já existentes).
-- 100% reexecutável.
-- =====================================================================
alter table public.reembolso_gm add column if not exists pessoa text not null default 'manu';
do $$ begin
  if not exists (select 1 from pg_constraint where conname='reembolso_gm_pessoa_chk') then
    alter table public.reembolso_gm add constraint reembolso_gm_pessoa_chk check (pessoa in ('manu','luli'));
  end if;
end $$;
update public.reembolso_gm set pessoa='manu' where pessoa is null;

select pessoa,
       sum(case when tipo='reembolso' then -valor else valor end) as devido
  from public.reembolso_gm group by pessoa;
