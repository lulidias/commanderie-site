-- =====================================================================
-- 2026-12-09 · Livro de Ouro: leitura aberta pelo link
-- Quem recebe o link (WhatsApp) folheia todas as páginas já escritas,
-- mesmo sem login. Escrever continua só para Comendadores logados.
-- Páginas ocultadas pelo Conselho não aparecem.
-- 100% reexecutável.
-- =====================================================================

grant select on public.livro_ouro to anon;

drop policy if exists livro_ouro_le_publico on public.livro_ouro;
create policy livro_ouro_le_publico on public.livro_ouro for select to anon
  using ( not oculto );

select count(*) as paginas_visiveis from public.livro_ouro where not oculto;
