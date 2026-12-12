/* Backup das páginas do Conselho — Excel (dados) e PDF (leitura, padrão Commanderie).
   Excel: baixarBackup(botao, "Membros", abas)   ·   PDF: baixarPDF(botao, "Membros", abas)
   abas = [{aba:"Membros", tabela:"membros", ordem:"codigo", pdf:["codigo","nome",...]}, ...]
   (ou {aba, linhas:[...]} com os dados já prontos). Opcional: resumo = [["Caixa atual (R$)", 123.45], ...]
   Lê as tabelas com o login de quem clica (RLS do Supabase). */
(function(){
  var ROT={id:"ID",ano:"Ano",data:"Data",categoria:"Categoria",nucleo:"Núcleo",descricao:"Descrição",valor:"Valor (R$)",valor_pago:"Valor já pago (R$)",pago:"Pago?",created_at:"Criado em",updated_at:"Atualizado em",codigo:"Nº",nome:"Nome",grau:"Grau",email:"E-mail",telefone:"Telefone",celular:"Celular",status:"Status",obs:"Observação",observacao:"Observação",titulo:"Título",texto:"Texto",quantidade:"Quantidade",qtd:"Quantidade",safra:"Safra",regiao:"Região",tipo:"Tipo",url:"Arquivo",foto_url:"Foto",data_intronizacao:"Entronização",anuidade_valor:"Anuidade (R$)",anuidade_paga:"Anuidade paga?",anuidade_status:"Situação da anuidade",anuidade_pago_em:"Pago em",anuidade_atrasos:"Anos em atraso",anuidade_por:"Pago por",anuidade_padrinho:"Padrinho",comprovante_url:"Comprovante",padrinho1:"Padrinho 1",padrinho2:"Padrinho 2",cidade:"Cidade",profissao:"Profissão",empresa:"Empresa",oculto:"Oculto?",assinatura:"Assinatura",pessoa:"Pessoa",saldo_banco:"Saldo no banco (R$)",estimado:"Saldo no site (R$)",evento:"Evento",evento_data:"Data do evento",anos_quitados:"Anos quitados",anexos:"Anexos",produtor:"Produtor",formato:"Formato",local:"Local",preco_unit:"Preço unit. (R$)",cor:"Cor",denominacao:"Denominação",lote:"Lote",adquirido:"Adquirido",valor_unit:"Valor unit. (R$)",valor_nota:"Valor da nota (R$)",nota_fiscal:"Nota fiscal",data_evento:"Data",capitulo:"Capítulo",nascimento:"Nascimento",indicado_nome:"Indicado",indicador_nome:"Indicado por",vencedor_id:"Vencedor"};
  function rot(k){return ROT[k]||k.replace(/_/g," ").replace(/^./,function(c){return c.toUpperCase();});}
  function carregar(urls){return new Promise(function(ok,er){var i=0;(function prox(){if(i>=urls.length)return er(new Error("não carregou a biblioteca"));var s=document.createElement("script");s.src=urls[i++];s.onload=function(){ok();};s.onerror=function(){s.remove();prox();};document.head.appendChild(s);})();});}
  function libXLSX(){return window.XLSX?Promise.resolve():carregar(["https://cdnjs.cloudflare.com/ajax/libs/xlsx/0.18.5/xlsx.full.min.js","https://cdn.jsdelivr.net/npm/xlsx@0.18.5/dist/xlsx.full.min.js"]);}
  async function libPDF(){if(!(window.jspdf&&window.jspdf.jsPDF))await carregar(["https://cdnjs.cloudflare.com/ajax/libs/jspdf/2.5.1/jspdf.umd.min.js","https://cdn.jsdelivr.net/npm/jspdf@2.5.1/dist/jspdf.umd.min.js"]);var t=new window.jspdf.jsPDF();if(!t.autoTable)await carregar(["https://cdnjs.cloudflare.com/ajax/libs/jspdf-autotable/3.5.31/jspdf.plugin.autotable.min.js","https://cdn.jsdelivr.net/npm/jspdf-autotable@3.5.31/dist/jspdf.plugin.autotable.min.js"]);}
  function hoje(){var d=new Date();return {d:d,iso:d.getFullYear()+"-"+("0"+(d.getMonth()+1)).slice(-2)+"-"+("0"+d.getDate()).slice(-2)};}
  function arq(nome){return nome.replace(/[^\wÀ-ÿ-]+/g,"-");}
  async function buscar(abas){var sb=window.sb,erros=0;
    var dados=await Promise.all(abas.map(async function(a){if(a.linhas)return a.linhas;var q=sb.from(a.tabela).select(a.select||"*");if(a.ordem)q=q.order(a.ordem,{ascending:true});var r=await q;if(r.error&&a.select)r=await sb.from(a.tabela).select("*");if(r.error){erros++;console.warn(a.tabela,r.error.message);return [];}var d=r.data||[];return a.filtro?d.filter(a.filtro):d;}));
    return {dados:dados,erros:erros};}
  function estado(btn,txt,msg){if(!btn)return;btn.innerHTML=msg;setTimeout(function(){btn.innerHTML=txt;btn.disabled=false;},3500);}

  /* ---------- Excel ---------- */
  function linhas(rows){return (rows||[]).map(function(r){var o={};Object.keys(r).forEach(function(k){var v=r[k];if(v&&typeof v==="object"&&!Array.isArray(v)){Object.keys(v).forEach(function(k2){var x=v[k2];if(x==null||typeof x!=="object")o[rot(k)+" · "+rot(k2)]=x;});return;}if(Array.isArray(v))v=v.map(function(x){return (x&&typeof x==="object")?(x.url||x.nome||JSON.stringify(x)):x;}).join(", ");if(typeof v==="boolean")v=v?"Sim":"Não";if(typeof v==="string"&&v.length>32000)v=v.slice(0,32000)+"…";o[rot(k)]=v;});return o;});}
  function aba(wb,nome,rows){var L=linhas(rows);var ws=L.length?XLSX.utils.json_to_sheet(L):XLSX.utils.aoa_to_sheet([["(sem registros)"]]);if(L.length){ws["!cols"]=Object.keys(L[0]).map(function(k){var m=k.length;L.forEach(function(r){var t=r[k]==null?"":(""+r[k]);if(t.length>m)m=t.length;});return {wch:Math.min(Math.max(m+2,8),60)};});}XLSX.utils.book_append_sheet(wb,ws,nome.slice(0,31));return L.length;}
  window.baixarBackup=async function(btn,nome,abas,resumo){var txt=btn?btn.innerHTML:"";if(btn){btn.disabled=true;btn.innerHTML="Gerando planilha…";}
    try{await libXLSX();var B=await buscar(abas),h=hoje();
      var wb=XLSX.utils.book_new();XLSX.utils.book_append_sheet(wb,XLSX.utils.aoa_to_sheet([[""]]),"Resumo");
      var res=[["Commanderie de Bordeaux do Brasil — backup: "+nome],["Gerado em",h.d.toLocaleString("pt-BR")],[]];if(resumo&&resumo.length)res=res.concat(resumo,[[]]);res.push(["Aba","Registros"]);
      abas.forEach(function(a,i){res.push([a.aba,aba(wb,a.aba,B.dados[i])]);});
      wb.Sheets["Resumo"]=XLSX.utils.aoa_to_sheet(res);wb.Sheets["Resumo"]["!cols"]=[{wch:40},{wch:22}];
      XLSX.writeFile(wb,arq(nome)+"-Commanderie-"+h.iso+".xlsx");
      estado(btn,txt,B.erros?"&#9888; Baixado (parte não carregou)":"&#10003; Excel baixado");
    }catch(e){alert("Não foi possível gerar o backup: "+(e.message||e));if(btn){btn.innerHTML=txt;btn.disabled=false;}}};

  /* ---------- PDF ---------- */
  var NAVY=[30,42,86],GOLD=[176,138,58],RED=[143,29,36],CREME=[248,243,230],PERG=[243,236,217],LINHA=[221,208,173];
  function limpa(s){return (""+s).replace(/[‘’]/g,"'").replace(/[“”]/g,'"').replace(/[–—]/g,"-").replace(/…/g,"...").replace(/[^\x09\x0A\x0D\x20-\x7E\xA0-\xFF]/g,"");}
  function brl(v){return "R$ "+Number(v).toLocaleString("pt-BR",{minimumFractionDigits:2,maximumFractionDigits:2});}
  function fmt(k,v,longo){if(v==null||v==="")return "";if(typeof v==="boolean")return v?"Sim":"Não";if(Array.isArray(v))v=v.map(function(x){return (x&&typeof x==="object")?(x.nome||(x.url?"arquivo":"")||""):x;}).filter(Boolean).join(", ");else if(typeof v==="object")return "";
    if(typeof v==="number"&&/valor|preco|anuidade_valor|saldo|estimado|^total/.test(k))return brl(v);
    var s=""+v;var m=s.match(/^(\d{4})-(\d{2})-(\d{2})(?:[T ](\d{2}):(\d{2}))?/);if(m)return m[3]+"/"+m[2]+"/"+m[1];
    if(/^https?:\/\//.test(s))return "(arquivo)";if(!longo&&s.length>220)s=s.slice(0,220)+"...";return limpa(s);}
  var FORA=/(^id$|_id$|^uuid|url$|_url$|path$|token|^user|created_at$|updated_at$|anexos|^ordem$|senha|^aval_|revis|_em$|json|estilo_menu|acesso_)/;
  function colunas(a,rows){if(a.pdf)return a.pdf.filter(function(k){return rows.some(function(r){return r[k]!=null&&r[k]!==""&&typeof r[k]!=="object"||Array.isArray(r[k]);});});var ks=[];rows.forEach(function(r){Object.keys(r).forEach(function(k){if(ks.indexOf(k)<0&&!FORA.test(k))ks.push(k);});});return ks.filter(function(k){return rows.some(function(r){var v=r[k];return v!=null&&v!==""&&(typeof v!=="object"||Array.isArray(v));});}).slice(0,9);}
  function imgData(src){return new Promise(function(ok){var i=new Image();i.onload=function(){try{var c=document.createElement("canvas");c.width=i.naturalWidth;c.height=i.naturalHeight;c.getContext("2d").drawImage(i,0,0);ok(c.toDataURL("image/png"));}catch(e){ok(null);}};i.onerror=function(){ok(null);};i.src=src;});}
  window.baixarPDF=async function(btn,nome,abas,resumo){var txt=btn?btn.innerHTML:"";if(btn){btn.disabled=true;btn.innerHTML="Gerando PDF…";}
    try{await libPDF();var B=await buscar(abas),h=hoje();var brasao=await imgData("img/brasao.png");
      var doc=new window.jspdf.jsPDF({orientation:"landscape",unit:"mm",format:"a4"});var W=doc.internal.pageSize.getWidth(),H=doc.internal.pageSize.getHeight();
      function fundo(){doc.setFillColor.apply(doc,CREME);doc.rect(0,0,W,H,"F");doc.setDrawColor.apply(doc,GOLD);doc.setLineWidth(0.8);doc.rect(6,6,W-12,H-12);doc.setLineWidth(0.25);doc.rect(8,8,W-16,H-16);}
      fundo();doc.internal.events.subscribe("addPage",fundo);
      var y=16;if(brasao)doc.addImage(brasao,"PNG",W/2-11,y,22,22);y+=27;
      doc.setFont("times","normal");doc.setTextColor.apply(doc,NAVY);doc.setFontSize(20);doc.text("COMMANDERIE DE BORDEAUX",W/2,y,{align:"center"});y+=5.5;
      doc.setFontSize(9);doc.setTextColor.apply(doc,GOLD);doc.setCharSpace(1.2);doc.text("DO BRASIL",W/2,y,{align:"center"});doc.setCharSpace(0);y+=4;
      doc.setDrawColor.apply(doc,GOLD);doc.setLineWidth(0.3);doc.line(W/2-40,y,W/2+40,y);y+=8;
      doc.setTextColor.apply(doc,NAVY);doc.setFontSize(15);doc.text(limpa("Backup · "+nome.replace(/-/g," ")),W/2,y,{align:"center"});y+=5.5;
      doc.setFont("helvetica","normal");doc.setFontSize(8.5);doc.setTextColor(120,112,96);doc.text(limpa("Gerado em "+h.d.toLocaleString("pt-BR")),W/2,y,{align:"center"});y+=8;
      var corpoRes=(resumo||[]).filter(function(r){return r&&r.length;}).map(function(r){return [limpa(r[0]),typeof r[1]==="number"?brl(r[1]):limpa(r[1]==null?"":r[1])];});
      abas.forEach(function(a,i){corpoRes.push([limpa(a.aba),(B.dados[i]||[]).length+" registro(s)"]);});
      doc.autoTable({startY:y,head:[["Resumo",""]],body:corpoRes,theme:"plain",margin:{left:W/2-60,right:W/2-60},styles:{font:"helvetica",fontSize:9,textColor:[42,38,32],cellPadding:1.8,lineColor:LINHA,lineWidth:{bottom:0.2}},headStyles:{textColor:GOLD,fontStyle:"bold",fontSize:8},columnStyles:{1:{halign:"right",fontStyle:"bold",textColor:NAVY}}});
      var yAt=H;abas.forEach(function(a,i){var rows=B.dados[i]||[];var yy;if(i===0||yAt>H-50){doc.addPage();yy=18;}else yy=yAt+12;
        doc.setFont("times","normal");doc.setFontSize(15);doc.setTextColor.apply(doc,NAVY);doc.text(limpa(a.aba),14,yy);
        doc.setFont("helvetica","normal");doc.setFontSize(8.5);doc.setTextColor(138,130,112);doc.text(rows.length+" registro(s)",W-14,yy,{align:"right"});
        doc.setDrawColor.apply(doc,GOLD);doc.setLineWidth(0.4);doc.line(14,yy+2.5,W-14,yy+2.5);
        if(!rows.length){doc.setFontSize(10);doc.text("(sem registros)",14,yy+10);yAt=yy+12;return;}
        var ks=colunas(a,rows);var head=[ks.map(function(k){return limpa(rot(k));})];var body=rows.map(function(r){return ks.map(function(k){return fmt(k,r[k],a.longo);});});
        var cs={};ks.forEach(function(k,j){if(/valor|preco|saldo|estimado|quantidade|qtd|adquirido/.test(k))cs[j]={halign:"right"};if(a.longo&&k==="texto")cs[j]={cellWidth:150};});
        doc.autoTable({startY:yy+6,head:head,body:body,theme:"grid",margin:{left:14,right:14,top:16,bottom:16},styles:{font:"helvetica",fontSize:ks.length>7?7:8,cellPadding:1.6,textColor:[42,38,32],lineColor:LINHA,lineWidth:0.15,overflow:"linebreak",valign:"top"},headStyles:{fillColor:NAVY,textColor:[255,255,255],fontStyle:"bold",lineColor:NAVY},alternateRowStyles:{fillColor:PERG},bodyStyles:{fillColor:[255,253,247]},columnStyles:cs});yAt=doc.lastAutoTable.finalY;
      });
      var n=doc.internal.getNumberOfPages();for(var p=1;p<=n;p++){doc.setPage(p);doc.setFont("times","italic");doc.setFontSize(8.5);doc.setTextColor.apply(doc,GOLD);doc.text("Bordeaux, toujours Bordeaux",14,H-10);doc.setFont("helvetica","normal");doc.setTextColor(138,130,112);doc.text("página "+p+" de "+n,W-14,H-10,{align:"right"});}
      doc.save(arq(nome)+"-Commanderie-"+h.iso+".pdf");
      estado(btn,txt,B.erros?"&#9888; Baixado (parte não carregou)":"&#10003; PDF baixado");
    }catch(e){alert("Não foi possível gerar o PDF: "+(e.message||e));if(btn){btn.innerHTML=txt;btn.disabled=false;}}};
})();
