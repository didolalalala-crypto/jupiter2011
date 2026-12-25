// keeps every file of the game on the phone: fresh from the network when online, the saved copy when offline
const V = 'j2011-113d44242c', FILES = [
 "./",
 "play/",
 "fonts/barlow-condensed-OFL.txt",
 "fonts/barlow-condensed-latin-500-normal.woff2",
 "fonts/barlow-condensed-latin-600-normal.woff2",
 "fonts/barlow-condensed-latin-ext-500-normal.woff2",
 "fonts/barlow-condensed-latin-ext-600-normal.woff2",
 "fonts/fonts.css",
 "fonts/pixelify-sans-latin-400-normal.woff2",
 "fonts/pixelify-sans-latin-500-normal.woff2",
 "fonts/pixelify-sans-latin-ext-400-normal.woff2",
 "fonts/pixelify-sans-latin-ext-500-normal.woff2",
 "fonts/tektur-OFL.txt",
 "fonts/tektur-latin-600-normal.woff2",
 "fonts/tektur-latin-ext-600-normal.woff2",
 "fonts/vt323-latin-400-normal.woff2",
 "fonts/vt323-latin-ext-400-normal.woff2",
 "icons/icon-192.png",
 "icons/icon-512.png",
 "index.html",
 "js/three.min.js",
 "manifest.webmanifest",
 "play/audio/kies_audio.js",
 "play/audio/sfx/list.js",
 "play/index.html",
 "play/js/engine.js",
 "play/js/ext.js",
 "play/js/ext2.js",
 "play/js/ext3.js",
 "play/js/ext4.js",
 "play/js/game.js",
 "play/js/i18n.js",
 "play/js/i18n_en.js",
 "play/js/legacy/levels1.js",
 "play/js/legacy/levels2.js",
 "play/js/main.js",
 "play/js/models.js",
 "play/js/pad.js",
 "play/js/rt_bridge.js",
 "play/js/rt_flash.js",
 "play/js/rt_jupiter.js",
 "play/js/rt_models.js",
 "play/js/rt_scenes1.js",
 "play/js/rt_scenes2.js",
 "play/js/rt_world.js",
 "play/js/sfx.js",
 "play/js/tcpx.js",
 "play/js/touch.js",
 "play/js/vr.js"
];
self.addEventListener('install', e => e.waitUntil(caches.open(V).then(c => c.addAll(FILES.map(f => new Request(f, { cache: 'reload' })))).then(() => self.skipWaiting())));
self.addEventListener('activate', e => e.waitUntil(caches.keys().then(ks => Promise.all(ks.filter(k => k !== V).map(k => caches.delete(k)))).then(() => self.clients.claim())));
self.addEventListener('fetch', e => {
  if (e.request.method !== 'GET') return;
  e.respondWith(fetch(e.request, { cache: 'no-cache' }).then(r => {
    if (r.ok && new URL(e.request.url).origin === location.origin) { const c = r.clone(); caches.open(V).then(k => k.put(e.request, c)); }
    return r;
  }).catch(() => caches.match(e.request, { ignoreSearch: true })));
});
