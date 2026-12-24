// SecretGift360 by GpM1978. Al cambiar algo, sube VERSION aquí y en sw.js.
{
const VERSION='v4',FECHA='24/12/2026',WEB='https://secretgift360.appsis360.com/',NAT=window.Android,HOSTED=!NAT&&window.top===window&&/^http/.test(location.protocol);
const base=()=>HOSTED?location.href.split('#')[0]:WEB;
const $=s=>document.querySelector(s),esc=s=>String(s??'').replace(/[&<>"']/g,c=>'&#'+c.charCodeAt(0)+';'),uid=()=>'i'+Math.random().toString(36).slice(2,9);
const rnd=n=>{const a=new Uint32Array(1),m=4294967296-4294967296%n;do crypto.getRandomValues(a);while(a[0]>=m);return a[0]%n};
const shuf=a=>{a=[...a];for(let i=a.length-1;i>0;i--){const j=rnd(i+1);[a[i],a[j]]=[a[j],a[i]]}return a};
/* sorteo */
const draw=s=>{const ids=s.people.map(p=>p.id),bad=new Set;
 s.ex.forEach(([a,b])=>{bad.add(a+b);bad.add(b+a)});if(s.prev&&s.useprev)for(const a in s.prev)bad.add(a+s.prev[a]);
 const ok=(a,b)=>a!==b&&!bad.has(a+b);
 if(ids.length<3)return{err:'Hacen falta al menos 3 personas para sortear.'};
 for(const a of ids){const n=s.people.find(p=>p.id===a).n;
  if(!ids.some(b=>ok(a,b)))return{err:n+' no puede regalar a nadie con estas reglas. Quita alguna de sus parejas prohibidas.'};
  if(!ids.some(b=>ok(b,a)))return{err:'Nadie puede regalar a '+n+' con estas reglas. Quita alguna de sus parejas prohibidas.'}}
 const good=m=>ids.every(a=>ok(a,m[a])&&!(s.norec&&m[m[a]]===a));
 for(let k=0;k<4000;k++){const r=shuf(ids),m={};ids.forEach((a,i)=>m[a]=r[i]);if(good(m))return{m}}
 const m={},used=new Set;let n=0;
 const go=()=>{const left=ids.filter(a=>!m[a]);if(!left.length)return true;if(++n>150000)return false;
  let best,opt;for(const a of left){const o=ids.filter(b=>!used.has(b)&&ok(a,b)&&!(s.norec&&m[b]===a));if(!opt||o.length<opt.length){best=a;opt=o}}
  for(const b of shuf(opt)){m[best]=b;used.add(b);if(go())return true;delete m[best];used.delete(b)}return false};
 return go()?{m}:{err:'No sale ninguna combinación con estas reglas. Quita alguna pareja prohibida o permite regalos recíprocos.'}};


/* Formato de enlaces #r- y #g-: no cambiarlo sin seguir leyendo el antiguo; hay mensajes ya enviados.
   enlace personal: lleva el resultado ofuscado, no cifrado */
const AB='abcdefghijklmnopqrstuvwxyz234567';
const pack=o=>{const k=1+rnd(255),r=[k];let p=k,out='',v=0,n=0;new TextEncoder().encode(JSON.stringify(o)).forEach(x=>{p=(p*73+41)&255;r.push(x^p)});for(const x of r){v=v<<8|x;n+=8;while(n>=5){out+=AB[v>>n-5&31];n-=5}v&=(1<<n)-1}if(n)out+=AB[v<<5-n&31];return out};
const unpack=t=>{try{const b=[];let v=0,n=0;for(const c of t){const i=AB.indexOf(c);if(i<0)return null;v=v<<5|i;n+=5;if(n>=8){b.push(v>>n-8&255);n-=8}v&=(1<<n)-1}let p=b[0];const o=JSON.parse(new TextDecoder('utf-8',{fatal:true}).decode(new Uint8Array(b.slice(1).map(x=>{p=(p*73+41)&255;return x^p}))));return Array.isArray(o)&&o[1]?o:null}catch{return null}};

const tel=t=>{t=String(t||'').trim();let d=t.replace(/\D/g,'');if(t.startsWith('+'));else if(d.startsWith('00'))d=d.slice(2);else if(d.length===9&&/^[67]/.test(d))d='34'+d;else if(!(d.length===11&&/^34[67]/.test(d)))return'';return d.length>=8&&d.length<=15?d:''};
const show=d=>d.startsWith('34')&&d.length===11?'+34 '+d.slice(2).replace(/(...)(...)(...)/,'$1 $2 $3'):'+'+d;
const reyes=()=>{const d=new Date,y=d.getFullYear();return(d>new Date(y,0,6,23,59)?y+1:y)+'-01-06'};
const blank=()=>({t:0,name:'',theme:'',date:reyes(),time:'',place:'',max:'20',notes:'',people:[],ex:[],norec:false,pairs:null,sent:[],demo:false});
const KEY='secretgift360';let S=blank(),saver=null,timer,tt;try{const l=JSON.parse(localStorage[KEY]||'null');if(l?.people)S={...blank(),...l}}catch{}const t0=S.t;
const save=()=>{S.t=Date.now();try{localStorage[KEY]=JSON.stringify(S)}catch{}clearTimeout(timer);timer=setTimeout(()=>saver?.(),600)};
const P=i=>S.people.find(p=>p.id===i),N=i=>esc(P(i)?.n),dstr=d=>{const[y,m,x]=d.split('-').map(Number);return new Date(y,m-1,x).toLocaleDateString('es-ES',{weekday:'long',day:'numeric',month:'long'})};
const toast=(m,undo)=>{const e=$('#toast');e.textContent=m;if(undo){const b=document.createElement('button');b.textContent='Deshacer';b.onclick=()=>{S=undo;save();render();e.hidden=true};e.append(b)}e.hidden=false;clearTimeout(tt);tt=setTimeout(()=>e.hidden=true,6000)};
const clone=()=>JSON.parse(JSON.stringify(S));
const info=()=>[['Temática',S.theme],['Fecha',S.date&&dstr(S.date)+(S.time?', a las '+S.time:'')],['Lugar',S.place],['Presupuesto',S.max!==''&&'hasta '+S.max+' €'],['Normas',S.notes]].filter(x=>x[1]);
const title=()=>S.name.trim()||'Amigo invisible';
const text=(n,l)=>`¡Hola, ${n}! 🎁 Participas en «${title()}».\n\n${info().map(([a,b])=>`*${a}:* ${b}`).join('\n')}\n\nToca aquí para descubrir a quién regalas. Es solo para ti, ¡no lo enseñes!\n${l}`;
const link=i=>base()+'#r-'+pack([P(i).n,P(S.pairs[i]).n,title().slice(0,40)]);
/* enlace único para todo el grupo: cada uno elige su nombre y confirma su móvil */
const chk=(d,k)=>{let h=2166136261^k;for(const c of d+'|'+k)h=Math.imul(h^c.charCodeAt(0),16777619);return(h>>>0)%1e6};
const glink=()=>{const ids=S.people.map(p=>p.id),k=ids.reduce((a,i,n)=>(a*31+ids.indexOf(S.pairs[i])+n+7)%99991,1);return base()+'#g-'+pack([title().slice(0,40),k,S.people.map(p=>[p.n,ids.indexOf(S.pairs[p.id]),p.me?0:chk(p.tel.slice(-4),k)])])};
const gtext=()=>`¡Hola a todos! 🎁 Ya está hecho el sorteo de «${title()}».\n\n${info().map(([a,b])=>`*${a}:* ${b}`).join('\n')}\n\nEntrad aquí, elegid vuestro nombre y descubrid a quién regaláis. ¡No se lo digáis a nadie!\n${glink()}`;
const wa=i=>S.demo?link(i):`https://wa.me/${P(i).tel}?text=${encodeURIComponent(text(P(i).n,link(i)))}`;

const addAll=l=>{let ok=0,no=[];for(const[n0,t]of l){let n=String(n0||'').trim().slice(0,30),d=tel(t);if(!n||!d){no.push((n||t)+' (móvil no válido)');continue}if(S.people.some(p=>p.tel===d)){no.push(n+' (ya estaba)');continue}if(S.people.some(p=>p.n.toLowerCase()===n.toLowerCase())){no.push(n+' (nombre repetido)');continue}S.people.push({id:uid(),n,tel:d});ok++}if(ok)save();render();if(no.length)toast(`${ok?ok+' añadidos. ':''}Sin añadir: ${no.join(', ')}`);else if(l.length>1)toast(ok+' añadidos')};
const best=a=>(a||[]).find(t=>/^34[67]/.test(tel(t)))||(a||[]).find(t=>tel(t))||(a||[])[0];
const vcf=s=>s.replace(/=\r?\n/g,'').replace(/\r?\n[ \t]/g,'').split(/BEGIN:VCARD/i).slice(1).map(c=>{let n='',t=[];for(const l of c.split(/\r?\n/)){const i=l.indexOf(':');if(i<0)continue;const k=l.slice(0,i).toUpperCase().replace(/^ITEM\d+\./,'');let v=l.slice(i+1);if(k.includes('QUOTED-PRINTABLE'))try{v=decodeURIComponent(v.replace(/%/g,'%25').replace(/=([0-9A-F]{2})/gi,'%$1'))}catch{}if(k.split(';')[0]==='FN')n=v.replace(/\\,/g,',');if(k.split(';')[0]==='TEL')t.push(v.replace(/^tel:/i,''))}return[n,best(t)]});
const lines=s=>s.split(/\n|;/).map(l=>l.trim()).filter(Boolean).map(l=>{const m=l.match(/^(.*?)[\s,:-]+((?:\+|\d)[\d\s().-]{7,})$/);return m?[m[1],m[2]]:[l,'']});
const picker=NAT||HOSTED&&'contacts'in navigator&&'ContactsManager'in window;

window.onContacts=l=>{if(!l)return toast('Sin permiso para ver la agenda. Puedes dárselo en los ajustes del móvil o escribir los números.');
 const c=l.map(([n,t])=>[n,best(t)]).filter(x=>tel(x[1])&&!S.people.some(p=>p.tel===tel(x[1]))).sort((a,b)=>a[0].localeCompare(b[0],'es')),sel=new Set;
 if(!c.length)return toast('No hay más móviles en la agenda');
 ask('<h2>Elige de tu agenda</h2><input id="cq" type="search" placeholder="Buscar" aria-label="Buscar"><div id="cl"></div><button class="go big" id="cok" style="width:100%">Añadir</button><p></p><button data-a="shut" style="width:100%">Cancelar</button>');
 const norm=x=>x.normalize('NFD').replace(/[\u0300-\u036f]/g,'').toLowerCase(),draw=()=>{const q=norm($('#cq').value);$('#cl').innerHTML=c.map((x,i)=>[x,i]).filter(([x])=>norm(x[0]).includes(q)).slice(0,300).map(([x,i])=>`<label class="chk"><input type="checkbox" value="${i}" ${sel.has(i)?'checked':''}><span>${esc(x[0])}<br><small class="mut">${show(tel(x[1]))}</small></span></label>`).join('')||'<p class="mut">Nadie con ese nombre</p>'};
 $('#cq').oninput=draw;$('#cl').onchange=e=>{const i=+e.target.value;e.target.checked?sel.add(i):sel.delete(i);$('#cok').textContent=sel.size?`Añadir ${sel.size}`:'Añadir'};
 $('#cok').onclick=()=>{const a=[...sel].map(i=>c[i]);A.shut();if(a.length)addAll(a)};draw()};
const demoS=()=>({...blank(),demo:true,name:'Reyes con los primos',theme:'Algo rojo',time:'18:00',place:'Casa de la abuela',people:['Ana','Luis','Lucía','Dani','Nuria'].map((n,i)=>({id:uid(),n,tel:'3460000010'+(i+1)}))});
const bar=()=>S.demo?'<div class="note demo"><b>Estás en el ejemplo.</b> Toca lo que quieras: nadie recibe nada.<button class="go" data-a="real">Empezar el mío</button></div>':'';
/* recorrido */
const SV=x=>`<svg viewBox="0 0 320 190" aria-hidden="true">${x}</svg>`,T='font-family="Figtree,sans-serif" font-weight="600" font-size="15" fill="#2b0c17"';
const TOUR=[
['Tu amigo invisible, resuelto','Tú lo organizas en un minuto. Los demás solo reciben un WhatsApp.',['Nadie más instala nada ni crea cuenta','Ni tú sabrás quién regala a quién','Es gratis'],'<image href="icon.svg" x="95" y="30" width="130" height="130"/>'],
['Apunta a la gente','En Gente, pon el nombre y el móvil de cada uno.',['En Android con Chrome, elígelos de tu agenda','En iPhone, pega la lista de golpe','Puedes prohibir parejas para que no se toquen'],[0,1,2].map(i=>`<rect x="60" y="${22+i*52}" width="200" height="42" rx="12" fill="#fff"/><circle cx="84" cy="${43+i*52}" r="12" fill="${['#ffcc00','#002b66','#cf2338'][i]}"/><text x="106" y="${48+i*52}" ${T}>${['Ana','Luis','Lucía'][i]}</text><path d="M228 ${43+i*52}l6 6 11-12" fill="none" stroke="#0a7d4b" stroke-width="4" stroke-linecap="round" stroke-linejoin="round"/>`).join('')],
['Pon las condiciones','En Detalles eliges temática, fecha, lugar, presupuesto y normas.',['Todo eso irá escrito en el mensaje','Lo que dejes vacío no aparece'],'<rect x="75" y="18" width="170" height="154" rx="14" fill="#fff"/><path d="M75 32a14 14 0 0 1 14-14h142a14 14 0 0 1 14 14v22H75Z" fill="#002b66"/><text x="160" y="42" text-anchor="middle" font-family="Gabarito,sans-serif" font-weight="700" font-size="17" fill="#fff">6 de enero</text>'+['Algo rojo','Hasta 20 €','A las 18:00'].map((t,i)=>`<circle cx="100" cy="${80+i*32}" r="6" fill="#ffcc00"/><text x="118" y="${85+i*32}" ${T}>${t}</text>`).join('')],
['Sortea y envía','Das al OK y la app escribe el WhatsApp por ti.',['Un mensaje al grupo, o uno a uno si queréis más secreto','El último toque, enviar, lo das tú en WhatsApp'],'<path d="M62 28h196a14 14 0 0 1 14 14v84a14 14 0 0 1-14 14H96l-28 26v-26h-6a14 14 0 0 1-14-14V42a14 14 0 0 1 14-14Z" fill="#dff7e3"/><text x="68" y="60" '+T+'>¡Hola a todos!</text><text x="68" y="84" '+T+'>Ya está hecho el sorteo.</text><text x="68" y="112" font-family="Figtree,sans-serif" font-weight="600" font-size="13.5" fill="#002b66" text-decoration="underline">secretgift360.appsis360.com</text>'],
['Cada uno descubre el suyo','Abren el enlace, ponen su nombre y las 4 últimas cifras de su móvil, y listo.',['Si tú también juegas, verás el tuyo en la app','¿Dudas? El manual está siempre abajo del todo'],'<rect x="50" y="42" width="220" height="112" rx="5" fill="#cf2338"/><rect x="50" y="34" width="220" height="112" rx="5" fill="#fff"/><text x="160" y="72" text-anchor="middle" '+T+'>Regalas a</text><text x="160" y="118" text-anchor="middle" font-family="Kalam,cursive" font-weight="700" font-size="42" fill="#002b66">Lucía</text>']];
const seen=()=>{try{localStorage['secretgift360-recorrido']='1'}catch{}};
const tour=i=>{const[t,p,l,a]=TOUR[i],z=i===TOUR.length-1,d=$('#tour');d.innerHTML=`<div class="tin"><div class="ttop"><span>${i+1} de ${TOUR.length}</span><button data-a="tend">${z?'Cerrar':'Saltar'}</button></div><div class="art">${SV(a)}</div><h2 id="tt">${t}</h2><p>${p}</p><ul>${l.map(x=>`<li>${x}</li>`).join('')}</ul><div class="tnav">${z?'<button data-a="demo">Probar con un ejemplo</button><button class="go" data-a="tend">Empezar</button>':`${i?`<button data-a="tgo" data-i="${i-1}">Anterior</button>`:''}<button class="go" data-a="tgo" data-i="${i+1}">Siguiente</button>`}</div></div>`;if(!d.open)d.showModal();d.scrollTop=0};
const V={
gente:()=>S.pairs?`<h2>Participantes</h2><p class="note">El sorteo ya está hecho. Para cambiar la lista, anúlalo en <a href="#enviar">Enviar</a>.</p><ul class="list">${S.people.map(p=>`<li><span>${esc(p.n)}<small>${p.me?'Tú':show(p.tel)}</small></span></li>`).join('')}</ul>`:`<h2>¿Quién participa?</h2>
${picker?'<button class="go big" data-a="pick">Elegir de mi agenda</button><p></p>':''}
<form id="addf" class="grid end"><label class="f">Nombre<input id="pn" maxlength="30" autocomplete="off"></label><label class="f">Móvil<input id="pt" type="tel" inputmode="tel" autocomplete="off" placeholder="612 345 678"></label><button class="${picker?'':'go'}">Añadir</button></form>
<ul class="list">${S.people.map(p=>`<li><span>${esc(p.n)}<small>${p.me?'Tú, sin WhatsApp: lo verás aquí':show(p.tel)}</small></span><button class="x" data-a="del" data-i="${p.id}" aria-label="Quitar a ${esc(p.n)}">×</button></li>`).join('')||'<li><span class="mut">Todavía no hay nadie. Hacen falta al menos 3 personas.</span></li>'}</ul>
${S.people.length?'':'<div class="row"><button data-a="tour">Cómo funciona</button><button data-a="demo">Probar con un ejemplo</button></div><p></p>'}
${S.people.some(p=>p.me)?'':'<details><summary>Yo también participo</summary><form id="mef" class="row"><input id="men" maxlength="30" placeholder="Tu nombre" aria-label="Tu nombre" style="flex:1 1 180px;width:auto"><button>Apuntarme</button></form><p></p></details>'}
<details><summary>Añadir varios de golpe</summary><form id="manyf"><label class="f">Una persona por línea, con su móvil<textarea id="many" rows="4" placeholder="Ana 612 345 678&#10;Luis +34 698 765 432"></textarea></label><button>Añadir lista</button></form><p></p><label class="f" ${NAT?'hidden':''}>O un archivo de contactos (.vcf) exportado de tu agenda<input type="file" id="vcf" accept=".vcf,text/vcard,text/x-vcard"></label></details>
<details><summary>Quién no puede tocarle a quién</summary><form id="exf" class="row">${['a','b'].map(k=>`<select id="ex${k}" aria-label="Persona" style="flex:1 1 130px;width:auto"><option value="">Persona</option>${S.people.map(p=>`<option value="${p.id}">${esc(p.n)}</option>`).join('')}</select>`).join('')}<button>Prohibir</button></form><ul class="list">${S.ex.map(([a,b],i)=>`<li><span>${N(a)} y ${N(b)}</span><button class="x" data-a="unex" data-i="${i}" aria-label="Quitar">×</button></li>`).join('')}</ul></details>
<p></p><a class="btn go big" href="#detalles">Siguiente</a>`,
detalles:()=>`<h2>¿Cómo va a ser?</h2><p class="mut">Todo esto irá en el mensaje. Lo que dejes vacío no aparece.</p><div class="grid"><label class="f">Nombre<input id="name" data-k="name" maxlength="40" placeholder="Reyes con los primos" value="${esc(S.name)}"></label><label class="f">Temática<input id="theme" data-k="theme" maxlength="80" placeholder="Algo rojo, hecho a mano, de segunda mano…" value="${esc(S.theme)}"></label><label class="f">Fecha<input id="date" type="date" data-k="date" value="${esc(S.date)}"></label><label class="f">Hora<input id="time" type="time" data-k="time" value="${esc(S.time)}"></label><label class="f">Lugar<input id="place" data-k="place" maxlength="80" value="${esc(S.place)}"></label><label class="f">Presupuesto máximo (€)<input id="max" type="number" min="0" inputmode="numeric" data-k="max" value="${esc(S.max)}"></label></div><label class="f">Otras normas<textarea id="notes" rows="3" data-k="notes" maxlength="400">${esc(S.notes)}</textarea></label><a class="btn go big" href="#enviar">Siguiente</a>`,
enviar:()=>{if(!S.pairs)return`<h2>Revisa y dale al OK</h2><p>${S.people.length} participantes${S.people.length?': '+S.people.map(p=>esc(p.n)).join(', '):''}.</p><h3>Esto recibirá cada uno</h3><div class="msg">${esc(text('Ana','(su enlace personal)')).replace(/\*(.+?:)\*/g,'<b>$1</b>')}</div><p></p><button class="go big" data-a="draw">OK, sortear y enviar</button><div id="derr" role="alert"></div>`;
const list=S.people.filter(p=>!p.me),left=list.filter(p=>!S.sent.includes(p.id)),nx=left[0],me=S.people.find(p=>p.me);
return`<h2>Sorteo hecho, a enviar</h2><div class="send">Envío de una vez<b>Un mensaje para todos</b><p>Elige en WhatsApp el grupo o una lista de difusión. Cada uno entra, pone su nombre y las 4 últimas cifras de su móvil, y ve solo su papelito.</p><a class="btn big" id="mass" target="_blank" rel="noopener" href="${S.demo?esc(glink()):'https://wa.me/?text='+encodeURIComponent(gtext())}">${S.demo?'Ver lo que recibirían':S.mass?'Enviar otra vez':'Enviar a todos'}</a>${S.demo?'<p style="margin:14px 0 0">Prueba con Ana y las cifras 0101.</p>':''}<p></p><button data-a="cp">Copiar mensaje</button></div>
<details ${S.sent.length?'open':''}><summary>Mejor uno a uno, más secreto</summary>${nx?`<p>Se abrirá WhatsApp con el mensaje escrito: pulsa enviar allí y vuelve aquí para el siguiente. No verás a quién le ha tocado.</p><div class="send">Mensaje ${list.length-left.length+1} de ${list.length}<b>${esc(nx.n)}</b><a class="btn big" data-s="${nx.id}" target="_blank" rel="noopener" href="${esc(wa(nx.id))}">${S.demo?'Ver su mensaje':'Enviar por WhatsApp'}</a></div>`:`<h2>¡Repartido!</h2><p>Has abierto los ${list.length} mensajes. Si alguno no se llegó a enviar, repítelo aquí debajo.</p>`}<ul class="list">${list.map(p=>`<li><span>${esc(p.n)}<small>${S.sent.includes(p.id)?'Mensaje abierto ✓':'Pendiente'}</small></span>${S.sent.includes(p.id)?`<a class="btn" target="_blank" rel="noopener" href="${esc(wa(p.id))}">Repetir</a>`:''}</li>`).join('')}</ul></details>
${me?'<div class="note"><b>Tu papelito</b><p>Tú también juegas. Ábrelo cuando nadie mire.</p><button data-a="mine">Ver a quién regalo</button></div>':''}

<div class="row"><button data-a="undo">Anular el sorteo</button><button data-a="reset">Empezar otro</button></div>`}};
const D=$('#dlg'),ask=h=>{D.innerHTML=h;D.showModal()};
const slip=o=>`<div class="slip">Regalas a<b>${esc(o[1])}</b></div>`;
$('#ver').textContent=VERSION+' · '+FECHA;
$('#rib').innerHTML=Array.from({length:15},(_,i)=>`<path d="M${112+i*18} 180v32"/>`).join('');
const slips=l=>{const n=Math.min(l.length||5,9);$('#slips').innerHTML=Array.from({length:n},(_,i)=>{const a=n<2?0:-46+92*i/(n-1),h=i%2?168:148,t=l[i]||'';return`<g transform="rotate(${a} 240 230)"><rect x="220" y="${190-h}" width="40" height="${h+20}" rx="2" fill="${i%2?'#fff':'#ffe1e8'}"/><path d="M252 ${190-h}h8v${h+20}h-8z" fill="#e9a9ba" opacity=".5"/><text transform="translate(245 ${246-h}) rotate(-90)" text-anchor="middle" font-family="Kalam,cursive" font-weight="700" font-size="20" fill="#002b66">${esc(t.length>9?t.slice(0,8)+'…':t)}</text></g>`}).join('')};
const head=()=>{$('#h').textContent=title();$('#meta').textContent=[S.theme,S.date&&dstr(S.date)].filter(Boolean).join(' · ').replace(/^./,c=>c.toUpperCase());slips(S.people.map(p=>p.n))};
const HELP='<details class="help"><summary>¿Qué es esto?</summary><p>Alguien de tu grupo te ha apuntado a un amigo invisible y la app ya ha hecho el sorteo. Aquí ves a quién tienes que hacerle un regalo. No hay que instalar nada ni registrarse, y no guardamos tus datos.</p><p><b>¿No sale tu nombre o no coinciden tus cifras?</b> Díselo a quien te mandó el mensaje: puede corregirlo y volver a enviarlo.</p><p><a href="./">Organiza tu propio amigo invisible</a></p></details>';
let evt=null;const app=()=>matchMedia('(display-mode: standalone)').matches||navigator.standalone===true;
const inst=inv=>$('#inst').hidden=inv||app()||!!NAT;
addEventListener('beforeinstallprompt',e=>{e.preventDefault();evt=e});addEventListener('appinstalled',()=>{$('#inst').hidden=true});
const render=()=>{const h=location.hash.slice(1),r=h.startsWith('r-'),g=h.startsWith('g-');$('#nav').hidden=r||g;inst(r||g);
 if(g){const o=unpack(h.slice(2)),ok=o&&Array.isArray(o[2]);$('#h').textContent=ok?o[0]:'Vaya…';$('#meta').textContent=ok?'Ya está hecho el sorteo':'';slips(ok?o[2].map(x=>x[0]):[]);$('#main').innerHTML=ok?`<h2>¿Quién eres?</h2><div id="mio"><form id="gf"><label class="f">Tu nombre<select id="gn"><option value="">Elige tu nombre</option>${o[2].map((x,i)=>`<option value="${i}">${esc(x[0])}</option>`).join('')}</select></label><label class="f">4 últimas cifras de tu móvil<input id="gc" inputmode="numeric" maxlength="4" autocomplete="off"></label><button class="go big">Abrir mi papelito</button><div id="gerr" role="alert"></div></form></div>`:'<p class="note err">Este enlace está incompleto. Vuelve a tocarlo desde el mensaje de WhatsApp.</p>';$('#main').innerHTML+=HELP;return}
 if(r){const o=unpack(h.slice(2));$('#h').textContent=o?`¡Hola, ${o[0]}!`:'Vaya…';$('#meta').textContent=o?o[2]:'';slips([]);$('#main').innerHTML=o?'<h2>Tu papelito está dentro</h2><p>Que no mire nadie. Cuando lo abras, sabrás a quién le haces el regalo.</p><div id="mio"><button class="go big" data-a="open">Abrir mi papelito</button></div>':'<p class="note err">Este enlace está incompleto. Vuelve a tocarlo desde el mensaje de WhatsApp.</p>';$('#main').innerHTML+=HELP;return}
 const t=V[h]?h:'gente';head();$('#main').innerHTML=bar()+V[t]();document.querySelectorAll('nav a').forEach(a=>a.hash==='#'+t?a.setAttribute('aria-current','page'):a.removeAttribute('aria-current'))};
const openG=()=>{const o=unpack(location.hash.slice(3)),i=$('#gn').value,x=o[2][i],er=m=>$('#gerr').innerHTML=`<p class="note err">${esc(m)}</p>`;if(!x)return er('Elige tu nombre.');
 if(!x[2])return er(x[0]+' organiza y ve su papelito en su propia app.');if(chk($('#gc').value.trim(),o[1])!==x[2])return er('Esas cifras no coinciden con el móvil de '+x[0]+'.');
 const key='secretgift360-visto-'+o[1]+o[0];let v=null;try{v=localStorage[key]}catch{}if(v!=null&&v!==i)return er('En este móvil ya se ha abierto el papelito de '+(o[2][v]?.[0]||'otra persona')+'.');try{localStorage[key]=i}catch{}
 $('#mio').innerHTML=slip([0,o[2][x[1]][0]])+'<p class="mut">Guarda el mensaje de WhatsApp para volver a mirarlo.</p>'};
const A={
tour(){tour(0)},tgo(i){tour(+i)},tend(){$('#tour').close()},
demo(){if(S.people.length&&!S.demo){toast('Ya tienes un grupo empezado. Termínalo o pulsa «Empezar otro» antes de ver el ejemplo.');$('#tour').close();return}S=demoS();save();$('#tour').close();location.hash='#gente';render();scrollTo(0,0)},
real(){S=blank();save();location.hash='#gente';render();scrollTo(0,0)},
async inst(){if(evt){evt.prompt();await evt.userChoice;evt=null;return}ask('<h2>Instala SecretGift360</h2><p><b>Android:</b> en Chrome, menú ⋮ y «Añadir a pantalla de inicio».</p><p><b>iPhone:</b> en Safari, Compartir y «Añadir a pantalla de inicio».</p><p>Solo la necesita quien organiza. Los demás abren su enlace de WhatsApp y ya está.</p><button data-a="shut">Entendido</button>')},
async cp(){if(NAT){NAT.copy(gtext());return toast('Mensaje copiado')}try{await navigator.clipboard.writeText(gtext());toast('Mensaje copiado')}catch{ask('<p>Selecciona el texto y cópialo:</p><textarea id="ct" rows="9" readonly></textarea><p></p><button data-a="shut">Cerrar</button>');$('#ct').value=gtext();$('#ct').select()}},
open(){$('#mio').innerHTML=slip(unpack(location.hash.slice(3)))+'<p class="mut">Guarda el mensaje de WhatsApp para volver a mirarlo.</p>'},
async pick(){if(NAT)return NAT.contacts();try{const c=await navigator.contacts.select(['name','tel'],{multiple:true});addAll(c.map(x=>[x.name?.[0],best(x.tel)]))}catch{toast('No se ha podido abrir la agenda')}},
del(i){const u=clone(),n=P(i).n;S.people=S.people.filter(p=>p.id!==i);S.ex=S.ex.filter(e=>!e.includes(i));save();render();toast(n+' ya no participa',u)},
unex(i){S.ex.splice(+i,1);save();render()},
draw(){const r=draw(S);if(r.err){$('#derr').innerHTML=`<p class="note err">${esc(r.err)}</p>`;return}S.pairs=r.m;S.sent=[];S.mass=false;save();render();scrollTo(0,0)},
mine(){const m=S.people.find(p=>p.me);ask(slip([0,P(S.pairs[m.id]).n])+'<button data-a="shut">Esconder</button>')},
undo(){ask('<h2>¿Anular el sorteo?</h2><p>Los enlaces que ya hayas enviado seguirán mostrando el resultado antiguo. Avisa a todos y vuelve a enviarlos.</p><div class="row"><button class="go" data-a="undo2">Sí, anular</button><button data-a="shut">No</button></div>')},
undo2(){S.pairs=null;S.sent=[];save();A.shut();render()},
reset(){ask('<h2>¿Empezar otro?</h2><p>Se borran los participantes, los detalles y el sorteo de este.</p><div class="row"><button class="go" data-a="reset2">Sí, empezar</button><button data-a="shut">No</button></div>')},
reset2(){const u=clone();S=blank();save();A.shut();location.hash='#gente';render();toast('Borrado',u)},
shut(){D.close();D.innerHTML=''}};
document.addEventListener('click',e=>{if(e.target.closest('#mass')){S.mass=true;save();setTimeout(render,400);return}const s=e.target.closest('[data-s]');if(s){const i=s.dataset.s;if(!S.sent.includes(i))S.sent.push(i);save();setTimeout(render,400);return}const b=e.target.closest('[data-a]');if(b)A[b.dataset.a](b.dataset.i)});
document.addEventListener('submit',e=>{e.preventDefault();const f=e.target.id;if(f==='gf')return openG();
 if(f==='addf'){const n=$('#pn').value.trim(),t=$('#pt').value;if(!n)return toast('Falta el nombre');if(!tel(t))return toast('Revisa el móvil. Si no es español, ponlo con prefijo: +33…');const c=S.people.length;addAll([[n,t]]);if(S.people.length>c)$('#pn').focus();else{$('#pn').value=n;$('#pt').value=t}}
 if(f==='mef'){const n=$('#men').value.trim();if(!n)return;if(S.people.some(p=>p.n.toLowerCase()===n.toLowerCase()))return toast('Ese nombre ya está');S.people.unshift({id:uid(),n,tel:'',me:true});save();render()}
 if(f==='manyf')addAll(lines($('#many').value));
 if(f==='exf'){const a=$('#exa').value,b=$('#exb').value;if(!a||!b||a===b)return toast('Elige dos personas distintas');if(!S.ex.some(x=>x.includes(a)&&x.includes(b)))S.ex.push([a,b]);save();render();$('#exf').closest('details').open=true}});
document.addEventListener('input',e=>{const k=e.target.dataset.k;if(k){S[k]=e.target.value;save();head()}});
document.addEventListener('change',async e=>{if(e.target.id==='vcf'&&e.target.files[0]){const l=vcf(await e.target.files[0].text());l.length?addAll(l):toast('Ese archivo no tiene contactos')}});
addEventListener('hashchange',()=>{$('#toast').hidden=true;render();scrollTo(0,0)});render();
if('serviceWorker'in navigator&&HOSTED){const had=!!navigator.serviceWorker.controller;navigator.serviceWorker.register('sw.js').then(g=>document.addEventListener('visibilitychange',()=>{if(!document.hidden)g.update().catch(()=>{})})).catch(()=>{});
 // versión nueva publicada: se avisa y se carga al tocar, sin perder nada
 navigator.serviceWorker.addEventListener('controllerchange',()=>{if(!had)return;const e=$('#toast');clearTimeout(tt);e.textContent='Hay una versión nueva';const b=document.createElement('button');b.textContent='Actualizar';b.onclick=()=>location.reload();e.append(b);e.hidden=false})}
$('#tour').addEventListener('close',()=>{seen();$('#tour').innerHTML=''});
{let v=1;try{v=localStorage['secretgift360-recorrido']}catch{}if(!v&&!S.people.length&&!/^#[rg]-/.test(location.hash))tour(0)}
}
