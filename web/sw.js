// Permite abrir Slay Finanzas sin conexión. Siempre se intenta la red primero
// para no servir versiones viejas; la copia guardada solo se usa si falla.
// Las peticiones a Supabase no pasan por aquí.
const CACHE = 'slay-finanzas-v1';

self.addEventListener('install', () => self.skipWaiting());
self.addEventListener('activate', (event) => event.waitUntil(self.clients.claim()));

self.addEventListener('fetch', (event) => {
  const { request } = event;
  if (request.method !== 'GET') return;
  const { origin } = new URL(request.url);
  if (origin !== self.location.origin && origin !== 'https://fonts.gstatic.com') return;

  event.respondWith((async () => {
    const cache = await caches.open(CACHE);
    try {
      const response = await fetch(request);
      if (response.ok) event.waitUntil(cache.put(request, response.clone()));
      return response;
    } catch (error) {
      const saved = await cache.match(request);
      if (saved) return saved;
      throw error;
    }
  })());
});
