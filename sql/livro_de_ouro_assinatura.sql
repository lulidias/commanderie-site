-- =====================================================================
-- 2026-12-09 · Livro de Ouro: assinatura livre + título + editar a própria página
-- Cada Comendador escolhe como o nome aparece (ex.: "Manu Brandao") e pode
-- acrescentar um título (ex.: "Grão-Mestre"). Continua só para Comendadores logados;
-- o núcleo segue vindo do cadastro. Cada um edita/apaga só a sua página.
-- 100% reexecutável.
-- =====================================================================

alter table public.livro_ouro add column if not exists titulo text;

create or replace function public._livro_ouro_autor() returns trigger
language plpgsql security definer set search_path = public as $f$
declare m jsonb;
begin
  if tg_op = 'INSERT' then
    new.user_id := auth.uid();
    select to_jsonb(x) into m from public.membros x where x.user_id = auth.uid() limit 1;
    if m is null then raise exception 'O Livro de Ouro é escrito pelos Comendadores. Entre com o seu login de membro.'; end if;
    new.nome   := coalesce(nullif(btrim(coalesce(new.nome,'')),''), nullif(btrim(m->>'nome'),''));
    new.nucleo := nullif(btrim(coalesce(m->>'nucleo','')),'');
    new.oculto := false;
  else
    new.user_id := old.user_id; new.nucleo := old.nucleo; new.created_at := old.created_at;
    if not public.is_conselho() then new.oculto := old.oculto; end if;
    new.nome := coalesce(nullif(btrim(coalesce(new.nome,'')),''), old.nome);
  end if;
  new.nome   := left(new.nome, 80);
  new.titulo := left(nullif(btrim(coalesce(new.titulo,'')),''), 60);
  new.texto  := btrim(new.texto);
  new.evento := nullif(btrim(coalesce(new.evento,'')),'');
  return new;
end $f$;

select 'ok: assinatura do Livro de Ouro pronta' as resultado;
