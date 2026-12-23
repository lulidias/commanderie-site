/* Cartão de Boas Festas como IMAGEM (PNG), personalizado — para enviar direto no WhatsApp.
   cartaoFestasPNG({pt:"Caro Comendador Jaime", fr:"Cher Commandeur Jaime", sem:-1})  (sem = nº do Mestre que recebe, 0–4, para tirar a assinatura dele) -> Promise<Blob>
   Mesmo visual de boas-festas.html, desenhado num canvas (sem link, sem legenda). */
(function(){
  var FONTES="https://fonts.googleapis.com/css2?family=Cinzel:wght@400;600&family=Mrs+Saint+Delafield&family=Cormorant+Garamond:ital,wght@0,500;0,600;1,500;1,600&display=swap";
  window.CF_MESTRES=null;var MESTRES=[["Luli D.","Luli Dias","São Paulo"],["Leandro A.","Leandro Almeida","Rio de Janeiro"],["Tito D.","Tito Dias","Recife"],["Abner A.","Abner Almeida","Curitiba"],["Jadir E.","Jadir Engers","Porto Alegre"]];
  var PT="Neste fim de ano, erguemos as nossas taças a você e aos seus. Que o Natal traga a alegria das mesas partilhadas e que 2027 seja um grande millésime: rico em encontros, em amizade e em belos vinhos de Bordeaux.";
  var FR="En cette fin d’année, nous levons nos verres à vous et aux vôtres. Que Noël vous apporte la joie des tables partagées et que 2027 soit un grand millésime : riche en rencontres, en amitié et en beaux vins de Bordeaux.";
  var OURO="#d2b26a",OURO2="#e7cf8f",CLARO="#f6e7bd",TXT="#e9dfc6",CINZA="#cbbf9f";
  var pronto=null;
  function img(src){return new Promise(function(ok){var i=new Image();i.onload=function(){ok(i);};i.onerror=function(){ok(null);};i.src=src;});}
  function preparar(){if(pronto)return pronto;
    var css=new Promise(function(ok){var l=document.querySelector('link[data-cf]');if(l){ok();return;}l=document.createElement("link");l.rel="stylesheet";l.href=FONTES;l.setAttribute("data-cf","1");l.onload=function(){ok();};l.onerror=function(){ok();};document.head.appendChild(l);});
    var fs=["400 40px Cinzel","600 40px Cinzel","40px 'Mrs Saint Delafield'","500 40px 'Cormorant Garamond'","italic 600 40px 'Cormorant Garamond'","italic 500 40px 'Cormorant Garamond'"];
    var esperaFontes=css.then(function(){return (document.fonts&&document.fonts.load)?Promise.all(fs.map(function(f){return document.fonts.load(f,"ÂÊçé Bordeaux").catch(function(){});})):null;});
    var limite=new Promise(function(ok){setTimeout(ok,6000);});
    pronto=Promise.all([Promise.race([esperaFontes,limite]),img("img/brasao-ouro.png"),img("img/assinatura-manu-ouro.png")]).then(function(r){return {brasao:r[1],ass:r[2]};});
    return pronto;}
  /* texto com espaçamento entre letras, centralizado em x */
  function esp(c,t,x,y,ls){var w=0,i;for(i=0;i<t.length;i++)w+=c.measureText(t[i]).width+(i<t.length-1?ls:0);var p=x-w/2;for(i=0;i<t.length;i++){c.fillText(t[i],p,y);p+=c.measureText(t[i]).width+ls;}return w;}
  function quebra(c,t,max){var ps=t.split(" "),L=[],l="";ps.forEach(function(p){var tt=l?l+" "+p:p;if(c.measureText(tt).width>max&&l){L.push(l);l=p;}else l=tt;});if(l)L.push(l);return L;}
  function desenhar(c,W,R,draw){var y=0,cx=W/2,M=56,IN=M+52,maxT=W-2*IN-40;
    c.textAlign="left";c.textBaseline="alphabetic";
    if(draw){var g=c.createRadialGradient(cx,0,40,cx,0,c.canvas.height*1.05);g.addColorStop(0,"#26366e");g.addColorStop(.45,"#162043");g.addColorStop(1,"#0b1126");c.fillStyle=g;c.fillRect(0,0,W,c.canvas.height);
      /* brilhos */ var s=7;function rnd(){s=(s*9301+49297)%233280;return s/233280;}for(var k=0;k<170;k++){var px=rnd()*W,py=rnd()*c.canvas.height,r=rnd()*2.2+.6;c.globalAlpha=.25+rnd()*.55;c.fillStyle=OURO2;if(rnd()<.2){var q=r*3.2;c.beginPath();c.moveTo(px,py-q);c.lineTo(px+q*.28,py-q*.28);c.lineTo(px+q,py);c.lineTo(px+q*.28,py+q*.28);c.lineTo(px,py+q);c.lineTo(px-q*.28,py+q*.28);c.lineTo(px-q,py);c.lineTo(px-q*.28,py-q*.28);c.closePath();c.fill();}else{c.beginPath();c.arc(px,py,r,0,7);c.fill();}}c.globalAlpha=1;
      /* cartão */ var H=c.canvas.height;var cg=c.createLinearGradient(0,M,0,H-M);cg.addColorStop(0,"rgba(30,42,86,.93)");cg.addColorStop(1,"rgba(17,25,54,.95)");c.fillStyle=cg;c.fillRect(M,M,W-2*M,H-2*M);
      c.strokeStyle="rgba(210,178,106,.6)";c.lineWidth=2;c.strokeRect(M,M,W-2*M,H-2*M);c.strokeStyle="rgba(210,178,106,.45)";c.lineWidth=1.5;c.strokeRect(M+14,M+14,W-2*M-28,H-2*M-28);
      c.strokeStyle=OURO;c.lineWidth=2.5;var a=70,o=M+30;[[o,o,1,1],[W-o,o,-1,1],[o,H-o,1,-1],[W-o,H-o,-1,-1]].forEach(function(p){c.beginPath();c.moveTo(p[0],p[1]+p[3]*a);c.lineTo(p[0],p[1]);c.lineTo(p[0]+p[2]*a,p[1]);c.stroke();});
      /* ramo e taça */ c.save();c.translate(M+18,M+14);c.scale(1.7,1.7);c.strokeStyle=OURO;c.lineWidth=1.2;c.lineCap="round";c.beginPath();c.moveTo(8,20);c.bezierCurveTo(40,22,70,34,118,70);[[30,23,-6,-12],[30,23,-12,2],[50,29,-4,-13],[50,29,-13,4],[70,38,-2,-13],[70,38,-12,6],[90,50,1,-13],[90,50,-11,8],[106,61,4,-11],[106,61,-9,9]].forEach(function(l){c.moveTo(l[0],l[1]);c.lineTo(l[0]+l[2],l[1]+l[3]);});c.stroke();c.fillStyle="#8f1d24";[[44,36,3.4],[50,40,3],[40,41,2.7]].forEach(function(b){c.beginPath();c.arc(b[0],b[1],b[2],0,7);c.fill();});c.restore();
      c.save();c.translate(W-M-92,M+44);c.scale(1.5,1.5);c.strokeStyle=OURO;c.lineWidth=1.3;c.beginPath();c.moveTo(8,4);c.lineTo(32,4);c.bezierCurveTo(32,22,28,32,20,34);c.bezierCurveTo(12,32,8,22,8,4);c.moveTo(20,34);c.lineTo(20,58);c.moveTo(11,64);c.lineTo(29,64);c.stroke();c.fillStyle="rgba(143,29,36,.9)";c.beginPath();c.moveTo(10.5,16);c.lineTo(29.5,16);c.bezierCurveTo(28.7,25,25.5,31,20,32.5);c.bezierCurveTo(14.5,31,11.3,25,10.5,16);c.fill();c.restore();}
    y=M+70;
    if(R.brasao){var bw=170,bh=bw*R.brasao.height/R.brasao.width;if(draw)c.drawImage(R.brasao,cx-bw/2,y,bw,bh);y+=bh+34;}else y+=60;
    c.font="400 22px Cinzel";c.fillStyle=OURO;if(draw)esp(c,"COMMANDERIE DE BORDEAUX DO BRASIL",cx,y,6);y+=86;
    c.fillStyle=CLARO;c.font="400 76px Cinzel";if(draw){c.shadowColor="rgba(210,178,106,.35)";c.shadowBlur=24;esp(c,"Boas Festas",cx,y,4);c.shadowBlur=0;}y+=58;
    c.font="italic 500 46px 'Cormorant Garamond'";c.fillStyle=OURO;if(draw){c.textAlign="center";c.fillText("&",cx,y);c.textAlign="left";}y+=76;
    c.font="400 76px Cinzel";c.fillStyle=CLARO;if(draw){c.shadowColor="rgba(210,178,106,.35)";c.shadowBlur=24;esp(c,"Joyeuses Fêtes",cx,y,4);c.shadowBlur=0;}y+=50;
    function orn(yy,w){if(!draw)return;c.strokeStyle=OURO;c.lineWidth=1.5;c.beginPath();c.moveTo(cx-w-18,yy);c.lineTo(cx-18,yy);c.moveTo(cx+18,yy);c.lineTo(cx+w+18,yy);c.stroke();c.fillStyle=OURO;c.beginPath();c.moveTo(cx,yy-11);c.lineTo(cx+3.5,yy-3.5);c.lineTo(cx+11,yy);c.lineTo(cx+3.5,yy+3.5);c.lineTo(cx,yy+11);c.lineTo(cx-3.5,yy+3.5);c.lineTo(cx-11,yy);c.lineTo(cx-3.5,yy-3.5);c.closePath();c.fill();}
    orn(y,120);y+=78;
    function bloco(sau,txt,voto){c.font="italic 600 44px 'Cormorant Garamond'";c.fillStyle=CLARO;if(draw){c.textAlign="center";c.fillText(sau+",",cx,y);}y+=56;
      c.font="500 34px 'Cormorant Garamond'";c.fillStyle=TXT;quebra(c,txt,maxT).forEach(function(l){if(draw){c.textAlign="center";c.fillText(l,cx,y);}y+=50;});c.textAlign="left";y+=14;
      c.font="400 25px Cinzel";c.fillStyle=OURO;quebra(c,voto.toUpperCase(),maxT).forEach(function(l){if(draw)esp(c,l,cx,y,3);y+=38;});}
    bloco(R.pt,PT,"Feliz Natal e um próspero Ano Novo!");y+=34;orn(y-12,60);y+=60;
    bloco(R.fr,FR,"Joyeux Noël et très belle année 2027 !");y+=48;
    /* assinaturas */
    if(R.ass){var aw=290,ah=aw*R.ass.height/R.ass.width;if(draw){c.shadowColor="rgba(210,178,106,.3)";c.shadowBlur=10;c.drawImage(R.ass,cx-aw/2,y,aw,ah);c.shadowBlur=0;}y+=ah+38;}
    c.font="400 32px Cinzel";c.fillStyle=CLARO;if(draw)esp(c,"Manu Brandão",cx,y,3);y+=40;
    c.font="500 30px 'Cormorant Garamond'";c.fillStyle=TXT;if(draw){c.textAlign="center";c.fillText("Grão-Mestre",cx,y);c.textAlign="left";}y+=40;
    if(draw){c.strokeStyle="rgba(210,178,106,.35)";c.lineWidth=1.2;c.beginPath();c.moveTo(IN,y);c.lineTo(W-IN,y);c.stroke();}y+=24;
    var colW=(W-2*IN)/3;
    function mestre(m,x,yy){c.font="64px 'Mrs Saint Delafield'";c.fillStyle=OURO2;if(draw){c.textAlign="center";c.shadowColor="rgba(210,178,106,.3)";c.shadowBlur=10;c.fillText(m[0],x,yy+62);c.shadowBlur=0;c.textAlign="left";}
      c.font="400 23px Cinzel";c.fillStyle=CLARO;if(draw)esp(c,m[1],x,yy+108,2);
      c.font="500 26px 'Cormorant Garamond'";c.fillStyle=TXT;if(draw){c.textAlign="center";c.fillText("Mestre",x,yy+142);c.font="italic 500 25px 'Cormorant Garamond'";c.fillStyle=CINZA;c.fillText(m[2],x,yy+174);c.textAlign="left";}}
    var MS=MESTRES.filter(function(m,i){return i!==R.sem;});
    if(MS.length===5){for(var i=0;i<3;i++)mestre(MS[i],IN+colW*(i+.5),y);y+=200;mestre(MS[3],cx-colW/2,y);mestre(MS[4],cx+colW/2,y);y+=240;}
    else{for(var k=0;k<MS.length;k+=2){if(k+1<MS.length){mestre(MS[k],cx-colW/2-20,y);mestre(MS[k+1],cx+colW/2+20,y);}else mestre(MS[k],cx,y);y+=(k+2>=MS.length?240:200);}}
    c.font="400 27px Cinzel";c.fillStyle=OURO2;if(draw){var lw=esp(c,"BORDEAUX, TOUJOURS BORDEAUX",cx,y,7);c.strokeStyle=OURO;c.lineWidth=1.5;c.beginPath();c.moveTo(cx-lw/2-70,y-9);c.lineTo(cx-lw/2-22,y-9);c.moveTo(cx+lw/2+22,y-9);c.lineTo(cx+lw/2+70,y-9);c.stroke();}
    y+=M+120;return y;}
  window.cartaoFestasMestres=MESTRES;window.cartaoFestasPNG=async function(o){var R=await preparar();R={brasao:R.brasao,ass:R.ass,pt:o.pt||"Caro amigo",fr:o.fr||"Cher ami",sem:(typeof o.sem==="number"?o.sem:-1)};
    var W=1080,cv=document.createElement("canvas"),c=cv.getContext("2d");cv.width=W;cv.height=100;var H=Math.ceil(desenhar(c,W,R,false));
    cv.width=W;cv.height=H;desenhar(c,W,R,true);
    return new Promise(function(ok){cv.toBlob(function(b){ok(b);},"image/png");});};
})();
