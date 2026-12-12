// keeps every game file on the phone so the app opens without internet
const V = 'j2011-v3', FILES = [
  "./",
  "fonts/fonts.css",
  "fonts/pixelify-sans-latin-400-normal.woff2",
  "fonts/pixelify-sans-latin-500-normal.woff2",
  "fonts/pixelify-sans-latin-ext-400-normal.woff2",
  "fonts/pixelify-sans-latin-ext-500-normal.woff2",
  "fonts/vt323-latin-400-normal.woff2",
  "fonts/vt323-latin-ext-400-normal.woff2",
  "icons/icon-192.png",
  "icons/icon-512.png",
  "index.html",
  "js/engine.js",
  "js/ext.js",
  "js/ext2.js",
  "js/ext3.js",
  "js/ext4.js",
  "js/game.js",
  "js/i18n.js",
  "js/i18n_en.js",
  "js/legacy/levels1.js",
  "js/legacy/levels2.js",
  "js/main.js",
  "js/models.js",
  "js/rt_bridge.js",
  "js/rt_flash.js",
  "js/rt_jupiter.js",
  "js/rt_models.js",
  "js/rt_scenes1.js",
  "js/rt_scenes2.js",
  "js/rt_world.js",
  "js/three.min.js",
  "js/touch.js",
  "manifest.webmanifest",
];
// install: fetch every file fresh from the server (never from the browser's HTTP cache)
self.addEventListener('install', e => e.waitUntil(caches.open(V).then(c => c.addAll(FILES.map(f => new Request(f, { cache: 'reload' })))).then(() => self.skipWaiting())));
self.addEventListener('activate', e => e.waitUntil(caches.keys().then(ks => Promise.all(ks.filter(k => k !== V).map(k => caches.delete(k)))).then(() => self.clients.claim())));
// network first, so an update shows at once; the saved copy only when offline
self.addEventListener('fetch', e => {
  if (e.request.method !== 'GET') return;
  e.respondWith(fetch(e.request, { cache: 'no-cache' }).then(r => {
    if (r.ok && new URL(e.request.url).origin === location.origin) { const c = r.clone(); caches.open(V).then(k => k.put(e.request, c)); }
    return r;
  }).catch(() => caches.match(e.request, { ignoreSearch: true })));
});
