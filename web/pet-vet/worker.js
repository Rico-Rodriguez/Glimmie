self.addEventListener('install', event => {
  event.waitUntil(caches.open(cacheName).then(c => c.addAll(files)));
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
