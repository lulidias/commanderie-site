-- =====================================================================
-- 2026-12-03 · Convidado internacional (NÃO membro) com acesso ao Painel do Comendador
-- Ex.: amigos da Commanderie na França. Entram com login próprio (código +
-- senha de ativação, como o Convidado de Honra), mas não aparecem no diretório,
-- não contam como membros, não têm carteira nem anuidade.
-- Só o Presidente e o Vice (Manu e Luli, pode_honra) dão e retiram o acesso.
-- Rodar 1 vez. Reexecutável.
-- =====================================================================
alter table public.membros add column if not exists convidado_externo boolean not null default false;
alter table public.membros add column if not exists pais text;

create or replace function public.criar_convidado_externo(p_nome text, p_email text, p_pais text default 'França')
returns json language plpgsql security definer set search_path=public as $fn$
declare v_ano text:=to_char(now(),'YYYY'); v_seq int; v_codigo text; v_token text; v_id uuid;
begin
  if not exists(select 1 from membros where user_id = auth.uid() and coalesce(pode_honra,false)) then
    raise exception 'Apenas o Presidente e o Vice podem dar acesso a convidados';
  end if;
  if coalesce(trim(p_nome),'')='' or coalesce(trim(p_email),'')='' then raise exception 'Nome e e-mail obrigatorios'; end if;
  if exists(select 1 from membros where lower(email)=lower(trim(p_email))) then raise exception 'Ja existe um cadastro com este e-mail'; end if;
  select coalesce(max(nullif(regexp_replace(codigo,'^CONV-[0-9]{4}-',''),'')::int),0)+1 into v_seq from membros where codigo like 'CONV-'||v_ano||'-%';
  v_codigo := 'CONV-'||v_ano||'-'||lpad(v_seq::text,3,'0');
  v_token  := upper(substr(md5(random()::text),1,4))||lpad(((random()*9000)::int+1000)::text,4,'0');
  insert into membros (codigo,nome,email,grau,nucleo,pais,anuidade_valor,anuidade_paga,anuidade_status,ativado,ativacao_token,eleito,convidado_externo)
    values (v_codigo,trim(p_nome),lower(trim(p_email)),'Convidado','Internacional',nullif(trim(coalesce(p_pais,'')),''),0,true,'Isento: convidado (não membro)',false,v_token,false,true)
    returning id into v_id;
  return json_build_object('codigo',v_codigo,'token',v_token,'nome',trim(p_nome),'membro_id',v_id);
end $fn$;
grant execute on function public.criar_convidado_externo(text,text,text) to authenticated;

create or replace function public.remover_convidado_externo(p_id uuid)
returns void language plpgsql security definer set search_path=public as $fn$
begin
  if not exists(select 1 from membros where user_id = auth.uid() and coalesce(pode_honra,false)) then
    raise exception 'Apenas o Presidente e o Vice';
  end if;
  delete from membros where id = p_id and coalesce(convidado_externo,false);
end $fn$;
grant execute on function public.remover_convidado_externo(uuid) to authenticated;

-- carteira do ano novo: convidados não recebem
create or replace function public.enviar_carteiras(p_ano int default null, p_teste text default null)
returns json language plpgsql security definer set search_path=public as $fn$
declare v_ano int := coalesce(p_ano, extract(year from (now() at time zone 'America/Sao_Paulo'))::int);
        m record; v_grau text; v_link text; n int:=0; e int:=0;
begin
  -- pode rodar pelo agendamento (sem usuário) ou pelo Conselho
  if auth.uid() is not null and not public.is_conselho() then raise exception 'Apenas o Conselho'; end if;
  for m in select * from membros
    where coalesce(email,'')<>''
      and not coalesce(convidado_externo,false)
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

-- Transparência: convidados não contam como membros
create or replace function public.bi_transparencia()
returns jsonb language plpgsql stable security definer set search_path to 'public' as $function$
declare
  per jsonb; ev_r numeric; ev_a numeric;
  anu_p numeric; anu_a numeric; outras numeric; outras_a numeric;
  dp numeric; da numeric; rec numeric; rc jsonb; dc jsonb; v_ciclo text;
