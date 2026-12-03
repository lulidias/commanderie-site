-- =====================================================================
-- 2026-12-03 · Financeiro: "Presidência" no lugar de "Grão-Mestre"
-- Renomeia a categoria das despesas de juros já lançadas, para que
-- Financeiro, balanço e Transparência mostrem o mesmo nome.
-- 100% reexecutável.
-- =====================================================================
update public.despesas
   set categoria = 'Juros e encargos (limite da Presidência)'
 where categoria = 'Juros e encargos (limite do Grão-Mestre)';

update public.reembolso_gm
   set descricao = replace(descricao, 'Despesa paga pelo Grão-Mestre:', 'Despesa paga pelo Manu:')
 where descricao like 'Despesa paga pelo Grão-Mestre:%';

select categoria, count(*), sum(valor) from public.despesas
 where categoria ilike 'Juros e encargos%' group by categoria;
