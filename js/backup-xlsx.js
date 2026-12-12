/* Backup em Excel — botão "⬇ Baixar backup" das páginas do Conselho.
   Uso: baixarBackup(botao, "Membros", [{aba:"Membros", tabela:"membros", ordem:"codigo"}, ...]);
   Lê as tabelas com o login de quem clica (RLS do Supabase) e gera NOME-Commanderie-AAAA-MM-DD.xlsx */
(function(){
  var ROT={id:"ID",ano:"Ano",data:"Data",categoria:"Categoria",nucleo:"Núcleo",descricao:"Descrição",valor:"Valor (R$)",pago:"Pago?",created_at:"Criado em",updated_at:"Atualizado em",codigo:"Nº",nome:"Nome",grau:"Grau",email:"E-mail",telefone:"Telefone",celular:"Celular",status:"Status",obs:"Observação",observacao:"Observação",titulo:"Título",texto:"Texto",quantidade:"Quantidade",qtd:"Quantidade",safra:"Safra",regiao:"Região",tipo:"Tipo",url:"Arquivo",foto_url:"Foto",data_intronizacao:"Entronização",anuidade_valor:"Anuidade (R$)",anuidade_paga:"Anuidade paga?",anuidade_status:"Situação da anuidade",padrinho1:"Padrinho 1",padrinho2:"Padrinho 2",cidade:"Cidade",profissao:"Profissão",empresa:"Empresa",oculto:"Oculto?",assinatura:"Assinatura"};
  function lib(){return new Promise(function(ok,er){if(window.XLSX)return ok();var s=document.createElement("script");s.src="https://cdnjs.cloudflare.com/ajax/libs/xlsx/0.18.5/xlsx.full.min.js";s.onload=function(){ok();};s.onerror=function(){er(new Error("não carregou a biblioteca de planilha"));};document.head.appendChild(s);});}
  function linhas(rows){return (rows||[]).map(function(r){var o={};Object.keys(r).forEach(function(k){var v=r[k];if(v&&typeof v==="object"&&!Array.isArray(v)){Object.keys(v).forEach(function(k2){var x=v[k2];if(x==null||typeof x!=="object")o[(ROT[k]||k)+" · "+(ROT[k2]||k2)]=x;});return;}if(Array.isArray(v))v=v.map(function(x){return (x&&typeof x==="object")?(x.url||x.nome||JSON.stringify(x)):x;}).join(", ");if(typeof v==="boolean")v=v?"Sim":"Não";if(typeof v==="string"&&v.length>32000)v=v.slice(0,32000)+"…";o[ROT[k]||k]=v;});return o;});}
  function aba(wb,nome,rows){var L=linhas(rows);var ws=L.length?XLSX.utils.json_to_sheet(L):XLSX.utils.aoa_to_sheet([["(sem registros)"]]);if(L.length){ws["!cols"]=Object.keys(L[0]).map(function(k){var m=k.length;L.forEach(function(r){var t=r[k]==null?"":(""+r[k]);if(t.length>m)m=t.length;});return {wch:Math.min(Math.max(m+2,8),60)};});}XLSX.utils.book_append_sheet(wb,ws,nome.slice(0,31));return L.length;}
  window.baixarBackup=async function(btn,nome,abas){var txt=btn?btn.innerHTML:"";if(btn){btn.disabled=true;btn.innerHTML="Gerando planilha…";}
    try{await lib();var sb=window.sb;var erros=0;
      var dados=await Promise.all(abas.map(async function(a){if(a.linhas)return a.linhas;var q=sb.from(a.tabela).select(a.select||"*");if(a.ordem)q=q.order(a.ordem,{ascending:true});var r=await q;if(r.error&&a.select){r=await sb.from(a.tabela).select("*");}if(r.error){erros++;console.warn(a.tabela,r.error.message);return [];}var d=r.data||[];return a.filtro?d.filter(a.filtro):d;}));
      var hoje=new Date(),dd=hoje.getFullYear()+"-"+("0"+(hoje.getMonth()+1)).slice(-2)+"-"+("0"+hoje.getDate()).slice(-2);
      var wb=XLSX.utils.book_new();XLSX.utils.book_append_sheet(wb,XLSX.utils.aoa_to_sheet([[""]]),"Resumo");
      var res=[["Commanderie de Bordeaux do Brasil — backup: "+nome],["Gerado em",hoje.toLocaleString("pt-BR")],[],["Aba","Registros"]];
      abas.forEach(function(a,i){res.push([a.aba,aba(wb,a.aba,dados[i])]);});
      wb.Sheets["Resumo"]=XLSX.utils.aoa_to_sheet(res);wb.Sheets["Resumo"]["!cols"]=[{wch:40},{wch:22}];
      XLSX.writeFile(wb,nome.replace(/[^\wÀ-ÿ-]+/g,"-")+"-Commanderie-"+dd+".xlsx");
      if(btn)btn.innerHTML=erros?"&#9888; Baixado (parte não carregou)":"&#10003; Backup baixado";setTimeout(function(){if(btn){btn.innerHTML=txt;btn.disabled=false;}},3500);
    }catch(e){alert("Não foi possível gerar o backup: "+(e.message||e));if(btn){btn.innerHTML=txt;btn.disabled=false;}}};
})();
