self.addEventListener('install', event => {
  // Limit in-flight fetches so a large local asset set cannot starve
  // game input on low-memory tablets. No partial install can activate.
  event.waitUntil((async()=>{
    const cache=await caches.open(cacheName);
    try{
      for(let i=0;i<files.length;i+=48)await cache.addAll(files.slice(i,i+48));
    }catch(error){
      await caches.delete(cacheName);
      throw error;
    }
  })());
});
self.addEventListener('activate', event => {
  event.waitUntil(caches.keys().then(keys => Promise.all(keys
    .filter(k => k.startsWith('glimmie-real-') && k !== cacheName)
    .map(k => caches.delete(k)))));
});
self.addEventListener('fetch', event => {
  const url = new URL(event.request.url);
  if (url.origin !== location.origin || event.request.method !== 'GET') return;
  const file = url.pathname === '/' ? 'index.html' : url.pathname.slice(1);
  if (files.includes(file)) event.respondWith(caches.open(cacheName).then(async cache =>
    await cache.match(file) || fetch(event.request)));
});
