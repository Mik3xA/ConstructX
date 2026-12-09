// Service worker de ConstructX: permite abrir la app SIN INTERNET (p. ej. el residente en la obra).
//
// - La primera vez que se abre con internet, la página le pasa la lista de archivos que usó
//   (index.html, main.dart.js, canvaskit, fuentes, imágenes) y aquí se guardan en caché.
// - Archivos que cambian en cada versión (index.html, main.dart.js…): primero red, y si no hay
//   red, la copia guardada. Así siempre llega la versión nueva cuando hay internet.
// - El resto (canvaskit, imágenes, fuentes): primero la copia guardada y se actualiza en segundo plano.
// - Las llamadas al servidor (API en otro dominio) NO pasan por aquí: la app decide qué hacer
//   sin conexión (cola de sincronización).
const CACHE = 'constructx-app-v1';
const NUCLEO = ['./', 'index.html', 'flutter_bootstrap.js', 'main.dart.js', 'manifest.json', 'favicon.png', 'icons/apple-touch-icon.png', 'icons/Icon-192.png'];
const SIEMPRE_RED = /\/(index\.html|flutter_bootstrap\.js|main\.dart\.(js|mjs|wasm)|version\.json|manifest\.json)?$/;
const FUENTES = /^https:\/\/fonts\.(gstatic|googleapis)\.com\//;

self.addEventListener('install', (e) => {
  e.waitUntil(
    caches.open(CACHE).then((c) => Promise.allSettled(NUCLEO.map((u) => c.add(new Request(u, { cache: 'reload' }))))).then(() => self.skipWaiting()),
  );
});

self.addEventListener('activate', (e) => {
  e.waitUntil(
    caches.keys().then((ks) => Promise.all(ks.filter((k) => k.startsWith('constructx-app-') && k !== CACHE).map((k) => caches.delete(k)))).then(() => self.clients.claim()),
  );
});

// La página manda los archivos que cargó antes de que este service worker la controlara.
self.addEventListener('message', (e) => {
  if (!e.data || e.data.tipo !== 'guardar') return;
  const urls = (e.data.urls || []).filter((u) => u.startsWith(self.location.origin) || FUENTES.test(u));
  const responder = (ok) => e.ports && e.ports[0] && e.ports[0].postMessage({ ok });
  e.waitUntil(
    caches.open(CACHE).then((c) =>
      Promise.allSettled(
        urls.map(async (u) => {
          if (await c.match(u)) return;
          const r = await fetch(u, FUENTES.test(u) ? { mode: 'no-cors' } : {});
          if (r.ok || r.type === 'opaque') await c.put(u, r);
        }),
      ),
    ).then(() => responder(true), () => responder(false)),
  );
});

function conLimite(promesa, ms) {
  return new Promise((ok, mal) => {
    const t = setTimeout(() => mal(new Error('tiempo')), ms);
    promesa.then((r) => { clearTimeout(t); ok(r); }, (e) => { clearTimeout(t); mal(e); });
  });
}

async function primeroRed(req, clave) {
  const c = await caches.open(CACHE);
  try {
    const r = await conLimite(fetch(req), 6000);
    if (r.ok) c.put(clave || req, r.clone());
    return r;
  } catch (e) {
    return (await c.match(clave || req, { ignoreSearch: true })) || (await c.match('index.html')) || Response.error();
  }
}

async function primeroCache(req) {
  const c = await caches.open(CACHE);
  const guardada = await c.match(req, { ignoreSearch: false });
  const red = fetch(req, FUENTES.test(req.url) ? { mode: 'no-cors' } : undefined)
    .then((r) => { if (r.ok || r.type === 'opaque') c.put(req, r.clone()); return r; })
    .catch(() => null);
  return guardada || (await red) || Response.error();
}

self.addEventListener('fetch', (e) => {
  const req = e.request;
  if (req.method !== 'GET') return;
  const url = new URL(req.url);
  const mismo = url.origin === self.location.origin;
  if (!mismo && !FUENTES.test(req.url)) return; // API y otros dominios: directo a la red
  if (mismo && url.pathname.endsWith('/sw.js')) return;
  if (req.mode === 'navigate') return e.respondWith(primeroRed(req, 'index.html'));
  if (mismo && SIEMPRE_RED.test(url.pathname)) return e.respondWith(primeroRed(req));
  e.respondWith(primeroCache(req));
});
