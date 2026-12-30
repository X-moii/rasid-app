const C='rasid-v5',FILES=['./','index.html','manifest.webmanifest','icon-180.png','icon-192.png','icon-512.png',
'fonts/tajawal-400-ar.woff2','fonts/tajawal-400-la.woff2','fonts/tajawal-500-ar.woff2','fonts/tajawal-500-la.woff2',
'fonts/tajawal-700-ar.woff2','fonts/tajawal-700-la.woff2','fonts/tajawal-800-ar.woff2','fonts/tajawal-800-la.woff2'];
self.addEventListener('install',e=>e.waitUntil(caches.open(C).then(c=>c.addAll(FILES)).then(()=>self.skipWaiting())));
// حذف الكاشات القديمة عند تغيير الاسم
self.addEventListener('activate',e=>e.waitUntil(caches.keys().then(k=>Promise.all(k.filter(n=>n.startsWith('rasid-')&&n!==C).map(n=>caches.delete(n)))).then(()=>clients.claim())));
const put=(req,res)=>{if(res&&res.ok){const x=res.clone();caches.open(C).then(c=>c.put(req,x))}return res};
self.addEventListener('fetch',e=>{const q=e.request;if(q.method!='GET'||!q.url.startsWith(self.location.origin))return;
 if(q.mode=='navigate'){
  const net=fetch(q).then(r=>put(q,r));
  e.respondWith(Promise.race([net,new Promise((_,j)=>setTimeout(j,3000))]).catch(()=>caches.match(q,{ignoreSearch:true}).then(r=>r||caches.match('index.html')).then(r=>r||net)));
  return}
 e.respondWith(caches.match(q,{ignoreSearch:true}).then(c=>{const net=fetch(q).then(r=>put(q,r)).catch(()=>c);return c||net}))});
