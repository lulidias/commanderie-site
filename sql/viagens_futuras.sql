-- =====================================================================
-- 2026-12-08 · Viagens futuras (Painel do Conselho → painel-viagens.html)
-- Projetos de viagem (ex.: Maio 2027 · Bordeaux; 2028 · Roteiro 1855)
-- com vídeos e documentos. Só o Conselho vê e envia.
-- Arquivos no bucket privado "viagens-projetos".
-- 100% reexecutável.
-- =====================================================================

create table if not exists public.viagem_projetos (
  id          uuid primary key default gen_random_uuid(),
  titulo      text not null,
  subtitulo   text,
  ordem       int  not null default 0,
  created_at  timestamptz not null default now()
);

create table if not exists public.viagem_arquivos (
  id          uuid primary key default gen_random_uuid(),
  projeto_id  uuid not null references public.viagem_projetos(id) on delete cascade,
  titulo      text not null,
  tipo        text not null default 'outro',   -- video | pdf | html | imagem | outro
  path        text not null,
  mime        text,
  tamanho     bigint,
  ordem       int  not null default 0,
  criado_por  uuid default auth.uid(),
  created_at  timestamptz not null default now()
);

alter table public.viagem_projetos enable row level security;
alter table public.viagem_arquivos enable row level security;
revoke all on public.viagem_projetos, public.viagem_arquivos from anon;

drop policy if exists viagem_projetos_conselho on public.viagem_projetos;
create policy viagem_projetos_conselho on public.viagem_projetos for all to authenticated
  using (public.is_conselho()) with check (public.is_conselho());

drop policy if exists viagem_arquivos_conselho on public.viagem_arquivos;
create policy viagem_arquivos_conselho on public.viagem_arquivos for all to authenticated
  using (public.is_conselho()) with check (public.is_conselho());

-- bucket privado
insert into storage.buckets (id, name, public) values ('viagens-projetos','viagens-projetos', false)
on conflict (id) do nothing;

drop policy if exists "viagens projetos conselho le" on storage.objects;
create policy "viagens projetos conselho le" on storage.objects for select to authenticated
  using (bucket_id = 'viagens-projetos' and public.is_conselho());
drop policy if exists "viagens projetos conselho envia" on storage.objects;
create policy "viagens projetos conselho envia" on storage.objects for insert to authenticated
  with check (bucket_id = 'viagens-projetos' and public.is_conselho());
drop policy if exists "viagens projetos conselho apaga" on storage.objects;
create policy "viagens projetos conselho apaga" on storage.objects for delete to authenticated
  using (bucket_id = 'viagens-projetos' and public.is_conselho());

-- os dois primeiros projetos
insert into public.viagem_projetos (titulo, subtitulo, ordem)
select 'Maio 2027 · Bordeaux', 'Viagem Maio 2027 Bordeaux', 10
 where not exists (select 1 from public.viagem_projetos where titulo ilike 'Maio 2027%');
insert into public.viagem_projetos (titulo, subtitulo, ordem)
select '2028 · Roteiro 1855', 'Os Grands Crus Classés de 1855', 20
 where not exists (select 1 from public.viagem_projetos where titulo ilike '2028%');

select titulo, ordem from public.viagem_projetos order by ordem;
