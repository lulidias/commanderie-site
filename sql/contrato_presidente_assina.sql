-- =====================================================================
-- 2026-12-04 · Contrato das importadoras: o Presidente assina pela Commanderie
-- Além da assinatura automática (anuidade confirmada), o Presidente pode
-- assinar na hora, pelo botão "Assinar pela Commanderie" na página do contrato.
-- Entram a assinatura do Presidente e o selo; a importadora recebe o e-mail.
-- 100% reexecutável.
-- =====================================================================
create or replace function public.eh_presidente()
returns boolean language sql stable security definer set search_path = public as $f$
  select exists (select 1 from public.membros m
                  where m.user_id = auth.uid()
                    and lower(coalesce(m.grau,'')) like 'gr%o%mestre%'
                    and lower(coalesce(m.grau,'')) not like '%honra%');
$f$;
grant execute on function public.eh_presidente() to authenticated;

create or replace function public.assinar_contrato_commanderie(p_id uuid)
returns jsonb language plpgsql security definer set search_path = public as $f$
declare c public.importadora_contratos; i public.importadoras;
begin
  if not public.eh_presidente() then raise exception 'Só o Presidente assina pela Commanderie.'; end if;
  select * into c from public.importadora_contratos where id = p_id;
  if not found then raise exception 'Contrato não encontrado.'; end if;
  if c.commanderie_em is null then
    i := public._contrato_importadora(c);
    update public.importadora_contratos
       set commanderie_em = now(), importadora_id = coalesce(importadora_id, i.id::text)
     where id = p_id;
    begin
      if coalesce(c.dados->>'email','') <> '' then
        perform public.enviar_modelo(c.dados->>'email', 'contrato_importadora', jsonb_build_object(
          'nome', coalesce(c.assinado_nome, c.dados->>'representante', ''),
          'descricao', coalesce(c.dados->>'razao', i.nome, 'importadora'),
          'link', 'https://commanderiedebordeaux.com.br/contrato-importadora.html?id='||c.id||'&k='||c.token));
      end if;
    exception when others then null; end;
  end if;
  select * into c from public.importadora_contratos where id = p_id;
  return to_jsonb(c);
end $f$;
revoke all on function public.assinar_contrato_commanderie(uuid) from public;
grant execute on function public.assinar_contrato_commanderie(uuid) to authenticated;

select 'ok: o Presidente pode assinar pela Commanderie' as resultado;

-- Enviar o contrato à importadora por e-mail (link para assinar ou para ver o contrato assinado)
insert into public.email_modelos (chave,nome,assunto,titulo,corpo,cta_label,ordem) values
('contrato_importadora_envio','Contrato da importadora — envio para assinar/ver',
 'Contrato de Ades&atilde;o &middot; Importadora Oficial &middot; Commanderie de Bordeaux',
 'Contrato de Ades&atilde;o',
 '<p>Prezado(a) {nome},</p><p>Segue o <b>Contrato de Ades&atilde;o ao Programa das Importadoras Oficiais</b> da Commanderie de Bordeaux do Brasil para a {descricao}.</p><p>Clique no bot&atilde;o abaixo para abrir o contrato: confira os dados, assine com o dedo ou o mouse e baixe o PDF. O contrato est&aacute; em portugu&ecirc;s, franc&ecirc;s e ingl&ecirc;s.</p><p><i>Bordeaux, toujours Bordeaux!</i></p>',
 'Abrir o contrato',61)
on conflict (chave) do update set assunto=excluded.assunto, titulo=excluded.titulo, corpo=excluded.corpo, cta_label=excluded.cta_label;

create or replace function public.enviar_contrato_importadora(p_email text, p_nome text, p_razao text, p_link text)
returns boolean language plpgsql security definer set search_path = public as $f$
begin
  if not (public.is_conselho() or public.eh_presidente()) then raise exception 'Só o Conselho envia o contrato.'; end if;
  if coalesce(p_email,'') !~ '^[^@\s]+@[^@\s]+\.[^@\s]+$' then raise exception 'E-mail inválido.'; end if;
  if coalesce(p_link,'') not like 'https://commanderiedebordeaux.com.br/contrato-importadora.html%' then raise exception 'Link inválido.'; end if;
  perform public.enviar_modelo(btrim(p_email), 'contrato_importadora_envio',
    jsonb_build_object('nome', coalesce(nullif(btrim(p_nome),''),'representante'), 'descricao', coalesce(nullif(btrim(p_razao),''),'sua importadora'), 'link', p_link));
  return true;
end $f$;
revoke all on function public.enviar_contrato_importadora(text,text,text,text) from public;
grant execute on function public.enviar_contrato_importadora(text,text,text,text) to authenticated;

select 'ok: envio do contrato à importadora' as resultado;
