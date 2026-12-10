-- =====================================================================
-- 2026-12-10 · Livre d'Or: convite por e-mail para escrever no livro
-- 1) Modelo de e-mail "livro_convite" (editável em Conselho > E-mails).
-- 2) RPC livro_convidar(ids): só o Conselho; envia o convite aos membros
--    escolhidos e devolve quantos e-mails saíram.
-- Não apaga nada. 100% reexecutável. Corpo em entidades HTML; assunto e botão em UTF-8.
-- =====================================================================

insert into public.email_modelos (chave,nome,assunto,titulo,corpo,cta_label,ordem) values
('livro_convite','Livre d''Or - convite para escrever',
 'O Livre d’Or da Commanderie guarda uma página para você',
 'Livre d’Or',
 '<p>Ol&aacute;, {nome}.</p>'
 '<p>O <b>Livre d&rsquo;Or</b> da Commanderie de Bordeaux au Br&eacute;sil est&aacute; aberto, e h&aacute; uma p&aacute;gina reservada para voc&ecirc;.</p>'
 '<p>Deixe ali o seu depoimento: uma lembran&ccedil;a, um vinho, uma mesa partilhada. Algumas linhas bastam para que a sua hist&oacute;ria fique para sempre no livro da nossa Commanderie.</p>'
 '<p style="font-style:italic;color:#9c7c38;">Bordeaux, toujours Bordeaux.</p>',
 'Escrever a minha página', 40)
on conflict (chave) do nothing;   -- não sobrescreve um texto já ajustado no painel

create or replace function public.livro_convidar(p_ids uuid[])
returns integer language plpgsql security definer set search_path = public as $fn$
declare m record; n integer := 0;
begin
  if not public.is_conselho() then raise exception 'Apenas o Conselho pode enviar o convite'; end if;
  for m in select id, nome, email from public.membros
            where id = any(p_ids) and coalesce(email,'') <> '' loop
    perform public.enviar_modelo(m.email, 'livro_convite', jsonb_build_object(
      'nome', split_part(trim(coalesce(m.nome,'')), ' ', 1),
      'link', 'https://commanderiedebordeaux.com.br/livro-de-ouro.html?escrever=1'));
    n := n + 1;
  end loop;
  return n;
end $fn$;
grant execute on function public.livro_convidar(uuid[]) to authenticated;

select chave, assunto from public.email_modelos where chave = 'livro_convite';
