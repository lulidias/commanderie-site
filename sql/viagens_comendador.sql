-- =====================================================================
-- 2026-12-10 · Viagens: passadas vão sozinhas para o Painel do Comendador
-- 1) Campo "data_fim" (data de término) nos projetos de viagem.
--    No dia seguinte à data, a viagem conta como PASSADA automaticamente.
-- 2) Membros (logados e cadastrados em "membros") podem VER as viagens
--    passadas e os seus arquivos. Só ver: alterar continua só o Conselho.
-- 3) Acerta as datas das duas viagens existentes.
-- Não apaga nada. 100% reexecutável.
-- =====================================================================

alter table public.viagem_projetos add column if not exists data_fim date;

-- a viagem já aconteceu? (marcada como passada OU data de término antes de hoje, hora de Brasília)
create or replace function public.viagem_passou(p_id uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from public.viagem_projetos v
     where v.id = p_id
       and (v.situacao = 'passada'
            or (v.data_fim is not null and v.data_fim < (now() at time zone 'America/Sao_Paulo')::date)));
$$;

-- é membro da Commanderie (ou do Conselho)?
create or replace function public.viagem_eh_membro()
returns boolean language sql stable security definer set search_path = public as $$
  select public.is_conselho()
      or exists (select 1 from public.membros m where m.user_id = auth.uid());
$$;

grant execute on function public.viagem_passou(uuid) to authenticated;
grant execute on function public.viagem_eh_membro() to authenticated;

-- leitura pelos membros: só viagens passadas
drop policy if exists viagem_projetos_membros_le on public.viagem_projetos;
create policy viagem_projetos_membros_le on public.viagem_projetos for select to authenticated
  using (public.viagem_eh_membro() and public.viagem_passou(id));

drop policy if exists viagem_arquivos_membros_le on public.viagem_arquivos;
create policy viagem_arquivos_membros_le on public.viagem_arquivos for select to authenticated
  using (public.viagem_eh_membro() and public.viagem_passou(projeto_id));

-- arquivos no storage: a primeira pasta do caminho é o id da viagem
drop policy if exists "viagens projetos membros le" on storage.objects;
create policy "viagens projetos membros le" on storage.objects for select to authenticated
  using (
    bucket_id = 'viagens-projetos'
    and case when split_part(name, '/', 1) ~ '^[0-9a-fA-F-]{36}$'
             then public.viagem_eh_membro() and public.viagem_passou(split_part(name, '/', 1)::uuid)
             else false end
  );

-- datas das viagens existentes
update public.viagem_projetos set data_fim = date '2026-04-23'
 where titulo ilike 'Primeurs Bordeaux%' and data_fim is null;
-- dezembro ainda não aconteceu (14 a 22/12): volta para Futuras e passa sozinha em 23/12
update public.viagem_projetos set data_fim = date '2026-12-22', situacao = 'futura'
 where titulo ilike 'De la Rive Droite%' and data_fim is null;

select titulo, situacao, data_fim, public.viagem_passou(id) as ja_passou
  from public.viagem_projetos order by ja_passou, ordem;
