var sb=window.supabase.createClient("https://yvdkaycwtulqjnvlpgvy.supabase.co","sb_publishable_v3QZOo0NYLpOAk9p5JBNjQ_r0vb-Zjd");
var LEITURA=!!window.VIAGENS_LEITURA;
var BK="viagens-projetos",PROJ=[],ARQ=[],URLS={},ATUAL=null,MAXMB=50,LADO=LEITURA?"passada":"futura",TEM_SIT=true;
function hojeISO(){var d=new Date();return d.getFullYear()+"-"+("0"+(d.getMonth()+1)).slice(-2)+"-"+("0"+d.getDate()).slice(-2);}
function dataBR(iso){if(!iso)return "";var a=(""+iso).slice(0,10).split("-");return a[2]+"/"+a[1]+"/"+a[0];}
function isoDe(br){var m=(br||"").trim().match(/^(\d{1,2})\/(\d{1,2})\/(\d{4})$/);if(!m)return null;return m[3]+"-"+("0"+m[2]).slice(-2)+"-"+("0"+m[1]).slice(-2);}
function esc(s){return (""+(s==null?"":s)).replace(/&/g,"&amp;").replace(/</g,"&lt;").replace(/>/g,"&gt;").replace(/"/g,"&quot;");}
function toast(t,c){var e=document.getElementById("toast");e.style.background=c||"#2f6b3a";e.textContent=t;e.style.opacity=1;clearTimeout(e._t);e._t=setTimeout(function(){e.style.opacity=0;},4200);}
function mb(n){return n?(n/1048576).toLocaleString("pt-BR",{maximumFractionDigits:1})+" MB":"";}
function tipoDe(f){var n=(f.name||"").toLowerCase(),t=f.type||"";if(/^video\//.test(t)||/\.(mp4|mov|m4v|webm)$/.test(n))return "video";if(t==="application/pdf"||/\.pdf$/.test(n))return "pdf";if(t==="text/html"||/\.html?$/.test(n))return "html";if(/^image\//.test(t))return "imagem";return "outro";}
function limpo(n){return n.normalize("NFD").replace(/[̀-ͯ]/g,"").replace(/[^A-Za-z0-9._-]+/g,"-");}
function tituloDe(n){return n.replace(/\.[^.]+$/,"").replace(/[_]+/g," ").replace(/\s+/g," ").trim();}
function st(h){document.getElementById("app").innerHTML=h;}
async function init(){var u=(await sb.auth.getUser()).data.user;if(!u){st("<div class=\"state\">Entre com o seu login para ver esta página. <a href=\"login.html\">Entrar</a></div>");return;}
  if(!LEITURA){var ic=await sb.rpc("is_conselho");if(ic.error||!ic.data){st("<div class=\"state\">Página restrita ao Conselho.</div>");return;}}
  await carregar();}
async function carregar(){var p=await sb.from("viagem_projetos").select("*").order("ordem").order("created_at");
  if(p.error){st("<div class=\"state\">Falta rodar no Supabase o SQL <b>viagens_futuras.sql</b>.<br><span style=\"font-size:12px;color:#9a937f;\">"+esc(p.error.message)+"</span></div>");return;}
  PROJ=p.data||[];var a=await sb.from("viagem_arquivos").select("*").order("ordem").order("created_at");ARQ=a.data||[];
  var paths=ARQ.map(function(x){return x.path;});URLS={};
  if(paths.length){var s=await sb.storage.from(BK).createSignedUrls(paths,6*3600);(s.data||[]).forEach(function(r){if(r.signedUrl)URLS[r.path]=r.signedUrl;});}
  TEM_SIT=!PROJ.length||("situacao" in PROJ[0]);var HJ=hojeISO();PROJ.forEach(function(x){x.manual=x.situacao||"futura";x.situacao=(x.manual==="passada"||(x.data_fim&&(""+x.data_fim).slice(0,10)<HJ))?"passada":"futura";});if(LEITURA)PROJ=PROJ.filter(function(x){return x.situacao==="passada";});
  var q=new URLSearchParams(location.search).get("p"),pq=PROJ.filter(function(x){return x.id===q;})[0];if(pq&&!ATUAL){ATUAL=pq.id;LADO=pq.situacao;}
  if(!ATUAL||!PROJ.some(function(x){return x.id===ATUAL&&x.situacao===LADO;})){var f=PROJ.filter(function(x){return x.situacao===LADO;})[0];ATUAL=f?f.id:null;}
  render();}
function render(){var nF=PROJ.filter(function(x){return x.situacao==="futura";}).length,nP=PROJ.length-nF;
  var seg="";
  if(LEITURA){seg="";}
  else if(LADO==="futura"){seg="";}
  else{seg="<div class=\"seg2\"><a onclick=\"lado('futura')\">&#8249; Voltar às viagens futuras</a><span>Viagens passadas · já aparecem no Painel do Comendador</span></div>";}
  var tabs=seg+"<div class=\"tabs\">"+PROJ.filter(function(x){return x.situacao===LADO;}).map(function(p){return "<button class=\"tab"+(p.id===ATUAL?" on":"")+"\" onclick=\"aba('"+p.id+"')\">"+esc(p.titulo)+"</button>";}).join("")+((LEITURA||LADO!=="futura")?"":"<button class=\"tab add\" onclick=\"novoProj()\">+ Nova viagem</button>")+"</div>"+((!LEITURA&&LADO==="futura")?"<div class=\"verpas\"><a onclick=\"lado('passada')\">Ver viagens passadas ("+nP+")</a> · depois da data de término, a viagem passa sozinha para o Painel do Comendador</div>":"");
  var p=PROJ.filter(function(x){return x.id===ATUAL;})[0];if(!p){st(tabs+"<div class=\"vazio\">"+(LEITURA?"Nenhuma viagem realizada por enquanto.":("Nenhuma viagem "+(LADO==="futura"?"futura":"passada")+" ainda."+(LADO==="futura"?" Use <b>+ Nova viagem</b>.":"")))+"</div>");return;}
  var fs=ARQ.filter(function(x){return x.projeto_id===p.id;}),vs=fs.filter(function(x){return x.tipo==="video";}),hs=fs.filter(function(x){return x.tipo==="html";}),ps=fs.filter(function(x){return x.tipo==="pdf";}),ds=fs.filter(function(x){return x.tipo!=="video"&&x.tipo!=="html"&&x.tipo!=="pdf";});
  var h="<div class=\"proj\"><div class=\"ph\"><div><h2>"+esc(p.titulo)+"</h2>"+(p.subtitulo?"<div class=\"sub\">"+esc(p.subtitulo)+"</div>":"")+(p.data_fim?"<div class=\"fim\">"+(p.situacao==="passada"?"Realizada · terminou em ":"Termina em ")+dataBR(p.data_fim)+"</div>":(LEITURA?"":"<div class=\"fim\">Sem data de término</div>"))+"</div><div class=\"ed\"><a onclick=\"editarProj()\">editar nome</a><a onclick=\"editarFim()\">data de término</a>"+(TEM_SIT?"<a onclick=\"moverProj()\">mover para "+(p.situacao==="futura"?"Passadas":"Futuras")+"</a>":"")+"<a class=\"r\" onclick=\"removerProj()\">remover viagem</a></div></div>";
  var seq=seqDe(p.id);
  h+=(vs.length?"":"<div class=\"grp\">Vídeos</div><div class=\"vazio\">Nenhum vídeo ainda.</div>")+seqH(seq);
  h+="<div class=\"up\"><label class=\"btn\">+ Adicionar vídeo ou documento<input type=\"file\" multiple accept=\"video/*,application/pdf,.pdf,.html,.htm,image/*,.doc,.docx,.xls,.xlsx,.ppt,.pptx\" style=\"display:none\" onchange=\"enviar(this)\"></label><div class=\"hint\">Vídeos (MP4, MOV), PDF, páginas HTML, imagens, Word, Excel e PowerPoint · até "+MAXMB+" MB por arquivo</div><div class=\"bar\" id=\"bar\"><i></i></div><div class=\"hint\" id=\"upMsg\"></div></div></div>";
  if(!vs.length&&!hs.length&&!ps.length&&!ds.length)h=h.replace("<div class=\"grp\">Vídeos</div><div class=\"vazio\">Nenhum vídeo ainda.</div>","<div class=\"vazio\" style=\"margin-top:18px;\">Nenhum vídeo ou documento ainda.</div>");
  st(tabs+h);carregarEmbeds();montarFlips();}
function vidH(v){return "<div class=\"vid\"><video controls playsinline preload=\"metadata\" src=\""+esc(URLS[v.path]||"")+"#t=0.1\"></video><div class=\"t\">"+esc(v.titulo)+"<span class=\"x\">"+setas(v.id)+"<a onclick=\"waArq('"+v.id+"',this)\" style=\"color:#fff;background:#8f1d24;border-radius:999px;padding:2px 9px;\">WhatsApp</a><a href=\""+esc(URLS[v.path]||"#")+"\" download target=\"_blank\" rel=\"noopener\">baixar</a><a onclick=\"renomear('"+v.id+"')\">renomear</a><a onclick=\"remover('"+v.id+"')\" style=\"color:#e6a0a5;\">remover</a></span></div></div>";}
function htmlH(d){return "<div class=\"grp\">"+esc(d.titulo)+"</div><div class=\"emb\"><iframe data-path=\""+esc(d.path)+"\" title=\""+esc(d.titulo)+"\" loading=\"lazy\"></iframe></div><div class=\"embx\">"+setas(d.id)+"<a onclick=\"waArq('"+d.id+"',this)\" style=\"color:#fff;background:#8f1d24;border-radius:999px;padding:2px 10px;\">WhatsApp</a><a onclick=\"abrir('"+d.id+"')\">&#x26F6; tela cheia</a><a href=\""+esc(URLS[d.path]||"#")+"\" download target=\"_blank\" rel=\"noopener\">baixar</a><a onclick=\"renomear('"+d.id+"')\">renomear</a><a class=\"r\" onclick=\"remover('"+d.id+"')\">remover</a></div>";}
function pdfH(d){return "<div class=\"grp\">"+esc(d.titulo)+"</div><div class=\"flip\" data-id=\""+d.id+"\"><div class=\"fl-vp\"><div class=\"fl-stage\"><img class=\"fl-cur\" alt=\"\"><div class=\"fl-turn\"><img alt=\"\"></div><div class=\"fl-load\">Carregando o documento…</div><div class=\"fl-hit l\"></div><div class=\"fl-hit r\"></div></div></div><div class=\"fl-nav\"><button data-a=\"first\" aria-label=\"Primeira página\">&#10218;</button><button data-a=\"prev\">&#8249; Ant.</button><span class=\"fl-pg\">…</span><button data-a=\"next\">Próx. &#8250;</button><button data-a=\"last\" aria-label=\"Última página\">&#10219;</button><span class=\"fl-zg\"><button data-a=\"zm\" class=\"fl-zb\" aria-label=\"Diminuir\">&#128269; &minus;</button><span class=\"fl-zl\">100%</span><button data-a=\"zp\" class=\"fl-zb\" aria-label=\"Aumentar\">&#128269; +</button></span></div><button class=\"fl-x\" aria-label=\"Fechar\">&#10005; Fechar</button></div><div class=\"embx\">"+setas(d.id)+"<a onclick=\"waArq('"+d.id+"',this)\" style=\"color:#fff;background:#8f1d24;border-radius:999px;padding:2px 10px;\">WhatsApp</a><a onclick=\"abrir('"+d.id+"')\">&#x26F6; tela cheia</a><a href=\""+esc(URLS[d.path]||"#")+"\" download target=\"_blank\" rel=\"noopener\">baixar</a><a onclick=\"renomear('"+d.id+"')\">renomear</a><a class=\"r\" onclick=\"remover('"+d.id+"')\">remover</a></div>";}
function docH(d){var lab={pdf:"PDF",html:"HTML",imagem:"IMG"}[d.tipo]||"ARQ";return "<div class=\"doc\"><div class=\"ic"+(d.tipo==="html"?" h":"")+"\">"+lab+"</div><div class=\"n\"><b>"+esc(d.titulo)+"</b><span>"+(d.tipo==="html"?"página interativa · ":"")+mb(d.tamanho)+"</span><div>"+setas(d.id)+"<a class=\"lk\" onclick=\"renomear('"+d.id+"')\">renomear</a> &middot; <a class=\"lk r\" onclick=\"remover('"+d.id+"')\">remover</a></div></div><div class=\"x\"><button class=\"b wa\" onclick=\"waArq('"+d.id+"',this)\">WhatsApp</button><button class=\"b s\" onclick=\"abrir('"+d.id+"')\">Abrir</button><a class=\"b g\" href=\""+esc(URLS[d.path]||"#")+"\" download target=\"_blank\" rel=\"noopener\">Baixar</a></div></div>";}
function setas(id){return "<a class=\"seta\" title=\"Subir\" onclick=\"moverArq('"+id+"',-1)\">&#8593;</a><a class=\"seta\" title=\"Descer\" onclick=\"moverArq('"+id+"',1)\">&#8595;</a>";}
function seqDe(pid){var fs=ARQ.filter(function(x){return x.projeto_id===pid;});var custom=fs.some(function(x){return x.ordem<0;});if(custom)return fs.slice().sort(function(a,b){return (a.ordem-b.ordem)||(a.created_at<b.created_at?-1:1);});var t=function(x){return x.tipo==="video"?0:x.tipo==="html"?1:x.tipo==="pdf"?2:3;};return fs.map(function(x,i){return [x,i];}).sort(function(a,b){return (t(a[0])-t(b[0]))||(a[1]-b[1]);}).map(function(a){return a[0];});}
function seqH(seq){var h="",i=0;while(i<seq.length){var x=seq[i];if(x.tipo==="video"){var g=[];while(i<seq.length&&seq[i].tipo==="video"){g.push(seq[i]);i++;}h+="<div class=\"grp\">Vídeos</div><div class=\"vids\">"+g.map(vidH).join("")+"</div>";}else if(x.tipo==="html"){h+=htmlH(x);i++;}else if(x.tipo==="pdf"){h+=pdfH(x);i++;}else{var g2=[];while(i<seq.length&&["video","html","pdf"].indexOf(seq[i].tipo)<0){g2.push(seq[i]);i++;}h+="<div class=\"grp\">Outros documentos</div>"+g2.map(docH).join("");}}return h;}
async function moverArq(id,dir){var seq=seqDe(ATUAL),i=seq.findIndex(function(x){return x.id===id;}),j=i+dir;if(i<0||j<0||j>=seq.length)return;var t=seq[i];seq[i]=seq[j];seq[j]=t;
  var rs=await Promise.all(seq.map(function(x,k){return sb.from("viagem_arquivos").update({ordem:-10000+k*10}).eq("id",x.id);}));var e=rs.filter(function(r){return r.error;})[0];if(e){alert(e.error.message);}await carregar();}
var BLOBS={};async function blobDe(path){if(BLOBS[path])return BLOBS[path];var t=await (await fetch(URLS[path])).text();BLOBS[path]=URL.createObjectURL(new Blob([t],{type:"text/html"}));return BLOBS[path];}
function carregarEmbeds(){document.querySelectorAll(".emb iframe[data-path]").forEach(function(f){var pth=f.getAttribute("data-path");if(!URLS[pth])return;blobDe(pth).then(function(u){f.src=u;}).catch(function(){f.outerHTML="<div class=\"vazio\">Não consegui carregar esta página.</div>";});});}
function lado(l){LADO=l;ATUAL=null;var f=PROJ.filter(function(x){return x.situacao===l;})[0];if(f)ATUAL=f.id;try{history.replaceState(null,"",ATUAL?"?p="+ATUAL:location.pathname);}catch(e){}render();}
async function editarFim(){var p=PROJ.filter(function(x){return x.id===ATUAL;})[0];if(!p)return;var t=prompt("Data de término da viagem (dd/mm/aaaa).\nNo dia seguinte, a viagem passa sozinha para o Painel do Comendador.\nDeixe vazio para não ter data.",dataBR(p.data_fim));if(t==null)return;var iso=t.trim()?isoDe(t):null;if(t.trim()&&!iso){alert("Use o formato dd/mm/aaaa, por exemplo 22/12/2026.");return;}
  var r=await sb.from("viagem_projetos").update({data_fim:iso}).eq("id",p.id);if(r.error){alert(/data_fim/.test(r.error.message)?"Falta rodar no Supabase o SQL viagens_comendador.sql.":r.error.message);return;}await carregar();toast(iso?"✔ Termina em "+dataBR(iso):"✔ Sem data de término");}
async function moverProj(){var p=PROJ.filter(function(x){return x.id===ATUAL;})[0];if(!p)return;var nv=p.situacao==="futura"?"passada":"futura";if(!confirm("Mover \""+p.titulo+"\" para "+(nv==="passada"?"Passadas":"Futuras")+"?\n\nOs vídeos e documentos vão junto."))return;
  var upd={situacao:nv};if(nv==="futura"&&p.data_fim&&(""+p.data_fim).slice(0,10)<hojeISO())upd.data_fim=null;var r=await sb.from("viagem_projetos").update(upd).eq("id",p.id);if(r.error){alert(r.error.message);return;}LADO=nv;await carregar();toast("✔ Movida para "+(nv==="passada"?"Passadas":"Futuras"));}
function aba(id){ATUAL=id;try{history.replaceState(null,"","?p="+id);}catch(e){}render();}
async function enviar(inp){var fs=Array.prototype.slice.call(inp.files||[]);inp.value="";if(!fs.length)return;var m=document.getElementById("upMsg"),bar=document.getElementById("bar");
  var grandes=fs.filter(function(f){return f.size>MAXMB*1048576;});if(grandes.length){m.style.color="#8f1d24";m.textContent="Arquivo maior que "+MAXMB+" MB: "+grandes.map(function(f){return f.name+" ("+mb(f.size)+")";}).join(", ")+". Reduza o tamanho e envie de novo.";fs=fs.filter(function(f){return f.size<=MAXMB*1048576;});if(!fs.length)return;}
  bar.style.display="block";var base=ARQ.filter(function(x){return x.projeto_id===ATUAL;}).length;
  for(var i=0;i<fs.length;i++){var f=fs[i];m.style.color="#5b5446";m.textContent="Enviando "+(i+1)+" de "+fs.length+": "+f.name+" ("+mb(f.size)+")… não feche a página.";bar.firstChild.style.width=Math.round(i/fs.length*100+5)+"%";
    var tp=tipoDe(f),path=ATUAL+"/"+Date.now()+"_"+limpo(f.name);
    var up=await sb.storage.from(BK).upload(path,f,{contentType:f.type||(tp==="html"?"text/html":"application/octet-stream"),upsert:false});
    if(up.error){m.style.color="#8f1d24";m.textContent="Erro ao enviar "+f.name+": "+up.error.message+(/size|large|exceed/i.test(up.error.message)?" (arquivo grande demais)":"");bar.style.display="none";await carregar();return;}
    var r=await sb.from("viagem_arquivos").insert({projeto_id:ATUAL,titulo:tituloDe(f.name),tipo:tp,path:path,mime:f.type||null,tamanho:f.size,ordem:(base+i+1)*10});
    if(r.error){m.style.color="#8f1d24";m.textContent="Erro: "+r.error.message;bar.style.display="none";return;}}
  bar.firstChild.style.width="100%";await carregar();toast("✔ "+(fs.length>1?fs.length+" arquivos enviados":"Arquivo enviado"));}
async function abrir(id){var d=ARQ.filter(function(x){return x.id===id;})[0];if(!d)return;var u=URLS[d.path];if(!u){toast("Não consegui abrir o arquivo.","#8f1d24");return;}
  if(d.tipo==="html"){toast("Abrindo…","#1e2a56");try{var bl=await blobDe(d.path);document.getElementById("vT").textContent=d.titulo;document.getElementById("vF").src=bl;document.getElementById("viewer").style.display="flex";document.getElementById("toast").style.opacity=0;document.body.style.overflow="hidden";}catch(e){toast("Não consegui abrir: "+e.message,"#8f1d24");}return;}
  if(d.tipo==="pdf"){var stp=FL[d.path];if(stp&&stp.doc&&stp.el&&document.body.contains(stp.el)){entrarCheio(stp);return;}}
  window.open(u,"_blank","noopener");}
var EXT={video:"mp4",pdf:"pdf",html:"html",imagem:"jpg"};
function nomeArq(d){var e=(d.path.match(/\.([A-Za-z0-9]{2,5})$/)||[])[1]||EXT[d.tipo]||"bin";return d.titulo.replace(/[\\/:*?"<>|]+/g," ").trim()+"."+e.toLowerCase();}
function msgWa(d){var p=PROJ.filter(function(x){return x.id===d.projeto_id;})[0];return (p?p.titulo+" · ":"")+d.titulo+"\nCommanderie de Bordeaux do Brasil\nBordeaux, toujours Bordeaux.";}
var PRONTO={};
async function waArq(id,btn){var d=ARQ.filter(function(x){return x.id===id;})[0];if(!d)return;var txt=msgWa(d),f=PRONTO[id];
  if(!f){var lab=btn.textContent;btn.textContent="Preparando…";btn.style.pointerEvents="none";toast("Preparando "+(d.tipo==="video"?"o vídeo":"o arquivo")+(d.tamanho?" ("+mb(d.tamanho)+")":"")+"…","#1e2a56");
    try{var bl=await (await fetch(URLS[d.path])).blob();var mime=d.mime||{pdf:"application/pdf",video:"video/mp4",html:"text/html",imagem:"image/jpeg"}[d.tipo]||bl.type||"application/octet-stream";
      f=new File([bl],nomeArq(d),{type:mime});PRONTO[id]=f;}catch(e){btn.textContent=lab;btn.style.pointerEvents="";toast("Não consegui baixar o arquivo: "+e.message,"#8f1d24");return;}
    btn.textContent=lab;btn.style.pointerEvents="";}
  if(navigator.canShare&&navigator.canShare({files:[f]})){
    try{await navigator.share({files:[f],text:txt,title:d.titulo});return;}
    catch(e){if(e&&e.name==="AbortError")return;
      // o celular pede um novo toque depois do download
      btn.textContent="✔ Pronto · toque para enviar";btn.style.background="#2f6b3a";btn.style.color="#fff";toast("Arquivo pronto. Toque de novo em \u201CPronto · toque para enviar\u201D.","#2f6b3a");return;}}
  var a=document.createElement("a");a.href=URL.createObjectURL(f);a.download=f.name;document.body.appendChild(a);a.click();setTimeout(function(){URL.revokeObjectURL(a.href);a.remove();},4000);
  toast("Arquivo baixado. No WhatsApp Web, arraste o arquivo para a conversa.","#2f6b3a");
  window.open("https://wa.me/?text="+encodeURIComponent(txt),"_blank");}

/* ---------- PDF folheando na aba ---------- */
var PDFJS="https://cdnjs.cloudflare.com/ajax/libs/pdf.js/3.11.174/",FL={};
function carregaScript(u){return new Promise(function(ok,er){var x=document.createElement("script");x.src=u;x.onload=ok;x.onerror=er;document.head.appendChild(x);});}
async function pdfLib(){if(!window.pdfjsLib){await carregaScript(PDFJS+"pdf.min.js");window.pdfjsLib.GlobalWorkerOptions.workerSrc=PDFJS+"pdf.worker.min.js";}return window.pdfjsLib;}
function montarFlips(){document.querySelectorAll(".flip[data-id]").forEach(function(el){var d=ARQ.filter(function(x){return x.id===el.getAttribute("data-id");})[0];if(d)montarFlip(el,d);});}
async function montarFlip(el,d){var st=FL[d.path];
  try{if(!st){st=FL[d.path]={i:1,cache:{},pend:{}};var lib=await pdfLib();st.doc=await lib.getDocument({url:URLS[d.path]}).promise;st.n=st.doc.numPages;var p1=await st.doc.getPage(1),vp=p1.getViewport({scale:1});st.r=vp.width/vp.height;}
    else if(!st.doc){await new Promise(function(r){var t=setInterval(function(){if(st.doc||st.erro){clearInterval(t);r();}},150);});if(st.erro)throw st.erro;}}
  catch(e){if(st)st.erro=e;delete FL[d.path];el.innerHTML="<div class=\"vazio\">Não consegui mostrar este PDF aqui. Use <b>tela cheia</b> ou <b>baixar</b>.</div>";return;}
  st.el=el;var stg=el.querySelector(".fl-stage");stg.style.aspectRatio=st.r;stg.style.width="min(100%, calc(76vh * "+st.r.toFixed(4)+"))";
  el.querySelectorAll(".fl-nav button").forEach(function(b){b.onclick=function(e){e.stopPropagation();var a=b.getAttribute("data-a");if(a==="zp"||a==="zm"){entrarCheio(st);zoomPasso(st,a==="zp"?1:-1);return;}irPag(st,a==="first"?1:a==="last"?st.n:a==="prev"?st.i-1:st.i+1);};});
  el.querySelector(".fl-hit.l").onclick=function(e){e.stopPropagation();irPag(st,st.i-1);};el.querySelector(".fl-hit.r").onclick=function(e){e.stopPropagation();irPag(st,st.i+1);};
  stg.onclick=function(){if(!st.cheio)entrarCheio(st);};
  var ultT=0;stg.addEventListener("dblclick",function(e){e.preventDefault();entrarCheio(st);zoomPasso(st,(st.z||1)>=3?-9:1);});stg.addEventListener("touchend",function(e){var t=Date.now();if(t-ultT<320){e.preventDefault();entrarCheio(st);zoomPasso(st,(st.z||1)>=3?-9:1);ultT=0;return;}ultT=t;});
  var vp=el.querySelector(".fl-vp"),arr=null;vp.addEventListener("mousedown",function(e){if((st.z||1)<=1||e.button!==0)return;arr={x:e.clientX,y:e.clientY,l:vp.scrollLeft,t:vp.scrollTop};vp.classList.add("arr");e.preventDefault();});addEventListener("mousemove",function(e){if(!arr)return;vp.scrollLeft=arr.l-(e.clientX-arr.x);vp.scrollTop=arr.t-(e.clientY-arr.y);});addEventListener("mouseup",function(){if(arr){arr=null;vp.classList.remove("arr");}});
  var fx=el.querySelector(".fl-x");if(fx)fx.onclick=function(e){e.stopPropagation();sairCheio(st);};
  var x0=null;stg.addEventListener("touchstart",function(e){x0=e.touches[0].clientX;},{passive:true});stg.addEventListener("touchend",function(e){if((st.z||1)>1){x0=null;return;}if(x0==null)return;var dx=e.changedTouches[0].clientX-x0;x0=null;if(Math.abs(dx)>40)irPag(st,st.i+(dx<0?1:-1));},{passive:true});
  var src=await pagImg(st,st.i);el.querySelector(".fl-cur").src=src;el.querySelector(".fl-load").style.display="none";pgLabel(st);pagImg(st,st.i+1);}
function pgLabel(st){var e=st.el&&st.el.querySelector(".fl-pg");if(e)e.textContent=st.i+" / "+st.n;}
function pagImg(st,i){if(i<1||i>st.n)return Promise.resolve(null);if(st.cache[i])return Promise.resolve(st.cache[i]);if(st.pend[i])return st.pend[i];
  st.pend[i]=(async function(){var pg=await st.doc.getPage(i),vp=pg.getViewport({scale:1});var sw=st.el?(st.el.querySelector(".fl-stage")||st.el).clientWidth:900;var w=Math.min(3200,Math.max(900,sw*(window.devicePixelRatio||1)));var v=pg.getViewport({scale:w/vp.width});
    var c=document.createElement("canvas");c.width=Math.round(v.width);c.height=Math.round(v.height);await pg.render({canvasContext:c.getContext("2d"),viewport:v}).promise;st.cache[i]=c.toDataURL("image/jpeg",0.86);delete st.pend[i];return st.cache[i];})();
  return st.pend[i];}
var ZN=[1,1.5,2,3];
function tamStage(st){var stg=st.el.querySelector(".fl-stage"),z=st.cheio?(st.z||1):1;stg.style.width=st.cheio?("calc(min(96vw, calc((100vh - 130px) * "+st.r.toFixed(4)+")) * "+z+")"):("min(100%, calc(76vh * "+st.r.toFixed(4)+"))");st.el.classList.toggle("zoom",z>1);var l=st.el.querySelector(".fl-zl");if(l)l.textContent=Math.round(z*100)+"%";}
function zoomPasso(st,d){var i=ZN.indexOf(st.z||1);i=Math.max(0,Math.min(ZN.length-1,(i<0?0:i)+d));if(ZN[i]===(st.z||1))return;var vp=st.el.querySelector(".fl-vp"),cx=(vp.scrollLeft+vp.clientWidth/2)/(vp.scrollWidth||1),cy=(vp.scrollTop+vp.clientHeight/2)/(vp.scrollHeight||1);st.z=ZN[i];tamStage(st);
  requestAnimationFrame(function(){vp.scrollLeft=cx*vp.scrollWidth-vp.clientWidth/2;vp.scrollTop=cy*vp.scrollHeight-vp.clientHeight/2;});st.cache={};st.pend={};pagImg(st,st.i).then(function(u){if(u&&!st.busy)st.el.querySelector(".fl-cur").src=u;});}
function entrarCheio(st){if(st.cheio||!st.el)return;st.cheio=true;st.el.classList.add("cheio");document.body.style.overflow="hidden";tamStage(st);st.cache={};st.pend={};pagImg(st,st.i).then(function(u){if(u&&!st.busy)st.el.querySelector(".fl-cur").src=u;});pagImg(st,st.i+1);}
function sairCheio(st){if(!st.cheio)return;st.cheio=false;st.z=1;st.el.classList.remove("cheio");document.body.style.overflow="";tamStage(st);fecharZoom();}
async function zoomPag(st){var z=document.getElementById("flZoom");if(!z){z=document.createElement("div");z.id="flZoom";z.innerHTML="<button class=\"zx\">&#10005; Fechar</button><div class=\"zi\"><img alt=\"\"></div><div class=\"zh\">Arraste para ver toda a página · use os dedos para aproximar</div>";document.body.appendChild(z);z.querySelector(".zx").onclick=fecharZoom;}
  var im=z.querySelector("img");im.src=st.cache[st.i]||st.el.querySelector(".fl-cur").src;z.style.display="block";z.scrollTop=0;z.scrollLeft=0;
  try{var pg=await st.doc.getPage(st.i),vp=pg.getViewport({scale:1}),w=Math.min(2600,Math.max(1400,innerWidth*2*(window.devicePixelRatio||1))),v=pg.getViewport({scale:w/vp.width});var c=document.createElement("canvas");c.width=Math.round(v.width);c.height=Math.round(v.height);await pg.render({canvasContext:c.getContext("2d"),viewport:v}).promise;im.src=c.toDataURL("image/jpeg",0.9);}catch(e){}}
function fecharZoom(){var z=document.getElementById("flZoom");if(z)z.style.display="none";}
document.addEventListener("keydown",function(e){var ch=Object.keys(FL).map(function(k){return FL[k];}).filter(function(x){return x.cheio;})[0];if(!ch)return;
  if(e.key==="+"||e.key==="="){zoomPasso(ch,1);e.preventDefault();return;}if(e.key==="-"||e.key==="_"){zoomPasso(ch,-1);e.preventDefault();return;}
  if(e.key==="Escape"){if((ch.z||1)>1){zoomPasso(ch,-9);}else sairCheio(ch);}});
async function irPag(st,j){if(st.doc&&!st.cheio&&j>=1&&j<=st.n)entrarCheio(st);if(!st.doc||st.busy||j<1||j>st.n||j===st.i)return;st.busy=true;var el=st.el,cur=el.querySelector(".fl-cur"),tn=el.querySelector(".fl-turn"),ti=tn.querySelector("img");
  var src=await pagImg(st,j),fwd=j>st.i;
  tn.style.transition="none";
  if(fwd){ti.src=cur.src;tn.style.transform="rotateY(0deg)";tn.style.opacity=1;tn.style.display="block";cur.src=src;void tn.offsetWidth;tn.style.transition="transform .6s cubic-bezier(.45,.05,.3,1), opacity .6s ease-in";tn.style.transform="rotateY(-115deg)";tn.style.opacity=0;}
  else{ti.src=src;tn.style.transform="rotateY(-115deg)";tn.style.opacity=0;tn.style.display="block";void tn.offsetWidth;tn.style.transition="transform .6s cubic-bezier(.45,.05,.3,1), opacity .45s ease-out";tn.style.transform="rotateY(0deg)";tn.style.opacity=1;}
  st.i=j;pgLabel(st);
  setTimeout(function(){if(!fwd)cur.src=src;tn.style.display="none";st.busy=false;pagImg(st,j+1);pagImg(st,j-1);},620);}
document.addEventListener("keydown",function(e){if(document.getElementById("viewer").style.display==="flex")return;if(e.key!=="ArrowRight"&&e.key!=="ArrowLeft")return;var t=e.target&&e.target.tagName;if(t==="INPUT"||t==="TEXTAREA")return;
  var vis=Object.keys(FL).map(function(k){return FL[k];}).filter(function(st){if(!st.el||!document.body.contains(st.el))return false;var r=st.el.getBoundingClientRect();return r.top<innerHeight*0.6&&r.bottom>innerHeight*0.3;})[0];if(vis)irPag(vis,vis.i+(e.key==="ArrowRight"?1:-1));});
function fecharViewer(){var f=document.getElementById("vF");f.src="about:blank";document.getElementById("viewer").style.display="none";document.body.style.overflow="";}
async function renomear(id){var d=ARQ.filter(function(x){return x.id===id;})[0];if(!d)return;var t=prompt("Título:",d.titulo);if(t==null||!t.trim())return;var r=await sb.from("viagem_arquivos").update({titulo:t.trim()}).eq("id",id);if(r.error){alert(r.error.message);return;}await carregar();}
async function remover(id){var d=ARQ.filter(function(x){return x.id===id;})[0];if(!d)return;if(!confirm("Remover \""+d.titulo+"\"?\n\nO arquivo é apagado e não dá para desfazer."))return;
  var r=await sb.from("viagem_arquivos").delete().eq("id",id);if(r.error){alert(r.error.message);return;}try{await sb.storage.from(BK).remove([d.path]);}catch(e){}await carregar();toast("Removido");}
async function novoProj(){var t=prompt("Nome da nova viagem "+(LADO==="futura"?"futura":"passada")+" (ex.: Setembro 2029 · Champagne):");if(t==null||!t.trim())return;var s=prompt("Subtítulo (opcional):","");var df=prompt("Data de término (dd/mm/aaaa, opcional).\nNo dia seguinte, a viagem passa sozinha para o Painel do Comendador.","");var dfi=df&&df.trim()?isoDe(df):null;
  var rec={titulo:t.trim(),subtitulo:(s||"").trim()||null,ordem:(PROJ.length+1)*10};if(dfi)rec.data_fim=dfi;if(TEM_SIT)rec.situacao=LADO;var r=await sb.from("viagem_projetos").insert(rec).select().single();if(r.error){alert(r.error.message);return;}ATUAL=r.data.id;await carregar();}
async function editarProj(){var p=PROJ.filter(function(x){return x.id===ATUAL;})[0];if(!p)return;var t=prompt("Nome da viagem:",p.titulo);if(t==null||!t.trim())return;var s=prompt("Subtítulo (opcional):",p.subtitulo||"");if(s==null)s=p.subtitulo||"";
  var r=await sb.from("viagem_projetos").update({titulo:t.trim(),subtitulo:s.trim()||null}).eq("id",p.id);if(r.error){alert(r.error.message);return;}await carregar();}
async function removerProj(){var p=PROJ.filter(function(x){return x.id===ATUAL;})[0];if(!p)return;var n=ARQ.filter(function(x){return x.projeto_id===p.id;});
  if(n.length){alert("Este projeto ainda tem "+n.length+" arquivo(s). Remova os arquivos antes de remover a viagem.");return;}
  if(!confirm("Remover a viagem \""+p.titulo+"\"?"))return;var r=await sb.from("viagem_projetos").delete().eq("id",p.id);if(r.error){alert(r.error.message);return;}ATUAL=null;await carregar();}
document.addEventListener("keydown",function(e){if(e.key==="Escape")fecharViewer();});
init();
