-- =====================================================================
-- 2026-12-09 · Indicações: o Grão-Mestre aprova direto pelo Painel do Conselho
-- O Grão-Mestre dá o aval no lugar do 2º padrinho e do Mestre; a indicação fica
-- "Avalizada" e segue o fluxo normal (Aprovar → capítulo → convite ao candidato).
-- Ninguém recebe e-mail pedindo aval. Só o Grão-Mestre pode usar.
-- 100% reexecutável.
-- =====================================================================

create or replace function public.gm_avalizar_direto(p_id uuid)
returns text language plpgsql security definer set search_path = public as $f$
declare ind record; sou_gm boolean;
begin
  select exists (select 1 from public.membros m
                  where m.user_id = auth.uid()
                    and lower(coalesce(m.grau,'')) not like '%honra%'
                    and (lower(coalesce(m.grau,'')) like 'gr%o%mestre%'
                         or lower(coalesce(m.grau,'')) like '%grand ma%tre%'))
    into sou_gm;
  if not sou_gm then return 'so_grao_mestre'; end if;
  select * into ind from public.indicacoes where id = p_id;
  if ind is null then return 'inexistente'; end if;
  if coalesce(ind.status,'') in ('Avalizada','Aprovado','Formulário enviado','Aguardando pagamento','Pago','Membro') then
    return 'ja_avalizada';
  end if;
  update public.indicacoes
     set padrinho2_ok = case when padrinho2_id is not null then 'Avalizado' else padrinho2_ok end,
         mestre_ok    = 'Avalizado',
         status       = 'Avalizada'
   where id = p_id;
  return 'Avalizada';
end $f$;
revoke all on function public.gm_avalizar_direto(uuid) from public, anon;
grant execute on function public.gm_avalizar_direto(uuid) to authenticated;

select 'ok: Grão-Mestre aprova direto' as resultado;
