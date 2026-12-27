// SecretGift360 service worker. Sube VERSION a la vez que en app.js y ?v= en index.html.
const VERSION='v29',CACHE='secretgift360-'+VERSION;
const CORE=['./','app.css?v='+VERSION.slice(1),'app.js?v='+VERSION.slice(1),'qr.js?v='+VERSION.slice(1),'aviso360.js?v='+VERSION.slice(1),'saludo360.js?v='+VERSION.slice(1),'saludo360.css?v='+VERSION.slice(1),'saludos.js?v='+VERSION.slice(1),'privacidad360.js?v='+VERSION.slice(1),'atras360.js?v='+VERSION.slice(1),'novedades.json','manifest.webmanifest','icon.svg','icon-192.png','fonts/gabarito-700.woff2','fonts/gabarito-800.woff2','fonts/figtree-400.woff2','fonts/figtree-600.woff2','fonts/kalam-700.woff2'];
self.addEventListener('install',e=>e.waitUntil(caches.open(CACHE).then(c=>Promise.all(CORE.map(u=>c.add(new Request(u,{cache:'reload'})).catch(()=>null)))).then(()=>self.skipWaiting())));
self.addEventListener('activate',e=>e.waitUntil(caches.keys().then(k=>Promise.all(k.filter(x=>x.startsWith('secretgift360-')&&x!==CACHE).map(x=>caches.delete(x)))).then(()=>self.clients.claim())));
// Primero la red, y la copia guardada si no hay cobertura
self.addEventListener('fetch',e=>{const r=e.request;if(r.method!=='GET'||new URL(r.url).origin!==location.origin)return;
  e.respondWith(fetch(r.mode==='navigate'?r.url:r,{cache:'no-cache'}).then(x=>{if(x.ok){const c=x.clone();caches.open(CACHE).then(k=>k.put(r.mode==='navigate'?'./':r,c))}return x}).catch(()=>caches.match(r.mode==='navigate'?'./':r)))});

// Recordatorios de temporada (v27): solo llegan a quien permite los avisos y no los ha quitado
self.addEventListener('push',e=>{let d={};try{d=e.data?e.data.json():{}}catch{d={}}
  const h=/^#[a-z0-9-]{1,40}$/.test(d.url||'')?d.url:'#inicio';
  e.waitUntil(self.registration.showNotification(String(d.title||'SecretGift360').slice(0,60),{body:String(d.body||'').slice(0,200),tag:d.tag||'sg360',icon:'icon-192.png',badge:'icon-192.png',data:{url:'./'+h}}))});
self.addEventListener('notificationclick',e=>{e.notification.close();const url=new URL((e.notification.data&&e.notification.data.url)||'./',self.registration.scope).href;
  e.waitUntil(self.clients.matchAll({type:'window',includeUncontrolled:true}).then(cs=>{for(const c of cs){if('focus'in c){c.navigate(url).catch(()=>{});return c.focus()}}return self.clients.openWindow(url)}))});
