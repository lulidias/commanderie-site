-- =====================================================================
-- 2026-12-03 · Prestação de contas → Financeiro
-- 1) Nova categoria de receita "Eventos (fora do site)": dinheiro de evento
--    recebido fora das reservas do site (PIX direto, dinheiro no dia).
--    Diferente de "Eventos" (que vem das reservas e NÃO é somado das receitas,
--    para não contar em dobro), esta categoria ENTRA no caixa, no balanço,
--    no Painel de Indicadores e na Transparência.
-- 2) Coluna "fonte" em despesas e reembolso_gm: o botão "Lançar no Financeiro"
--    da prestação marca de onde veio cada lançamento ("prestfin:<id>:<linha>"),
--    para relançar sem duplicar.
-- 100% reexecutável.
-- =====================================================================
alter table public.despesas     add column if not exists fonte text;
alter table public.reembolso_gm add column if not exists fonte text;
alter table public.receitas     add column if not exists fonte text;

-- espelho do catNorm() do painel-conselho.html
create or replace function public.fin_cat_norm(p text)
returns text language sql immutable set search_path = public as $$
  select case
    when btrim(coalesce(p,'')) = '' then 'Outro'
    when lower(btrim(p)) like 'anuidade%' then 'Anuidade'
    when lower(btrim(p)) like 'eventos (fora%' then 'Eventos (fora do site)'
    when lower(btrim(p)) like 'evento%' then 'Eventos'
    when lower(btrim(p)) like 'doa%' then 'Doação'
    when lower(btrim(p)) like 'contribui%' then 'Contribuições'
    when lower(btrim(p)) like 'viage%' then 'Viagem'
    else btrim(p)
  end;
$$;

select fin_cat_norm('Eventos (fora do site)') as teste_fora, fin_cat_norm('Eventos') as teste_site;
