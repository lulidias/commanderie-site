-- =====================================================================
-- 2026-12-08 · Livro de Ouro (livro-de-ouro.html)
-- Livro virtual de depoimentos dos Comendadores: folheia como um livro,
-- e cada Comendador logado escreve a sua página.
-- Só depoimentos (não é registro de entronização nem de Capítulo).
-- O nome e o núcleo vêm do cadastro do membro (ninguém escreve em nome de outro).
-- O Conselho pode ocultar uma página. Cada um pode apagar a sua.
-- 100% reexecutável.
-- =====================================================================

create table if not exists public.livro_ouro (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null default auth.uid(),
  nome        text,
  nucleo      text,
  evento      text,
  texto       text not null,
  oculto      boolean not null default false,
  created_at  timestamptz not null default now()
);
create index if not exists livro_ouro_criado on public.livro_ouro (created_at);

alter table public.livro_ouro enable row level security;
revoke all on public.livro_ouro from anon;

drop policy if exists livro_ouro_le on public.livro_ouro;
create policy livro_ouro_le on public.livro_ouro for select to authenticated
  using ( not oculto or user_id = auth.uid() or public.is_conselho() );

drop policy if exists livro_ouro_escreve on public.livro_ouro;
create policy livro_ouro_escreve on public.livro_ouro for insert to authenticated
  with check ( user_id = auth.uid() and length(btrim(texto)) between 10 and 1500 );

drop policy if exists livro_ouro_edita on public.livro_ouro;
create policy livro_ouro_edita on public.livro_ouro for update to authenticated
  using ( user_id = auth.uid() or public.is_conselho() )
  with check ( length(btrim(texto)) between 10 and 1500 );

drop policy if exists livro_ouro_apaga on public.livro_ouro;
create policy livro_ouro_apaga on public.livro_ouro for delete to authenticated
  using ( user_id = auth.uid() or public.is_conselho() );

-- nome e núcleo sempre do cadastro do membro; só Comendadores escrevem
create or replace function public._livro_ouro_autor() returns trigger
language plpgsql security definer set search_path = public as $f$
declare m jsonb;
begin
  if tg_op = 'INSERT' then
    new.user_id := auth.uid();
    select to_jsonb(x) into m from public.membros x where x.user_id = auth.uid() limit 1;
    if m is null then raise exception 'O Livro de Ouro é escrito pelos Comendadores. Entre com o seu login de membro.'; end if;
    new.nome   := coalesce(nullif(btrim(m->>'nome'),''), new.nome);
    new.nucleo := nullif(btrim(coalesce(m->>'nucleo','')),'');
    new.oculto := false;
  else
    new.user_id := old.user_id; new.nome := old.nome; new.nucleo := old.nucleo; new.created_at := old.created_at;
    if not public.is_conselho() then new.oculto := old.oculto; end if;
  end if;
  new.texto  := btrim(new.texto);
  new.evento := nullif(btrim(coalesce(new.evento,'')),'');
  return new;
end $f$;
drop trigger if exists livro_ouro_autor on public.livro_ouro;
create trigger livro_ouro_autor before insert or update on public.livro_ouro
  for each row execute function public._livro_ouro_autor();

grant select, insert, update, delete on public.livro_ouro to authenticated;

select 'ok: Livro de Ouro pronto' as resultado;
