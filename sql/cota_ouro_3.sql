-- =====================================================================
-- 2026-12-04 · Importadoras Oficiais: Cota Ouro = 3 Comendadores + 3 Embaixadas por ano
-- (Prata continua 1 + 1). Indicação extra de Comendador: R$ 1.000, paga pela
-- importadora; do 2º ano em diante o indicado paga € 200/ano.
-- 1) Atualiza as importadoras Ouro já cadastradas.
-- 2) Gatilho: ao criar a importadora ou ao TROCAR o plano, a cota acompanha
--    (Ouro 3/3, Prata 1/1). Ajustes manuais da cota continuam valendo.
-- 100% reexecutável.
-- =====================================================================
update public.importadoras
   set cota_membros = 3, cota_restaurantes = 3
 where coalesce(plano,'Ouro') = 'Ouro'
   and (coalesce(cota_membros,2) < 3 or coalesce(cota_restaurantes,2) < 3);

create or replace function public._importadora_cota_plano()
returns trigger language plpgsql as $f$
begin
  if tg_op = 'INSERT' or new.plano is distinct from old.plano then
    new.cota_membros      := case when new.plano = 'Prata' then 1 else 3 end;
    new.cota_restaurantes := case when new.plano = 'Prata' then 1 else 3 end;
  end if;
  return new;
end $f$;

drop trigger if exists importadora_cota_plano on public.importadoras;
create trigger importadora_cota_plano before insert or update of plano on public.importadoras
  for each row execute function public._importadora_cota_plano();

select nome, plano, cota_membros, cota_restaurantes from public.importadoras order by nome;
