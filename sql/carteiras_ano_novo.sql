-- =====================================================================
-- 2026-12-01 · Carteira do novo ano, enviada automaticamente em 1º de janeiro
-- Quem pagou a anuidade do ciclo anterior (ex.: anuidade 2026 = exercício 2027)
-- recebe, no dia 01/01, um e-mail com o link para BAIXAR a carteira do ano novo.
-- Mestres e Membros de Honra (isentos) também recebem. Stand-by e quem está
-- em aberto NÃO recebem. Repete todo ano em 1º de janeiro (pg_cron, 9h de Brasília).
-- Teste: select public.enviar_carteiras(2027, 'manu@lavintage.fr');
-- =====================================================================
insert into public.email_modelos (chave,nome,assunto,titulo,corpo,cta_label,ordem) values
('carteira_ano_novo','Carteira do novo ano (1o de janeiro)','A sua carteira de Comendador {evento} &middot; Commanderie de Bordeaux','Feliz {evento}!',
 '<p>Prezado(a) {nome},</p><p>Com a sua anuidade em dia, a sua <b>carteira de {descricao} {evento}</b> da Commanderie de Bordeaux do Brasil j&aacute; est&aacute; pronta.</p><p>Clique no bot&atilde;o abaixo para abri-la e <b>baixar a imagem</b> no seu celular. Ela tamb&eacute;m aparece atualizada no Painel do Comendador.</p><p>Que {evento} seja um ano de grandes Bordeaux e de muita fraternidade.</p><p><i>Bordeaux, toujours Bordeaux!</i></p>',
 'Baixar a minha carteira',55)
on conflict (chave) do update set assunto=excluded.assunto, titulo=excluded.titulo, corpo=excluded.corpo, cta_label=excluded.cta_label;

create or replace function public._url(t text) returns text language sql immutable as $f$
  select replace(replace(replace(replace(replace(coalesce(t,''),'%','%25'),' ','%20'),'&','%26'),'#','%23'),'+','%2B');
$f$;

create or replace function public.enviar_carteiras(p_ano int default null, p_teste text default null)
returns json language plpgsql security definer set search_path=public as $fn$
declare v_ano int := coalesce(p_ano, extract(year from (now() at time zone 'America/Sao_Paulo'))::int);
        m record; v_grau text; v_link text; n int:=0; e int:=0;
begin
  -- pode rodar pelo agendamento (sem usuário) ou pelo Conselho
  if auth.uid() is not null and not public.is_conselho() then raise exception 'Apenas o Conselho'; end if;
  for m in select * from membros
    where coalesce(email,'')<>''
      and lower(coalesce(anuidade_status,'')) not like '%stand%'
      and ( lower(coalesce(grau,'')) like '%honra%' or lower(coalesce(grau,'')) like '%mestre%'
            or (coalesce(anuidade_paga,false) and coalesce(anuidade_ano, v_ano-1) >= v_ano-1) )
    order by nome loop
    v_grau := case when coalesce(m.grau,'')='' or lower(m.grau) like 'command%' then 'Comendador' else m.grau end;
    v_link := 'https://commanderiedebordeaux.com.br/cartao-comendador.html?nome='||_url(m.nome)||'&grau='||_url(v_grau)
              ||'&codigo='||_url(m.codigo)||'&ano='||v_ano;
    begin
      perform public.enviar_modelo(coalesce(p_teste, m.email),'carteira_ano_novo', jsonb_build_object(
        'nome', m.nome, 'evento', v_ano::text, 'descricao', v_grau, 'link', v_link));
      n := n+1;
    exception when others then e := e+1; end;
    if p_teste is not null then exit; end if;
  end loop;
  return json_build_object('ok',true,'ano',v_ano,'enviados',n,'erros',e,'teste',p_teste is not null);
end $fn$;
grant execute on function public.enviar_carteiras(int,text) to authenticated;

-- agendamento: todo 1º de janeiro às 9h de Brasília (12h UTC)
do $$ begin
  perform cron.unschedule('carteiras-ano-novo') where exists (select 1 from cron.job where jobname='carteiras-ano-novo');
  perform cron.schedule('carteiras-ano-novo', '0 12 1 1 *', 'select public.enviar_carteiras(null, null)');
end $$;

-- texto do agradecimento: a carteira do ano novo vale a partir de 1º de janeiro
update public.email_modelos
   set corpo = replace(corpo, 'A sua carteira de Comendador {descricao} j&aacute; est&aacute; dispon&iacute;vel no Painel do Comendador.',
                              'A sua carteira de Comendador {descricao} chega por e-mail em 1&ordm; de janeiro de {descricao} e fica dispon&iacute;vel no Painel do Comendador.')
 where chave='anuidade_agradecimento';

select jobname, schedule, command from cron.job where jobname='carteiras-ano-novo';
