-- =====================================================================
-- 2026-12-03 · Financeiro: só o Grão-Mestre (Manu) e a Luli lançam/editam/removem
-- Os demais do Conselho (e o contador) continuam VENDO tudo, mas não alteram.
-- Política RESTRITIVA: soma-se às regras atuais e exige is_admin_total()
-- para gravar diretamente nestas tabelas. Rodar 1 vez. Reexecutável.
-- =====================================================================
do $$
declare t text; op text;
begin
  foreach t in array array['despesas','receitas','reembolso_gm','balancetes'] loop
    if to_regclass('public.'||t) is not null then
      foreach op in array array['insert','update','delete'] loop
        execute format('drop policy if exists so_admin_%s on public.%I', op, t);
        if op = 'insert' then
          execute format('create policy so_admin_%s on public.%I as restrictive for insert to authenticated with check (public.is_admin_total())', op, t);
        else
          execute format('create policy so_admin_%s on public.%I as restrictive for %s to authenticated using (public.is_admin_total())', op, t, op);
        end if;
      end loop;
    end if;
  end loop;
end $$;
select 'ok: Financeiro só com Manu e Luli para alterar' as resultado;
