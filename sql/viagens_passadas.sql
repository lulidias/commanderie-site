-- =====================================================================
-- 2026-12-08 · Viagens: separar Futuras e Passadas (painel-viagens.html)
-- Acrescenta o campo "situacao" (futura | passada) aos projetos de viagem
-- e cria as duas viagens que já aconteceram. Não apaga nada.
-- 100% reexecutável.
-- =====================================================================

alter table public.viagem_projetos add column if not exists situacao text not null default 'futura';
alter table public.viagem_projetos drop constraint if exists viagem_projetos_situacao_chk;
alter table public.viagem_projetos add constraint viagem_projetos_situacao_chk check (situacao in ('futura','passada'));

insert into public.viagem_projetos (titulo, subtitulo, ordem, situacao)
select 'Primeurs Bordeaux · Abril 2026', 'Semaine des Primeurs, 19 a 23 de abril de 2026', 10, 'passada'
 where not exists (select 1 from public.viagem_projetos where titulo ilike 'Primeurs Bordeaux%');
insert into public.viagem_projetos (titulo, subtitulo, ordem, situacao)
select 'De la Rive Droite à la Rive Gauche · Nov/Dez 2026', 'Visitas a châteaux de Bordeaux', 20, 'passada'
 where not exists (select 1 from public.viagem_projetos where titulo ilike 'De la Rive Droite%');

select situacao, titulo from public.viagem_projetos order by situacao desc, ordem;
