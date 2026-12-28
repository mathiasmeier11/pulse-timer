const V='pulse-v11';
const FILES=['./','index.html','manifest.webmanifest','fonts/bc700.woff2','fonts/bc800.woff2','fonts/Figtree-Regular.ttf','fonts/Figtree-Medium.ttf','fonts/Figtree-SemiBold.ttf','fonts/Figtree-Bold.ttf','fonts/Figtree-ExtraBold.ttf','themes/sun.webp','themes/moon.webp','themes/mars.webp','themes/saturn.webp','themes/saturn-d.webp','themes/nebula.webp','themes/hole.webp','icons/apple-touch-icon.png','icons/icon-192.png','icons/icon-512.png','icons/maskable-512.png'];
self.addEventListener('install',e=>{e.waitUntil(caches.open(V).then(c=>c.addAll(FILES)).then(()=>self.skipWaiting()))});
self.addEventListener('activate',e=>{e.waitUntil(caches.keys().then(k=>Promise.all(k.filter(x=>x!==V).map(x=>caches.delete(x)))).then(()=>self.clients.claim()))});
// network first for the page (updates arrive), cache first for the rest; works fully offline
self.addEventListener('fetch',e=>{
  const r=e.request; if(r.method!=='GET')return;
  if(r.mode==='navigate'){e.respondWith(fetch(r).then(res=>{const c=res.clone();caches.open(V).then(x=>x.put('index.html',c));return res}).catch(()=>caches.match('index.html')));return}
  e.respondWith(caches.match(r).then(m=>m||fetch(r).then(res=>{if(res.ok&&new URL(r.url).origin===location.origin){const c=res.clone();caches.open(V).then(x=>x.put(r,c))}return res})));
});