begin
  if coalesce(auth.role(),'') = 'anon' then raise exception 'negado'; end if;

  per  := public._fin_periodo(null);
  ev_r := coalesce((per#>>'{eventos,recebido}')::numeric,0);
  ev_a := coalesce((per#>>'{eventos,a_receber}')::numeric,0);

  select coalesce(sum(coalesce(anuidade_valor,0)) filter (where coalesce(anuidade_paga,false)),0),
         coalesce(sum(coalesce(anuidade_valor,0)) filter (where not coalesce(anuidade_paga,false)),0)
           + coalesce(sum(coalesce(anuidade_valor,0) * coalesce(array_length(anuidade_atrasos,1),0)),0)
    into anu_p, anu_a from membros;

  select coalesce(sum(coalesce(valor,0)) filter (where coalesce(pago,false)),0),
         coalesce(sum(coalesce(valor,0)) filter (where not coalesce(pago,false)),0)
    into outras, outras_a from receitas where fin_cat_norm(categoria) <> 'Eventos';

  select coalesce(sum(case when coalesce(pago,false) then coalesce(valor,0) else least(coalesce(valor,0), greatest(coalesce(valor_pago,0),0)) end),0),
         coalesce(sum(case when coalesce(pago,false) then 0 else coalesce(valor,0) - least(coalesce(valor,0), greatest(coalesce(valor_pago,0),0)) end),0)
    into dp, da from despesas;

  rec := anu_p + outras + ev_r;

  select coalesce(jsonb_object_agg(cat, t), '{}'::jsonb) into rc
    from (select fin_cat_norm(categoria) cat, sum(coalesce(valor,0)) t from receitas
           where coalesce(pago,false) and fin_cat_norm(categoria) <> 'Eventos' group by 1) x;
  rc := jsonb_set(rc, '{Anuidade}', to_jsonb(coalesce((rc->>'Anuidade')::numeric,0) + anu_p), true);
  if ev_r > 0 then rc := jsonb_set(rc, '{Eventos}', to_jsonb(ev_r), true); end if;

  select coalesce(jsonb_object_agg(categoria, t), '{}'::jsonb) into dc
    from (select coalesce(categoria,'Outro') categoria,
                 sum(case when coalesce(pago,false) then coalesce(valor,0) else least(coalesce(valor,0), greatest(coalesce(valor_pago,0),0)) end) t
            from despesas group by 1) x where t > 0;

  select valor into v_ciclo from parametros where chave = 'ciclo_anuidade';

  return jsonb_build_object(
    'resumo', jsonb_build_object(
      'recebido', rec, 'areceber', outras_a + anu_a + ev_a,
      'pago', dp, 'apagar', da, 'desptotal', dp + da,
      'saldoneg', dp - rec,
      'atualizado', to_char(now() at time zone 'America/Sao_Paulo','DD/MM/YYYY')),
    'receitas_por_categoria', rc,
    'despesas_por_categoria', dc,
    'membros', jsonb_build_object('total', (select count(*) from membros where not coalesce(convidado_externo,false)),
       'por_nucleo', (select coalesce(jsonb_object_agg(n, c), '{}'::jsonb)
                        from (select coalesce(nucleo,'Sem nucleo') n, count(*) c from membros where not coalesce(convidado_externo,false) group by 1) y)),
    'eventos', jsonb_build_object(
       'realizados', (select count(*) from eventos where realizado),
       'futuros',    (select count(*) from eventos where not coalesce(realizado,false) and data >= current_date)),
    'ciclo', coalesce(v_ciclo, to_char(now(),'YYYY')),
    'gerado_em', to_char(now() at time zone 'America/Sao_Paulo','DD/MM/YYYY HH24:MI'));
end $function$;


select 'ok: convidados internacionais prontos' as resultado;
