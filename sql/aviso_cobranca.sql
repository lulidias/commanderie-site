-- =====================================================================
-- 2026-12-07 · Aviso de cobrança das importadoras (antes do pagamento)
-- Documento informativo (não é fatura nem nota fiscal: a Commanderie não
-- emite fatura). Depois do pagamento, o Conselho envia o recibo, como hoje.
-- 100% reexecutável.
-- =====================================================================
insert into public.email_modelos (chave,nome,assunto,titulo,corpo,cta_label,ordem) values
('aviso_cobranca_importadora','Aviso de cobrança da anuidade (importadora)',
 'Aviso de cobran&ccedil;a &middot; Anuidade {evento} &middot; Commanderie de Bordeaux',
 'Aviso de cobran&ccedil;a',
 '<p>Prezado(a) {nome},</p><p>Segue o <b>aviso de cobran&ccedil;a da cotiza&ccedil;&atilde;o {evento}</b> da {descricao} no Programa das Importadoras Oficiais da Commanderie de Bordeaux do Brasil.</p><p>Clique no bot&atilde;o abaixo para ver o valor em reais pelo c&acirc;mbio do dia e pagar por PIX (QR Code ou copia e cola).</p><p style="font-size:12px;color:#7d7461;">Documento informativo: n&atilde;o &eacute; fatura nem nota fiscal. A Commanderie &eacute; uma associa&ccedil;&atilde;o sem fins lucrativos e n&atilde;o emite fatura. Ap&oacute;s a confirma&ccedil;&atilde;o do pagamento, enviamos o recibo.</p><p><i>Bordeaux, toujours Bordeaux!</i></p>',
 'Ver o aviso e pagar',62)
on conflict (chave) do update set assunto=excluded.assunto, titulo=excluded.titulo, corpo=excluded.corpo, cta_label=excluded.cta_label;

create or replace function public.enviar_aviso_cobranca(p_email text, p_nome text, p_razao text, p_ano text, p_link text)
returns boolean language plpgsql security definer set search_path = public as $f$
begin
  if not public.is_conselho() then raise exception 'Só o Conselho envia o aviso.'; end if;
  if coalesce(p_email,'') !~ '^[^@\s]+@[^@\s]+\.[^@\s]+$' then raise exception 'E-mail inválido.'; end if;
  if coalesce(p_link,'') not like 'https://commanderiedebordeaux.com.br/aviso-cobranca.html%' then raise exception 'Link inválido.'; end if;
  perform public.enviar_modelo(btrim(p_email), 'aviso_cobranca_importadora', jsonb_build_object(
    'nome', coalesce(nullif(btrim(p_nome),''),'representante'), 'descricao', coalesce(nullif(btrim(p_razao),''),'sua importadora'),
    'evento', coalesce(nullif(btrim(p_ano),''), to_char(now(),'YYYY')), 'link', p_link));
  return true;
end $f$;
revoke all on function public.enviar_aviso_cobranca(text,text,text,text,text) from public;
grant execute on function public.enviar_aviso_cobranca(text,text,text,text,text) to authenticated;

select 'ok: aviso de cobrança das importadoras' as resultado;
