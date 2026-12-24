// DidIt! offline: fresh from the network when online, the saved copy when offline. Only touches its own cache.
const V = 'tan-v12', CORE = ['./', 'index.html', 'css/app.css', 'manifest.webmanifest', 'icons/icon-192.png', 'voice/index.json', ...['gabarito', 'figtree'].flatMap(f => [`fonts/${f}-latin-wght-normal.woff2`, `fonts/${f}-latin-ext-wght-normal.woff2`]), ...['tr', 'i18n', 'data', 'phrases', 'core', 'native', 'backup', 'sky', 'horizon', 'sound', 'listen', 'live', 'coaches', 'streak', 'figure', 'body', 'moves', 'three', 'actor', 'face', 'brain', 'steps', 'player', 'train', 'onboard', 'screens', 'app'].map(f => `js/${f}.js`)];
self.addEventListener('install', e => e.waitUntil(caches.open(V).then(c => c.addAll(CORE.map(f => new Request(f, { cache: 'reload' })))).then(() => self.skipWaiting())));
self.addEventListener('activate', e => e.waitUntil(caches.keys().then(ks => Promise.all(ks.filter(k => k.startsWith('tan-') && k !== V).map(k => caches.delete(k)))).then(() => self.clients.claim())));
self.addEventListener('fetch', e => {
  if (e.request.method !== 'GET' || new URL(e.request.url).origin !== location.origin) return;
  const big = /\/mp\/|\/coach\/|\/voice\/.*mp3/.test(e.request.url);          // the face library and the recordings only change with V: saved copy first
  const net = () => fetch(e.request, big ? {} : { cache: 'no-cache' }).then(r => { if (r.ok) { const c = r.clone(); caches.open(V).then(k => k.put(e.request, c)); } return r; });
  e.respondWith(big ? caches.match(e.request).then(r => r || net()) : net().catch(() => caches.match(e.request, { ignoreSearch: true })));
});
self.addEventListener('notificationclick', e => { e.notification.close(); e.waitUntil(self.clients.matchAll({ type: 'window' }).then(w => w.length ? w[0].focus() : self.clients.openWindow('./'))); });
