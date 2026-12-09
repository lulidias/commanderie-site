-- =====================================================================
-- 2026-12-09 · Livro de Ouro: data do momento
-- Cada página pode ter a data do momento lembrado (ex.: a inauguração em
-- 14/11/2025). Sem ela, vale a data em que a página foi escrita.
-- Já acerta a página do Grand Maître: Inauguração da Commanderie, 14/11/2025.
-- 100% reexecutável.
-- =====================================================================

alter table public.livro_ouro add column if not exists data_evento date;

update public.livro_ouro
   set data_evento = date '2025-11-14',
       evento = nullif(btrim(regexp_replace(evento, '\s*14/11/2025\s*', ' ', 'g')), '')
 where nome ilike 'Manu Brand%' and evento ilike '%inaugura%';

select nome, evento, data_evento from public.livro_ouro order by created_at;
