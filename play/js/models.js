'use strict';
/* Jüpiter 2011, low-poly models: crew, costumes, Keis, weapons, props. */
(() => {
const C = J.col;

/* ---------- crew (names from the 2011 Jupiter Incident story) ---------- */
J.CREW = {
  mateo: { name: 'Mateo O. Algo', short: 'Mateo', role: 'Görev uzmanı', skin: 0xb8865e, hair: 0x18120e, hs: 'curly', b: 1, h: 1, cos: 'orange',
    bio: 'Görev uzmanı. Kaset çalarını yanından ayırmıyor; fırlatmadan önceki gece kendi sokağının sesini kaydetti. Kara kutudaki ilk ses onun: cephaneliğin yanından yardım istiyor.' },
  joe: { name: 'Joe Bartolozzi', short: 'Joe', role: 'Bilim sorumlusu', skin: 0xdcaa88, hair: 0x2a1d15, hs: 'side', b: 1, h: 1, beard: true, cos: 'blue',
    bio: 'Bilim sorumlusu. Fırlatma gecesi kargodaki B-7 kasasından eski bir anahtar aldı ve "uğur getirir" deyip yanından ayırmadı. Annesine her ay mesaj yolluyor.' },
  darren: { name: 'Darren Watkins Jr.', short: 'Darren', role: 'Uçuş mühendisi ve kameralar', skin: 0x5a3a26, hair: 0x0e0b09, hs: 'short', b: .93, h: 1.01, cos: 'night',
    bio: 'Uçuş mühendisi ve kamera sorumlusu. Gemide ne olursa kayda alan o. 29 Ağustos gecesi istasyonun kamera odasında nöbet tuttu.' },
  forrest: { name: 'Forrest Waldron', short: 'Forrest', role: 'Pilot', skin: 0xe2b894, hair: 0x6b4a2c, hs: 'side', b: .96, h: .99, cos: 'white',
    bio: 'Pilot. Odyssey 9 Jüpiter\'e 72 saatte vardığında dümendeydi. Kara kutuda havalandırmadan gelen bir şeyi soruyor: "O bir Gubby miydi?"' },
  case: { name: 'Case O.', short: 'Case', role: 'Komutan ve silah sorumlusu', skin: 0xe0b08e, hair: 0x5a3b22, hs: 'short', b: 1.38, h: 1.02, headset: true, cos: 'orange',
    bio: 'Komutan ve cephaneliğin anahtarını taşıyan kişi. Kara kutuda "Silah bende!" diye bağırıyor, sonra şarjör değiştiriyor. Çoğu anlatımda tek kurtulan o.' },
  parappa: { name: 'Pip Navarro', short: 'Pip', role: 'Makine mühendisi', skin: 0xc49870, hair: 0x18120e, hs: 'beanie', b: 1, h: .98, cos: 'blue',
    bio: 'Gelmeyen John B. Lang\'in yerine son dakikada alınan makine mühendisi. Kaçış kapsülleri ve marş motorları ondan sorumlu. "Kimse geride kalmaz" diyor.' }
};
J.CREW_ORDER = ['mateo', 'joe', 'darren', 'forrest', 'case', 'parappa'];

J.COS = [
  { id: 'white', name: 'NASA beyazı', suit: 0xdedcd2, trim: 0x2d4f9e, glove: 0xd4d0c6, boot: 0x5a5a5a, pack: true },
  { id: 'orange', name: 'Fırlatma turuncusu', suit: 0xd0602a, trim: 0x2a2a2a, glove: 0xe8e4da, boot: 0x2a2a2a, pack: false },
  { id: 'blue', name: 'Uçuş tulumu', suit: 0x2b4a78, trim: 0xc8b98a, glove: 0x3a3a3a, boot: 0x1e1e1e, pack: false },
  { id: 'night', name: 'Gece operasyonu', suit: 0x2b2d30, trim: 0x7a1c1c, glove: 0x1a1a1a, boot: 0x111111, pack: false },
  { id: 'red', name: 'Kızıl alarm', suit: 0x8e1d1d, trim: 0xd8c9a0, glove: 0x2a2a2a, boot: 0x2a2a2a, pack: true, unlock: 'end', note: 'Oyunu bitirince açılır' },
  { id: 'gold', name: 'Altın anahtar', suit: 0xc9a23a, trim: 0x4a2e0e, glove: 0x6a4a1a, boot: 0x3a2a10, pack: true, unlock: 'gold', note: 'Sekiz altın anahtarın hepsini bul' }
];
J.cosOf = (id) => J.COS.find(c => c.id === (J.save.cos[id] || J.CREW[id].cos)) || J.COS[0];
J.cosUnlocked = (c) => !c.unlock || (c.unlock === 'end' ? !!(J.save.finished || J.save.done[J.TAPES.length]) : Object.keys(J.save.gold).length >= (J.GOLD_TOTAL || 8));

/* ---------- faces ---------- */
// faces and kit: each crew member reads differently at 270p (brows, eyes, mouth, marks) and carries their own thing
const FACE = {
  mateo: { brow: 'worried', eye: 'tired', mouth: 'small', kit: 'tape' },
  joe: { brow: 'thick', eye: 'narrow', mouth: 'flat', kit: 'key' },
  darren: { brow: 'arched', eye: 'wide', mouth: 'smirk', kit: 'camera' },
  forrest: { brow: 'flat', eye: 'round', mouth: 'smile', x: ['freckles'], kit: 'pencil' },
  case: { brow: 'angled', eye: 'narrow', mouth: 'flat', nose: 'wide', x: ['stubble'] },
  parappa: { brow: 'raised', eye: 'round', mouth: 'smile', x: ['cheeks'], kit: 'wrench' },
  nick: { brow: 'flat', eye: 'round', mouth: 'flat', x: ['glasses'] },
  mum: { brow: 'worried', eye: 'round', mouth: 'small', x: ['lines'] }
};

// head profile (radius, height) from chin to crown, turned into 8 facets
const HEAD = [[.05, 0], [.1, .04], [.124, .11], [.13, .18], [.125, .25], [.09, .3], [.001, .318]];
/* the face is painted large (512x256 wrap, front at x = 256) with soft adult anatomy — sockets, brow ridge, nose shadow,
   folds by the mouth, a jaw — then shrunk to 128x64. Shrinking is what gives it the low-res, photo-like PS1 look.
   st = { mood: 'fear' | 'sad' | 'hurt' | 'sleep', open: talking, shut: blinking } */
function faceTex(cr, st = {}) {
  // seeded, so every expression of one person has the same stubble and grain (no flicker when they blink or talk)
  let sd = 0; for (const ch of cr.name) sd = (sd * 31 + ch.charCodeAt(0)) >>> 0; const rnd = () => (sd = (sd * 1664525 + 1013904223) >>> 0) / 4294967296;
  const W = 512, H = 256, c = document.createElement('canvas'); c.width = W; c.height = H; const x = c.getContext('2d');
  const sk = new THREE.Color(cr.skin), hc = new THREE.Color(cr.hair);
  const css = (col, a = 1) => `rgba(${Math.min(255, col.r * 255) | 0},${Math.min(255, col.g * 255) | 0},${Math.min(255, col.b * 255) | 0},${a})`;
  const k = (m, tint) => { const t = sk.clone().multiplyScalar(m); if (tint) t.lerp(new THREE.Color(tint), .25); return t; };
  const shadow = k(.68, 0x5a2a1a), hi = k(1.1), lipC = k(.78).lerp(new THREE.Color(0xa05048), .35), lidC = k(.38, 0x201008), hairC = hc, browC = hc.clone().lerp(sk, .15);
  const f = cr.face || {}, mood = st.mood || '', mir = (fn) => { fn(1); x.save(); x.translate(W, 0); x.scale(-1, 1); fn(-1); x.restore(); };
  const soft = (cx, cy, r, col, a) => { const g = x.createRadialGradient(cx, cy, 0, cx, cy, r); g.addColorStop(0, css(col, a)); g.addColorStop(1, css(col, 0)); x.fillStyle = g; x.fillRect(cx - r, cy - r, r * 2, r * 2); };
  const ell = (cx, cy, rx, ry, col, a = 1) => { x.fillStyle = css(col, a); x.beginPath(); x.ellipse(cx, cy, rx, ry, 0, 0, 7); x.fill(); };
  const line = (pts, col, w, a = 1) => { x.strokeStyle = css(col, a); x.lineWidth = w; x.lineCap = 'round'; x.beginPath(); x.moveTo(pts[0], pts[1]); if (pts.length === 6) x.quadraticCurveTo(pts[2], pts[3], pts[4], pts[5]); else x.lineTo(pts[2], pts[3]); x.stroke(); };
  // skin and the big planes
  x.fillStyle = css(sk); x.fillRect(0, 0, W, H);
  let g = x.createLinearGradient(0, 0, W, 0); g.addColorStop(0, css(shadow, .6)); g.addColorStop(.3, css(shadow, .35)); g.addColorStop(.42, css(shadow, 0)); g.addColorStop(.58, css(shadow, 0)); g.addColorStop(.7, css(shadow, .35)); g.addColorStop(1, css(shadow, .6)); x.fillStyle = g; x.fillRect(0, 0, W, H);
  g = x.createLinearGradient(0, 205, 0, H); g.addColorStop(0, css(shadow, 0)); g.addColorStop(1, css(shadow, .6)); x.fillStyle = g; x.fillRect(0, 205, W, H - 205);
  soft(256, 62, 80, hi, .22); mir(() => { soft(204, 134, 30, hi, .16); soft(216, 104, 34, shadow, .42); soft(214, 80, 24, hi, .12); line([238, 148, 222, 166, 226, 196], shadow, 4, .28); });
  // nose: lit bridge, tip, the shadow under it, nostrils
  x.fillStyle = css(hi, .22); x.fillRect(251, 92, 10, 56); soft(256, 146, 15, hi, .3); ell(256, 160, 22, 6, shadow, .45); mir(() => ell(246, 157, 4.5, 2.5, k(.3), .55));
  // eyes
  const e = mood === 'fear' ? 'wide' : mood === 'hurt' ? 'narrow' : f.eye || 'round', shut = st.shut || mood === 'sleep';
  mir(() => {
    const ex = 212, ey = 108;
    line([ex - 18, ey - 11, ex, ey - 18, ex + 17, ey - 11], k(.72), 2, .55);                    // lid crease
    if (shut) { line([ex - 17, ey, ex, ey + 4, ex + 17, ey], lidC, 3.5); return; }
    const ry = e === 'wide' ? 8.5 : e === 'narrow' ? 3.5 : 6;
    ell(ex, ey, 16, ry, new THREE.Color(0xd6cfc2).lerp(sk, .2));
    x.save(); x.beginPath(); x.ellipse(ex, ey, 16, ry, 0, 0, 7); x.clip(); ell(ex + 1, ey + (e === 'wide' ? 0 : 1), 7, 7, new THREE.Color(0x3a2618)); ell(ex + 1, ey + (e === 'wide' ? 0 : 1), 3, 3, new THREE.Color(0x0c0705)); x.restore();
    line([ex - 18, ey + 1, ex, ey - ry - 5, ex + 17, ey], lidC, 3.5);                          // upper lid and lashes
    line([ex - 15, ey + 2, ex, ey + ry + 3, ex + 15, ey + 1], k(.7), 2, .7);                // lower lid
    if (e === 'tired' || mood === 'sad') soft(ex, ey + 12, 14, k(.6, 0x402040), .35);
  });
  // brows: inner end near the nose; mood tilts them
  let b = f.brow || 'flat'; if (mood === 'fear' || mood === 'sad') b = 'worried'; else if (mood === 'hurt') b = 'angled';
  const BR = { flat: [84, 82, 85], thick: [84, 81, 84], arched: [86, 77, 85], angled: [90, 84, 80], worried: [76, 80, 87], raised: [77, 74, 78] }[b] || [84, 82, 85];
  if (mood === 'fear') BR[0] -= 4;
  mir(() => { x.strokeStyle = css(browC, .92); x.lineWidth = b === 'thick' ? 9 : 6.5; x.lineCap = 'round'; x.beginPath(); x.moveTo(236, BR[0]); x.quadraticCurveTo(212, BR[1] - 3, 188, BR[2]); x.stroke(); });
  // mouth
  const m = mood === 'sad' ? 'down' : mood === 'hurt' ? 'grit' : f.mouth || 'flat', open = st.open || mood === 'fear';
  const cy = 188, cw = m === 'small' ? 23 : 31, up = m === 'smile' ? -4 : m === 'down' ? 5 : 0, upR = m === 'smirk' ? -5 : up;
  ell(256, cy + 5, cw - 7, 4.5, lipC.clone().multiplyScalar(1.1), .9);                       // lower lip
  x.fillStyle = css(lipC, .95); x.beginPath(); x.moveTo(256 - cw, cy + up); x.quadraticCurveTo(246, cy - 6, 256, cy - 3); x.quadraticCurveTo(266, cy - 6, 256 + cw, cy + upR); x.quadraticCurveTo(256, cy + 1, 256 - cw, cy + up); x.fill();
  if (open) ell(256, cy + 2, mood === 'fear' ? 13 : 11, mood === 'fear' ? 8 : 5, new THREE.Color(0x2a1410));
  else if (m === 'grit') { x.fillStyle = 'rgba(225,218,200,.9)'; x.fillRect(240, cy - 1, 32, 5); line([236, cy - 1, 276, cy - 1], lidC, 1.5); line([236, cy + 4, 276, cy + 4], lidC, 1.5); }
  else line([256 - cw + 2, cy + up, 256, cy + 2, 256 + cw - 2, cy + upR], k(.42, 0x300808), 2.5);
  soft(256, 206, 22, hi, .12); soft(256, 172, 8, shadow, .25);                                // chin light, philtrum
  // marks
  for (const kx of f.x || []) {
    if (kx === 'freckles') for (let i = 0; i < 26; i++) { const a = (i * 2.399) % 6.28, r = 18 + (i * 7) % 26; ell(256 + Math.cos(a) * (40 + r), 132 + Math.sin(a) * 14, 1.6, 1.6, k(.75, 0x6a3010), .5); }
    if (kx === 'cheeks') mir(() => soft(200, 140, 26, new THREE.Color(0xb04a40), .16));
    if (kx === 'stubble') { x.save(); x.beginPath(); x.moveTo(166, 120); x.quadraticCurveTo(200, 168, 256, 166); x.quadraticCurveTo(312, 168, 346, 120); x.lineTo(352, 210); x.quadraticCurveTo(320, 256, 256, H); x.quadraticCurveTo(192, 256, 160, 210); x.closePath(); x.clip();
      x.fillStyle = css(hc, .2); x.fillRect(0, 100, W, H); for (let i = 0; i < 3000; i++) { x.fillStyle = css(hc, .22); x.fillRect(150 + rnd() * 212, 110 + rnd() * 146, 1.5, 1.5); } x.restore();
      ell(256, cy + 5, cw - 7, 4.5, lipC.clone().multiplyScalar(1.1), .9); line([256 - cw + 2, cy + up, 256, cy + 2, 256 + cw - 2, cy + upR], k(.42, 0x300808), 2.5); }
    if (kx === 'glasses') { x.strokeStyle = 'rgba(28,28,32,.95)'; x.lineWidth = 3; mir(() => { x.strokeRect(198, 92, 36, 26); }); line([234, 100, 278, 100], new THREE.Color(0x1c1c20), 3); }
    if (kx === 'lines') mir(() => { line([186, 112, 178, 120], k(.7), 1.5, .5); line([232, 176, 230, 196], k(.7), 2, .45); line([222, 62, 290, 60], k(.75), 1.5, .3); });
  }
  // hair: crown and back with a ragged hairline; beard
  if (cr.hs !== 'beanie') {
    x.fillStyle = css(hairC); x.beginPath(); x.moveTo(0, 0); x.lineTo(W, 0); x.lineTo(W, 160); x.lineTo(380, 160);
    x.quadraticCurveTo(352, 150, 350, 118); x.quadraticCurveTo(340, 66, 300, 48); x.quadraticCurveTo(256, 34, 212, 48); x.quadraticCurveTo(172, 66, 162, 118); x.quadraticCurveTo(160, 150, 132, 160);
    x.lineTo(0, 160); x.closePath(); x.fill();
    g = x.createLinearGradient(0, 30, 0, 70); g.addColorStop(0, css(hairC, 0)); g.addColorStop(1, css(shadow, .18)); x.fillStyle = g; x.fillRect(200, 40, 112, 30);   // the forehead under the hairline
    for (let i = 0; i < 700; i++) { x.fillStyle = 'rgba(255,255,255,.05)'; x.fillRect(rnd() * W, rnd() * 150, 1.5, 4); }
  }
  if (cr.beard) {
    x.fillStyle = css(hairC, .97); x.beginPath(); x.moveTo(160, 112); x.quadraticCurveTo(176, 150, 214, 158); x.quadraticCurveTo(240, 164, 256, 170); x.quadraticCurveTo(272, 164, 298, 158); x.quadraticCurveTo(336, 150, 352, 112);
    x.lineTo(360, 200); x.quadraticCurveTo(330, 256, 256, H); x.quadraticCurveTo(182, 256, 152, 200); x.closePath(); x.fill();
    for (let i = 0; i < 1400; i++) { x.fillStyle = 'rgba(255,255,255,.05)'; x.fillRect(160 + rnd() * 192, 150 + rnd() * 106, 1.5, 4); }
    ell(256, cy + 4, cw - 6, 6, lipC.clone().multiplyScalar(1.05)); x.fillStyle = css(lipC); x.fillRect(256 - cw + 4, cy - 3, (cw - 4) * 2, 4);
    if (open) ell(256, cy + 2, 11, 5, new THREE.Color(0x2a1410)); else line([256 - cw + 4, cy + 1, 256 + cw - 4, cy + 1], k(.42, 0x300808), 2.5);
  }
  // fine grain, then shrink
  for (let i = 0; i < 5000; i++) { x.fillStyle = rnd() < .5 ? 'rgba(0,0,0,.035)' : 'rgba(255,255,255,.03)'; x.fillRect(rnd() * W, rnd() * H, 2, 2); }
  const o = document.createElement('canvas'); o.width = 128; o.height = 64; const ox = o.getContext('2d'); ox.imageSmoothingEnabled = true; ox.imageSmoothingQuality = 'high';
  const half = document.createElement('canvas'); half.width = 256; half.height = 128; const hx = half.getContext('2d'); hx.imageSmoothingQuality = 'high'; hx.drawImage(c, 0, 0, 256, 128);
  ox.drawImage(half, 0, 0, 128, 64);
  return J.canvasTex(o, false);
}
const FACE_TEX = {};
J.faceTexOf = (id, cr, key) => FACE_TEX[id + key] || (FACE_TEX[id + key] = faceTex(cr, { mood: key.split('_')[0], open: key.includes('_open'), shut: key.includes('_shut') }));
// per frame: blink, move the mouth while their line is being spoken, look afraid when something is close, sleep when lying down
J.faceTick = (m, dt) => {
  const fm = m.faceMat; if (!fm || !m.root.visible) return;
  m._bl = (m._bl === undefined ? Math.random() * 4 : m._bl) - dt; if (m._bl < -.13) m._bl = 2.5 + Math.random() * 4;
  let mood = m.sleeping ? 'sleep' : m.mood || '';
  if (!mood && J.G && J.G.ens) { const p = m.root.position; for (const e of J.G.ens) if (e.alive && Math.hypot(e.x - p.x, e.z - p.z) < 12) { mood = 'fear'; break; } }
  let talk = false;
  if (J.ui && J.ui.subs && mood !== 'sleep') { const sh = m.cr.short.toLowerCase(), nm = m.cr.name.toLowerCase(); for (const s of J.ui.subs) { const w = String(s.who || '').toLowerCase(); if (s.shown < s.text.length && (w === nm || w.startsWith(sh))) { talk = true; break; } } }
  m._tk = (m._tk || 0) + dt;
  const key = mood + (talk && (m._tk * 9 | 0) % 2 ? '_open' : '') + (m._bl < 0 && mood !== 'sleep' ? '_shut' : '');
  if (key !== m._fk) { m._fk = key; fm.map = J.faceTexOf(m.id, m.cr, key); }
};
/* ---------- Keis textures: pixel-drawn at 64 px, posterised, seeded (the same every run) ---------- */
const kpost = (x, w, h, step = 18) => { const d = x.getImageData(0, 0, w, h), a = d.data; for (let i = 0; i < a.length; i += 4) for (let c = 0; c < 3; c++) a[i + c] = Math.min(255, Math.round(a[i + c] / step) * step); x.putImageData(d, 0, 0); };
// tarnished metal for the bodies: patina blotches, dark grime in streaks, a few bright scratches
J.keisMetal = (kind = 0) => {
  const key = 'keisMetal' + kind; if (J._tex[key]) return key;
  const c = document.createElement('canvas'); c.width = c.height = 32; const x = c.getContext('2d'), r = J.seed(4100 + kind);
  const base = [[138, 120, 86], [96, 86, 70], [196, 156, 62]][kind] || [138, 120, 86];
  for (let y = 0; y < 32; y++) for (let i = 0; i < 32; i++) { const n = (r() - .5) * 26; x.fillStyle = `rgb(${base[0] + n | 0},${base[1] + n | 0},${base[2] + n * .7 | 0})`; x.fillRect(i, y, 1, 1); }
  for (let k = 0; k < 7; k++) { x.fillStyle = kind === 2 ? 'rgba(70,52,16,.45)' : 'rgba(58,74,58,.35)'; x.beginPath(); x.ellipse(r() * 32, r() * 32, 2 + r() * 5, 1 + r() * 3, r() * 3, 0, 7); x.fill(); }   // patina
  for (let k = 0; k < 9; k++) { x.fillStyle = 'rgba(30,20,12,.4)'; const sx = r() * 32 | 0, sl = 4 + r() * 12 | 0; x.fillRect(sx, r() * 20 | 0, 1, sl); }                                    // grime runs
  for (let k = 0; k < 5; k++) { x.fillStyle = kind === 2 ? 'rgba(255,236,170,.55)' : 'rgba(230,220,190,.45)'; x.fillRect(r() * 32 | 0, r() * 32 | 0, 2 + r() * 4 | 0, 1); }       // scratches
  for (let k = 0; k < 4; k++) { x.fillStyle = 'rgba(110,50,24,.5)'; x.fillRect(r() * 32 | 0, r() * 32 | 0, 2, 2); }                                                                     // rust pits
  kpost(x, 32, 32, 14);
  J._tex[key] = J.canvasTex(c); return key;
};
// the face set in the key's bow: cracked, yellowed enamel, two deep sockets with a red point in each,
// rust running down from the eyes, and a keyhole for a mouth with a row of key teeth along its top
J.keisFace = (kind = 0) => {
  const key = 'kf3_' + kind; if (J._tex[key]) return J._tex[key];
  const c = document.createElement('canvas'); c.width = c.height = 64; const x = c.getContext('2d'), r = J.seed(5200 + kind);
  const gold = kind === 2, B = gold ? [176, 138, 56] : [214, 204, 176];
  for (let y = 0; y < 64; y++) for (let i = 0; i < 64; i++) {
    const d = Math.hypot(i - 32, y - 31) / 32, v = 1 - Math.max(0, d - .45) * 1.1, n = (r() - .5) * 16;
    x.fillStyle = `rgb(${B[0] * v + n | 0},${B[1] * v + n | 0},${B[2] * v + n * .6 | 0})`; x.fillRect(i, y, 1, 1);
  }
  // grime in the low parts and cracks
  for (let k = 0; k < 40; k++) { x.fillStyle = `rgba(60,44,28,${.15 + r() * .25})`; x.fillRect(r() * 64 | 0, 40 + r() * 24 | 0, 1 + r() * 3 | 0, 1); }
  x.strokeStyle = 'rgba(40,28,18,.8)'; x.lineWidth = 1;
  const crack = (px, py, n) => { x.beginPath(); x.moveTo(px, py); for (let k = 0; k < n; k++) { px += (r() - .5) * 6; py += 1.5 + r() * 3; x.lineTo(px | 0, py | 0); } x.stroke(); };
  crack(30, 1, 5); crack(52, 8, 4); crack(9, 30, 3);
  // eye sockets
  for (const [ex, tilt] of [[21, -.18], [43, .18]]) {
    x.fillStyle = '#2a1c14'; x.beginPath(); x.ellipse(ex, 25, 8.5, 10, tilt, 0, 7); x.fill();
    x.fillStyle = '#070404'; x.beginPath(); x.ellipse(ex, 26, 6.5, 8, tilt, 0, 7); x.fill();
    x.fillStyle = '#5a0c08'; x.fillRect(ex - 2 + (ex < 32 ? 1 : -1), 28, 4, 3);
    x.fillStyle = '#ff3a1c'; x.fillRect(ex - 1 + (ex < 32 ? 1 : -1), 29, 2, 2);
    // rust tears
    x.fillStyle = 'rgba(96,40,18,.75)'; for (let k = 0; k < 2; k++) { const tx = ex - 3 + k * 5 + (r() * 2 | 0); x.fillRect(tx, 35, 1, 6 + r() * 9 | 0); }
  }
  // the keyhole mouth
  x.fillStyle = '#0a0605'; x.beginPath(); x.arc(32, 44, 5.5, 0, 7); x.fill();
  x.beginPath(); x.moveTo(28.5, 46); x.lineTo(35.5, 46); x.lineTo(38, 60); x.lineTo(26, 60); x.closePath(); x.fill();
  x.fillStyle = gold ? '#e8d08a' : '#e4dcc0';
  for (let k = 0; k < 5; k++) { const tx = 27 + k * 2.2 | 0, th = 2 + (k % 2) * 2; x.fillRect(tx, 39 + (k === 0 || k === 4 ? 2 : 0), 2, th); }
  x.fillStyle = 'rgba(90,10,6,.6)'; x.fillRect(30, 50, 4, 6);
  kpost(x, 64, 64, 12);
  return (J._tex[key] = J.canvasTex(c, false));
};

/* ---------- humans ---------- */
// returns {root, parts..., cr, cos}; root at the feet, facing +z
J.makeHuman = (id, o = {}) => {
  const cr = J.CREW[id] || J.CREW.mateo; if (!cr.face && FACE[id]) cr.face = FACE[id];
  const cos = o.cos || J.cosOf(id), b = cr.b, H = cr.h;
  const helmet = o.helmet !== undefined ? o.helmet : false;
  const suit = J.col(cos.suit), trim = J.col(cos.trim), glove = J.col(cos.glove), boot = J.col(cos.boot), skin = J.col(cr.skin), hair = J.col(cr.hair);
  const root = new THREE.Group(); const m = { root, cr, cos };
  const body = new THREE.Group(); body.scale.set(1, H, 1); root.add(body);
  // low-poly body: tapered 5-6 sided limbs, faceted hands and boots (flat shading does the rest)
  const cyl = (rt, rb, h, seg, mat, x, y, z, par, sz = 1) => { const g = new THREE.CylinderGeometry(rt, rb, h, seg); g.scale(1, 1, sz); const me = new THREE.Mesh(g, mat); me.position.set(x, y, z); par.add(me); return me; };
  m.hips = cyl(.19 * b, .17 * b, .2, 6, suit, 0, .94, 0, body, .7);
  const bootGeo = (() => { const g = new THREE.BoxGeometry(.15 * b, .11, .27, 1, 1, 1), p = g.attributes.position; for (let i = 0; i < p.count; i++) { if (p.getZ(i) > 0 && p.getY(i) > 0) p.setY(i, p.getY(i) - .045); if (p.getZ(i) > 0) p.setX(i, p.getX(i) * .8); } g.computeVertexNormals(); return g; })();
  const leg = (s) => {
    const hip = new THREE.Group(); hip.position.set(s * .1 * b, .9, 0); body.add(hip);
    cyl(.088 * b, .07 * b, .46, 6, suit, 0, -.22, 0, hip);
    const knee = new THREE.Group(); knee.position.y = -.45; hip.add(knee);
    cyl(.072 * b, .06 * b, .4, 6, suit, 0, -.2, 0, knee);
    const bt = new THREE.Mesh(bootGeo, boot); bt.position.set(0, -.42, .04); knee.add(bt);
    return [hip, knee];
  };
  [m.hipL, m.kneeL] = leg(-1); [m.hipR, m.kneeR] = leg(1);
  const torso = m.torso = new THREE.Group(); torso.position.y = .98; body.add(torso);
  // turned a sixth first and only then squashed, so the barrel has an even, flat front (squashed first and turned after, it came out lopsided)
  const tg = new THREE.CylinderGeometry(.25 * b, .2 * b, .6, 6); tg.rotateY(Math.PI / 6); tg.scale(1, 1, .68);
  const tm = new THREE.Mesh(tg, suit); tm.position.y = .3; torso.add(tm);
  // where the chest actually is: the torso is a six-sided barrel, flat at the front, squashed front to back,
  // so badges, straps and the key sit on it instead of hanging in the air in front of it (or sinking into it)
  const chestZ = (x, y) => { const r = (.2 + .05 * Math.min(1, Math.max(0, y / .6))) * b, ax = Math.abs(x); return (ax <= r * .5 ? .866 * r : Math.max(0, .866 * r - 1.732 * (ax - .5 * r))) * .68; };
  const onChest = (me, x, y, lift = .003) => { me.position.set(x, y, chestZ(x, y) + lift); if (Math.abs(x) > (.2 + .05 * y / .6) * b * .5) me.rotation.y = Math.sign(x) * .867; me.rotation.x = .05; return me; };
  { const rg = new THREE.CylinderGeometry(.262 * b, .255 * b, .05, 6); rg.rotateY(Math.PI / 6); rg.scale(1, 1, .7); const rm = new THREE.Mesh(rg, trim); rm.position.y = .42; torso.add(rm); }
  onChest(J.box(.07, .3, .02, trim, 0, 0, 0, torso), -.1 * b, .25, -.004);
  const tag = new THREE.Mesh(new THREE.PlaneGeometry(.18, .045), J.M('tag' + id + cos.id, { basic: true, po: true, tex: J.textTex(cr.short.toUpperCase(), 64, 16, '#' + new THREE.Color(cos.trim).getHexString(), '#f0ead8', 'bold 11px monospace') }));
  torso.add(tag); onChest(tag, .1 * b, .34, .004);   // under the chest band, not behind it
  const flag = onChest(J.box(.08, .05, .01, J.col(0x9e2b25), 0, 0, 0, torso), -.17 * b, .48, .002);
  if (cos.pack || helmet) J.box(.38 * b, .46, .18, J.col(cos.id === 'white' ? 0xcfcdc4 : cos.suit), 0, .3, -.24 * Math.min(b, 1.2), torso);
  const arm = (s) => {
    const sh = new THREE.Group(); sh.position.set(s * .315 * b, .55, 0); torso.add(sh);
    const sb = Math.sqrt(b), cap = new THREE.Mesh(new THREE.IcosahedronGeometry(.075 * sb, 0), suit); cap.scale.set(1, .8, 1); sh.add(cap);
    cyl(.062 * sb, .056 * sb, .34, 5, suit, 0, -.16, 0, sh);
    const el = new THREE.Group(); el.position.y = -.33; sh.add(el);
    cyl(.056 * sb, .046 * sb, .3, 5, suit, 0, -.14, 0, el);
    const hd = new THREE.Mesh(new THREE.IcosahedronGeometry(.056, 0), glove); hd.scale.set(.95, 1.15, .8); hd.position.y = -.33; el.add(hd);
    return [sh, el];
  };
  [m.shL, m.elL] = arm(-1); [m.shR, m.elR] = arm(1);
  m.shL.rotation.z = -.08; m.shR.rotation.z = .08;

  // what they carry: Joe's key on a cord, Mateo's headphones and tape deck, Darren's camera, Pip's spanner; Forrest's pencil goes behind his ear (below)
  const kit = cr.face && cr.face.kit, fz = .172 * Math.min(b, 1.25), dk = J.col(0x1c1c1e);
  if (kit === 'key') { onChest(J.box(.012, .2, .012, J.col(0x3a3020), 0, 0, 0, torso), 0, .46, .006); const k = onChest(J.box(.035, .07, .012, J.col(0xb8902a, { spec: 0x886622, shin: 40 }), 0, 0, 0, torso), 0, .34, .007); onChest(J.box(.055, .03, .012, J.col(0xb8902a), 0, 0, 0, torso), 0, .385, .007); k.rotation.z = .15; }
  if (kit === 'tape') { J.box(.05, .09, .13, dk, .225 * b, .93, .02, body); J.box(.006, .03, .08, J.col(0xe8e0c8), .253 * b, .945, .02, body); for (const s2 of [-1, 1]) J.cyl(.045, .045, .03, 8, dk, s2 * .1, .675, .02, torso).rotation.z = Math.PI / 2; J.box(.2, .018, .018, dk, 0, .715, -.03, torso); }
  if (kit === 'camera') { const st = onChest(J.box(.025, .62, .012, dk, 0, 0, 0, torso), .02, .3, .005); st.rotation.z = .62; J.box(.09, .11, .16, dk, -.25 * b, .9, .03, body); J.cyl(.035, .04, .06, 8, J.col(0x333336), -.25 * b, .9, .14, body).rotation.x = Math.PI / 2; J.box(.01, .02, .03, J.M('camRed', { basic: true, color: 0xc02818 }), -.297 * b, .94, .06, body); }
  if (kit === 'wrench') { const w = J.box(.03, .22, .02, J.col(0x8a8c90, { spec: 0x666666, shin: 30 }), .09, -.18, .07, m.hipR); J.box(.07, .04, .02, J.col(0x8a8c90), .09, -.07, .07, m.hipR); w.rotation.z = .05; }
  const head = m.head = new THREE.Group(); head.position.y = .62; torso.add(head);
  J.cyl(.052, .06, .1, 5, skin, 0, .02, 0, head);
  if (!helmet || o.helmetOff) {
    // a faceted head turned on a lathe: 8 sides, chin to crown; the face is painted on the front half of the wrap
    const hg = new THREE.Group(); hg.position.y = .03; hg.scale.setScalar(.84); head.add(hg);   // adult proportions: about 1 to 7
    const lathe = (pts, mat, seg = 8, ps = Math.PI, pl = Math.PI * 2) => { const g = new THREE.LatheGeometry(pts.map(([r, y]) => new THREE.Vector2(r, y)), seg, ps, pl); const me = new THREE.Mesh(g, mat); hg.add(me); return me; };
    const fm = J.M('face4' + id + '_' + (J._faceN = (J._faceN || 0) + 1), { tex: J.faceTexOf(id, cr, ''), flat: true }); m.faceMat = fm; m.id = id;
    lathe(HEAD, fm).scale.set(1, 1, 1.04);
    const nose = new THREE.Mesh(new THREE.ConeGeometry(.024, .05, 4), skin); nose.rotation.set(Math.PI / 2 - .45, Math.PI / 4, 0); nose.position.set(0, .148, .128); nose.scale.set(1, 1, .75); hg.add(nose);
    for (const s of [-1, 1]) { const ear = J.box(.022, .055, .045, skin, s * .128, .17, -.01, hg); ear.rotation.y = s * .3; }
    // hair: low caps and tufts over the painted hairline
    const cap = (pts, mat, ps, pl) => { const me = lathe(pts.map(([r, y]) => [r * 1.035 + .003, y]), mat, 8, ps, pl); me.scale.z = 1.04; return me; };
    if (cr.hs === 'curly') { cap([[.136, .2], [.137, .26], [.12, .31], [.07, .345], [.001, .355]], hair); for (let i = 0; i < 7; i++) { const a = i / 7 * Math.PI * 2, t = new THREE.Mesh(new THREE.IcosahedronGeometry(.05, 0), hair); t.position.set(Math.sin(a) * .085, .335 + (i % 2) * .015, Math.cos(a) * .08 - .01); hg.add(t); } }
    else if (cr.hs === 'beanie') { const bn = J.col(0xc85a1c); cap([[.142, .22], [.142, .27], [.12, .33], [.07, .375], [.001, .385]], bn); const cuff = J.cyl(.148, .148, .055, 8, J.col(0x9a4414), 0, .235, 0, hg); cuff.rotation.y = Math.PI / 8; }
    else if (cr.hs === 'side') { cap([[.135, .22], [.136, .27], [.115, .32], [.065, .35], [.001, .358]], hair); cap([[.138, .1], [.138, .22]], hair, Math.PI / 2, Math.PI); const fr = J.box(.13, .04, .06, hair, -.04, .29, .1, hg); fr.rotation.z = .3; fr.rotation.x = -.3; }
    else { cap([[.133, .24], [.13, .285], [.1, .325], [.05, .345], [.001, .35]], hair); cap([[.136, .13], [.136, .24]], hair, Math.PI / 2, Math.PI); }
    if (cr.beard) cap([[.07, .005], [.112, .04], [.134, .1], [.134, .13]], hair, Math.PI * 1.5, Math.PI);
    if (cr.face && cr.face.kit === 'pencil') { const pc = J.box(.018, .018, .16, J.col(0xe0b020), .132, .19, .0, hg); pc.rotation.x = .35; J.box(.02, .02, .02, J.col(0xe88aa0), .132, .22, -.075, hg); }
    if (cr.headset) { const hs = J.col(0x1a1a1a); for (const s of [-1, 1]) J.cyl(.045, .045, .035, 6, hs, s * .14, .15, 0, hg).rotation.z = Math.PI / 2; const band = new THREE.Mesh(new THREE.TorusGeometry(.145, .012, 3, 8, Math.PI), hs); band.position.y = .15; hg.add(band); J.box(.015, .015, .12, hs, -.13, .08, .07, hg).rotation.y = -.3; }
  }
  if (helmet && !o.helmetOff) {
    const h = J.makeHelmet(head, { visor: cos.id === 'gold' ? 0x8a6a1c : 0x5a4418, gold: true });
    m.visor = h.visor; m.helm = h.g;
  } else if (helmet) J.cyl(.2, .21, .06, 10, J.col(0xb8b6ae), 0, .03, 0, head);   // helmet off: only the neck ring stays on the suit
  m.t = Math.random() * 10;
  return m;
};
/* ---------- the space helmet: a round shell with a face opening, a visor that slides up over the top, a neck ring.
   The shell is big enough to hold the head box and every hair style, so nothing pokes through it. ---------- */
J.makeHelmet = (head, o = {}) => {
  const g = new THREE.Group(); g.position.y = .2; head.add(g);
  const R = .25, w = o.tall ? .46 : .62, t0 = o.tall ? .86 : 1.0, t1 = o.tall ? 2.25 : 2.18, SC = [1, 1.08, 1.06];
  const shell = J.M('helmShell' + (o.shell || 0), { color: o.shell || 0xe6e3da, side: THREE.DoubleSide, flat: false, spec: 0x666666, shin: 24 });
  const part = (geo) => { const m = new THREE.Mesh(geo, shell); m.scale.set(...SC); g.add(m); return m; };
  const F = Math.PI / 2;
  part(new THREE.SphereGeometry(R, 16, 11, F + w, Math.PI * 2 - 2 * w, 0, Math.PI));   // back and sides
  part(new THREE.SphereGeometry(R, 5, 5, F - w, 2 * w, 0, t0));                        // brow over the opening
  part(new THREE.SphereGeometry(R, 5, 3, F - w, 2 * w, t1, Math.PI - t1));             // chin
  // a dark rim round the opening, so the edge reads at 270p
  const rim = J.col(0x3a3a3c);
  for (const [a, b] of [[t0, t0 + .07], [t1 - .07, t1]]) { const r = new THREE.Mesh(new THREE.SphereGeometry(R * 1.008, 6, 1, F - w, 2 * w, a, b - a), rim); r.scale.set(...SC); g.add(r); }
  for (const s of [-1, 1]) { const r = new THREE.Mesh(new THREE.SphereGeometry(R * 1.008, 1, 6, F + s * w - (s > 0 ? .06 : 0), .06, t0, t1 - t0), rim); r.scale.set(...SC); g.add(r); }
  // neck ring and the two side lamps
  J.cyl(.2, .22, .07, 12, J.col(0xa8a6a0, { spec: 0x888888, shin: 30 }), 0, -.24, 0, g);
  for (const s of [-1, 1]) J.box(.05, .07, .09, J.col(0x9a9890), s * .255, .02, .02, g);
  // the visor: the same curve as the shell, just outside it, covering the opening; it pivots at the shell's centre
  const visor = new THREE.Group(); g.add(visor);
  const vm = J.M('visor' + (o.visor || 0x2a2620), { color: o.visor || 0x2a2620, spec: 0x9a9a9a, shin: 40, emissive: o.gold ? 0x1a1004 : 0x050403, flat: false, side: THREE.DoubleSide });
  const vg = new THREE.Mesh(new THREE.SphereGeometry(R * 1.025, 8, 6, F - w - .05, 2 * w + .1, t0 - .06, t1 - t0 + .12), vm); vg.scale.set(...SC); visor.add(vg);
  if (o.visorUp) visor.rotation.x = -1.15;
  return { g, visor, R, SC };
};
// procedural animation. mode: idle | walk | run | sit | float | dead | point | panic
J.animHuman = (m, dt, spd = 0, mode) => {
  J.faceTick(m, dt);
  m.t += dt * (spd > .1 ? 1.8 + spd * 1.6 : 1);
  const t = m.t, sw = spd > .1 ? Math.sin(t * 2.4) * Math.min(.9, .3 + spd * .12) : 0;
  mode = mode || (spd > .1 ? 'walk' : 'idle');
  m.hipL.rotation.x = sw; m.hipR.rotation.x = -sw;
  m.kneeL.rotation.x = Math.max(0, -Math.sin(t * 2.4 - .6)) * (spd > .1 ? .9 : 0);
  m.kneeR.rotation.x = Math.max(0, Math.sin(t * 2.4 - .6)) * (spd > .1 ? .9 : 0);
  m.shL.rotation.x = -sw * .8; m.shR.rotation.x = sw * .8;
  m.elL.rotation.x = m.elR.rotation.x = spd > .1 ? -.35 : -.08;
  m.torso.rotation.x = spd > 4 ? .2 : 0; m.torso.position.y = .98 + (spd > .1 ? Math.abs(Math.cos(t * 2.4)) * .03 : Math.sin(t) * .005);
  m.head.rotation.y = Math.sin(t * .3) * .2;
  if (mode === 'float') { m.hipL.rotation.x = .3 + Math.sin(t * .7) * .1; m.hipR.rotation.x = .1; m.kneeL.rotation.x = .4; m.shL.rotation.z = -.5; m.shR.rotation.z = .5; }
  if (mode === 'sit') { m.hipL.rotation.x = m.hipR.rotation.x = -1.5; m.kneeL.rotation.x = m.kneeR.rotation.x = 1.5; m.torso.position.y = .98; m.shL.rotation.x = m.shR.rotation.x = -.5; m.elL.rotation.x = m.elR.rotation.x = -.6; }
  if (mode === 'point') { m.shR.rotation.x = -1.5; m.elR.rotation.x = 0; }
  if (mode === 'panic') { m.shL.rotation.x = m.shR.rotation.x = -2.6 + Math.sin(t * 9) * .2; m.head.rotation.y = Math.sin(t * 5) * .6; }
  if (mode === 'aim') { m.shR.rotation.x = -1.45; m.shL.rotation.x = -1.3; m.shL.rotation.z = .4; m.elR.rotation.x = m.elL.rotation.x = 0; }
};

/* ---------- Keis (the keys) ---------- */
J.KEIS = {
  keis: { hp: 150, walk: 1.3, run: 4.0, dmg: 20, reach: 1.7, cd: 1.15, rad: .45, h: 2.5, hitR: .45 },
  kucuk: { hp: 28, walk: 2.4, run: 5.6, dmg: 7, reach: 1.1, cd: .8, rad: .3, h: 1.1, hitR: .35, fly: true },
  kilit: { hp: 520, walk: 1.2, run: 2.5, dmg: 34, reach: 2.2, cd: 1.6, rad: .8, h: 2.6, hitR: .85 },
  ana: { hp: 3200, walk: 0, run: 0, dmg: 30, reach: 6, cd: 2.4, rad: 2.5, h: 9, hitR: 2.4 }
};
J.makeKeis = (type = 'keis', variant = 0) => {
  const root = new THREE.Group(), m = { root, type };
  const dark = J.col(0x2e2822);
  const faceM = J.M('kface3_' + (type === 'kucuk' ? 2 : 0), { tex: J.keisFace(type === 'kucuk' ? 2 : 0), flat: true, emissive: 0x1a0c06 });
  const tcyl = (rt, rb, h, seg, mat, x, y, z, par) => { const me = new THREE.Mesh(new THREE.CylinderGeometry(rt, rb, h, seg), mat); me.position.set(x, y, z); par.add(me); return me; };
  // the bow of a key with a face set into it: a chunky ring, a recessed face plate with a rim, a plain back
  const bow = (r, tube, ring, parent, y) => {
    const g = new THREE.Group(); g.position.y = y; parent.add(g);
    const rg = new THREE.TorusGeometry(r, tube, 4, 12); const rm = new THREE.Mesh(rg, ring); rm.scale.set(1, 1.1, 1.35); rm.rotation.z = Math.PI / 12; g.add(rm);
    const fr = r * .9;
    const rim = new THREE.Mesh(new THREE.CylinderGeometry(fr, fr, tube * 1.1, 12, 1, true), dark); rim.rotation.x = Math.PI / 2; rim.scale.y = 1; rim.scale.z = 1.1; g.add(rim);
    const f = new THREE.Mesh(new THREE.CircleGeometry(fr, 12), faceM); f.position.z = tube * .5; f.scale.y = 1.1; g.add(f);
    const back = new THREE.Mesh(new THREE.CircleGeometry(fr, 12), ring); back.rotation.y = Math.PI; back.position.z = -tube * .5; back.scale.y = 1.1; g.add(back);
    g.userData.face = f;
    return g;
  };
  if (type === 'keis') {
    // a giant antique key that walks: the bow is the head, the barrel is the spine, the warded bit hangs as a pelvis,
    // the limbs are thin rods and the fingers are three small keys on each hand
    const iron = J.M('kiron3_' + variant, { tex: J.keisMetal(variant === 1 ? 1 : 0), color: 0xffffff, spec: 0x554433, shin: 18 });
    const band = J.M('kband3', { tex: J.keisMetal(1), color: 0xb0a490, spec: 0x332211, shin: 10 });
    const rust = J.col(0x5a3a22, { spec: 0x110800, shin: 4 });
    const body = m.body = new THREE.Group(); root.add(body);
    const leg = (s) => {
      const hip = new THREE.Group(); hip.position.set(s * .11, .95, 0); body.add(hip);
      hip.add(new THREE.Mesh(new THREE.IcosahedronGeometry(.06, 0), iron));
      tcyl(.05, .04, .48, 5, iron, 0, -.24, 0, hip);
      const k = new THREE.Group(); k.position.y = -.48; hip.add(k);
      k.add(new THREE.Mesh(new THREE.IcosahedronGeometry(.048, 0), band));
      tcyl(.04, .032, .44, 5, iron, 0, -.22, 0, k);
      // a foot cut like a key bit: a flat blade with two teeth at the toe
      J.box(.085, .045, .24, iron, 0, -.45, .06, k); J.box(.03, .05, .05, rust, s * .02, -.47, .19, k); J.box(.03, .035, .04, rust, -s * .02, -.475, .15, k);
      return [hip, k];
    };
    [m.hipL, m.kneeL] = leg(-1); [m.hipR, m.kneeR] = leg(1);
    m.torso = new THREE.Group(); m.torso.position.y = .95; body.add(m.torso);
    // pelvis: the bit, with its wards cut out of the lower edge
    J.box(.32, .22, .055, iron, .02, -.05, .01, m.torso);
    for (const [px, h] of [[-.11, .09], [-.03, .05], [.05, .1], [.13, .06]]) J.box(.05, h, .06, rust, px, -.16 - h / 2 + .02, .01, m.torso);
    tcyl(.085, .105, 1.0, 8, iron, 0, .5, 0, m.torso);                                    // the barrel
    tcyl(.112, .112, .07, 8, band, 0, .03, 0, m.torso);
    for (const y of [.36, .7]) tcyl(.11, .11, .035, 8, band, 0, y, 0, m.torso);
    for (const [y, h, d] of [[.22, .07, .07], [.42, .05, .1], [.58, .08, .06], [.8, .05, .09]]) J.box(.05, h, d, rust, 0, y, -.1 - d / 2 + .02, m.torso);   // teeth down the back
    for (const [y, r] of [[1.0, .15], [1.06, .13], [1.11, .1]]) tcyl(r, r, .045, 8, band, 0, y, 0, m.torso);   // collar
    J.box(.5, .055, .07, iron, 0, .95, 0, m.torso);                                        // shoulder bar
    m.head = bow(.3, .065, iron, m.torso, 1.44);
    m.faceT = m.head.userData.face;
    // a gothic finial on top and two short barbs at the sides, like the bow of a church key
    const fin = new THREE.Mesh(new THREE.OctahedronGeometry(.07, 0), band); fin.scale.set(1, 1.6, .8); fin.position.y = .46; m.head.add(fin);
    tcyl(.025, .035, .1, 4, iron, 0, .38, 0, m.head);
    for (const sd of [-1, 1]) { const b = new THREE.Mesh(new THREE.ConeGeometry(.04, .16, 4), iron); b.rotation.z = -sd * Math.PI / 2; b.position.set(sd * .4, .05, 0); m.head.add(b); }
    const arm = (s) => {
      const sh = new THREE.Group(); sh.position.set(s * .24, .95, 0); m.torso.add(sh);
      sh.add(new THREE.Mesh(new THREE.IcosahedronGeometry(.055, 0), band));
      tcyl(.042, .036, .62, 5, iron, 0, -.31, 0, sh);
      const el = new THREE.Group(); el.position.y = -.62; sh.add(el);
      el.add(new THREE.Mesh(new THREE.IcosahedronGeometry(.042, 0), band));
      tcyl(.036, .028, .56, 5, iron, 0, -.28, 0, el);
      const hand = new THREE.Group(); hand.position.y = -.58; el.add(hand); m['hand' + (s < 0 ? 'L' : 'R')] = hand;
      J.box(.11, .08, .04, iron, 0, -.02, 0, hand);
      for (let i = 0; i < 3; i++) {                                                           // fingers: three small keys
        const f = new THREE.Group(); f.position.set((i - 1) * .032, -.03, 0); f.rotation.set(.18, 0, (i - 1) * .14); hand.add(f);
        tcyl(.014, .01, .23, 4, iron, 0, -.115, 0, f); J.box(.03, .032, .012, rust, .017, -.21, 0, f);
      }
      return [sh, el];
    };
    [m.shL, m.elL] = arm(-1); [m.shR, m.elR] = arm(1);
    m.shL.rotation.z = -.16; m.shR.rotation.z = .16;
  } else if (type === 'kucuk') {
    // a small flying key: bow with its face, collar, a short barrel and a bit that chatters like a jaw
    const body = m.body = new THREE.Group(); body.position.y = .7; root.add(body);
    const gold = J.M('kgold3', { tex: J.keisMetal(2), color: 0xffffff, spec: 0xffeeaa, shin: 36, emissive: 0x120a00 });
    const dk = J.col(0x3a2c12);
    m.head = bow(.17, .04, gold, body, .12);
    for (const y of [-.07, -.1]) tcyl(.05, .05, .025, 6, gold, 0, y, 0, body);
    tcyl(.026, .03, .4, 6, gold, 0, -.31, 0, body);
    m.bit = new THREE.Group(); m.bit.position.set(.03, -.44, 0); body.add(m.bit);
    J.box(.1, .11, .024, gold, .05, -.04, 0, m.bit);
    for (const [px, h] of [[.02, .05], [.06, .03], [.09, .06]]) J.box(.022, h, .026, dk, px, -.1 - h / 2 + .01, 0, m.bit);
    // two links of the ring it once hung from
    const l1 = new THREE.Mesh(new THREE.TorusGeometry(.04, .01, 3, 8), gold); l1.position.y = .33; body.add(l1);
    const l2 = new THREE.Mesh(new THREE.TorusGeometry(.04, .01, 3, 8), gold); l2.position.y = .4; l2.rotation.y = Math.PI / 2; body.add(l2);
    m.tail = body;
  } else if (type === 'kilit') {
    const body = m.body = new THREE.Group(); root.add(body);
    const brass = J.M('kbrass', { color: 0x9a7a3a, spec: 0x665533, shin: 25 });
    const legs = [];
    for (const s of [-1, 1]) { const hip = new THREE.Group(); hip.position.set(s * .35, .75, 0); body.add(hip); J.box(.26, .75, .3, dark, 0, -.37, 0, hip); legs.push(hip); }
    [m.hipL, m.hipR] = legs;
    m.torso = new THREE.Group(); m.torso.position.y = .75; body.add(m.torso);
    J.box(1.35, 1.25, .7, brass, 0, .62, 0, m.torso);
    const sh = new THREE.Mesh(new THREE.TorusGeometry(.42, .11, 4, 8, Math.PI), J.M('kshackle', { color: 0xb8b8b0, spec: 0x999999, shin: 40 })); sh.position.y = 1.25; m.torso.add(sh);
    const f = new THREE.Mesh(new THREE.PlaneGeometry(.95, .95), faceM); f.position.set(0, .62, .356); m.torso.add(f);
    m.head = f;
    const arm = (s) => { const a = new THREE.Group(); a.position.set(s * .8, 1.1, 0); m.torso.add(a); J.box(.28, .9, .3, brass, 0, -.45, 0, a); J.box(.34, .3, .36, dark, 0, -.95, 0, a); return a; };
    m.shL = arm(-1); m.shR = arm(1);
  } else if (type === 'ana') {
    const body = m.body = new THREE.Group(); root.add(body);
    const old = J.M('kana', { color: 0xc8bfa4, spec: 0x332211, shin: 10, emissive: 0x100804 });
    J.cyl(.6, .8, 6, 7, old, 0, 3, 0, body);
    for (const y of [1, 3.5, 5.5]) J.cyl(1, 1, .4, 7, old, 0, y, 0, body);
    m.head = bow(2.4, .45, old, body, 8.4);
    m.arms = [];
    for (let i = 0; i < 4; i++) {
      const a = new THREE.Group(); a.position.set((i < 2 ? -1 : 1) * 1.1, 5 + (i % 2) * 1.5, 0); body.add(a);
      let p = a; const segs = [];
      for (let k = 0; k < 5; k++) { const s = new THREE.Group(); s.position.y = k ? -1.1 : 0; p.add(s); J.box(.32 - k * .04, 1.15, .32 - k * .04, old, 0, -.55, 0, s); if (k === 4) for (let t = 0; t < 3; t++) J.box(.12, .5, .12, dark, (t - 1) * .16, -1.2, 0, s); segs.push(s); p = s; }
      a.rotation.z = (i < 2 ? -1 : 1) * 1.2; m.arms.push({ g: a, segs, side: i < 2 ? -1 : 1, ph: i * 1.3 });
    }
  }
  root.traverse(o => { if (o.isMesh) o.userData.keis = true; });
  m.t = Math.random() * 10;
  return m;
};
J.animKeis = (m, dt, spd, mode) => {
  m.t += dt * (1 + spd * .9);
  const t = m.t;
  if (m.type === 'keis') {
    const cover = mode === 'cover';
    const sw = spd > .1 ? Math.sin(t * 2.8) * Math.min(.8, .25 + spd * .14) : Math.sin(t * .8) * .03;
    m.hipL.rotation.x = sw; m.hipR.rotation.x = -sw;
    m.kneeL.rotation.x = Math.max(0, -Math.sin(t * 2.8 - .5)) * .8 * (spd > .1); m.kneeR.rotation.x = Math.max(0, Math.sin(t * 2.8 - .5)) * .8 * (spd > .1);
    m.torso.rotation.x = .12 + (spd > 3 ? .35 : 0) + Math.sin(t * 7.3) * .02;
    m.torso.rotation.z = Math.sin(t * 1.3) * .06;
    m.shL.rotation.x = -sw * .6 + (spd > 3 ? -.6 : 0); m.shR.rotation.x = sw * .6 + (spd > 3 ? -.6 : 0);
    m.shL.rotation.z = -.16; m.shR.rotation.z = .16; m.shL.rotation.y = m.shR.rotation.y = 0;
    m.elL.rotation.x = m.elR.rotation.x = spd > 3 ? -.5 : -.1;
    m.head.rotation.x = 0;
    if (m.handL) { m.handL.rotation.set(0, 0, 0); m.handR.rotation.set(0, 0, 0); }
    // twitch
    m.head.rotation.z = Math.sin(t * .9) * .15 + (Math.sin(t * 13.7) > .96 ? .5 : 0);
    if (mode === 'attack') { m.shR.rotation.x = -2.4; m.shL.rotation.x = -2.1; m.elR.rotation.x = -.2; }
    if (mode === 'stun') { m.torso.rotation.x = -.3; m.head.rotation.z = Math.sin(t * 20) * .3; }
    if (mode === 'still') { m.hipL.rotation.x = m.hipR.rotation.x = 0; m.kneeL.rotation.x = m.kneeR.rotation.x = 0; m.torso.rotation.x = .05; }
    if (cover) {
      // the light hurts it: both hands over the face, head down and away, shaking; it can still run like that
      const sh = Math.sin(t * 31) * .05;
      m.torso.rotation.x = (spd > .1 ? .5 : .38) + sh; m.torso.rotation.z = Math.sin(t * 2.1) * .05;
      const C = [-1.6, -2.4, .16, 0, .9, .5];
      m.shL.rotation.x = m.shR.rotation.x = C[0] + sh; m.elL.rotation.x = m.elR.rotation.x = C[1] - sh;
      m.shL.rotation.z = C[2]; m.shR.rotation.z = -C[2]; m.shL.rotation.y = -C[3]; m.shR.rotation.y = C[3];
      if (m.handL) { m.handL.rotation.z = C[4] || 0; m.handR.rotation.z = -(C[4] || 0); m.handL.rotation.x = m.handR.rotation.x = C[5] || 0; }
      m.head.rotation.x = .35; m.head.rotation.z = Math.sin(t * 23) * .12;
    }
  } else if (m.type === 'kucuk') {
    m.body.position.y = .7 + Math.sin(t * 3) * .1;
    m.body.rotation.z = Math.sin(t * 2) * .22; m.head.rotation.y = 0;
    if (m.bit) m.bit.rotation.z = (mode === 'attack' ? .5 : .15) * Math.max(0, Math.sin(t * (mode === 'attack' ? 30 : 9)));   // the jaw
    if (mode === 'attack') m.body.rotation.x = -.8; else m.body.rotation.x *= .9;
  } else if (m.type === 'kilit') {
    const sw = spd > .1 ? Math.sin(t * 2) * .45 : 0;
    m.hipL.rotation.x = sw; m.hipR.rotation.x = -sw;
    m.torso.rotation.z = Math.sin(t * 2) * (spd > .1 ? .08 : .02);
    m.shL.rotation.x = -sw * .5; m.shR.rotation.x = sw * .5;
    if (mode === 'attack') { m.shL.rotation.x = m.shR.rotation.x = -2.6; }
  } else if (m.type === 'ana') {
    m.head.rotation.z = Math.sin(t * .4) * .1;
    for (const a of m.arms) {
      a.segs.forEach((s, k) => { s.rotation.z = Math.sin(t * 1.1 + a.ph + k * .7) * .25 * a.side; s.rotation.x = Math.sin(t * .9 + a.ph + k) * .2; });
      if (mode === 'attack') a.segs[0].rotation.x = -1.2;
    }
  }
};

/* ---------- weapons (view models) ---------- */
J.WPN = {
  wrench: { name: 'İngiliz anahtarı', melee: true, dmg: 38, rate: .55, range: 2.3 },
  flare: { name: 'İşaret tabancası', ammo: 'flare', mag: 1, dmg: 25, rate: .9, proj: true, snd: 'flare' },
  pistol: { name: 'Tabanca', ammo: 'pistol', mag: 12, dmg: 28, rate: .2, spread: .012, snd: 'pistol', rl: 1.3 },
  shotgun: { name: 'Pompalı tüfek', ammo: 'shell', mag: 6, dmg: 15, pel: 9, rate: .85, spread: .075, snd: 'shotgun', rl: 2.2 },
  cutter: { name: 'Plazma kesici', ammo: 'cell', mag: 50, dmg: 9, rate: .07, range: 6, beam: true, snd: 'cutter', auto: true, rl: 1.6, inf: true },
  rifle: { name: 'Darbe tüfeği', ammo: 'rifle', mag: 30, dmg: 19, rate: .095, spread: .022, auto: true, snd: 'rifle', rl: 1.8 }
};
J.WORDER = ['wrench', 'flare', 'pistol', 'shotgun', 'cutter', 'rifle'];
J.makeVM = (id, cos) => {
  const g = new THREE.Group(), m = { g };
  const sleeve = J.col(cos.suit), glove = J.col(cos.glove), trim = J.col(cos.trim);
  const metal = J.col(0x3a3c40, { spec: 0x666666, shin: 30 }), dark = J.col(0x1c1d20, { spec: 0x444444, shin: 20 });
  const hand = (x, y, z, rx = 0, parent = g) => {
    const h = new THREE.Group(); h.position.set(x, y, z); h.rotation.x = rx; parent.add(h);
    J.box(.08, .08, .1, glove, 0, 0, 0, h);
    const sl = J.box(.09, .09, .3, sleeve, 0, -.07, .15, h); sl.rotation.x = .45;
    const cf = J.box(.1, .1, .03, trim, 0, -.025, .06, h); cf.rotation.x = .45;
    return h;
  };
  m.muzzle = new THREE.Object3D();
  if (id === 'wrench') {
    const w = new THREE.Group(); w.position.set(.24, -.2, -.42); w.rotation.set(.2, -.2, .3); g.add(w);
    J.box(.04, .04, .36, J.col(0x8a8e94, { spec: 0xaaaaaa, shin: 40 }), 0, 0, -.12, w);
    J.box(.1, .05, .05, J.col(0x8a8e94, { spec: 0xaaaaaa, shin: 40 }), .02, 0, -.32, w);
    J.box(.04, .05, .06, J.col(0x8a8e94), .06, 0, -.36, w);
    J.box(.045, .045, .14, J.col(0xb03020), 0, 0, .02, w);
    hand(0, -.02, .05, 0, w);
    m.swing = w;
  } else if (id === 'flare') {
    J.box(.07, .09, .26, J.col(0xd46a1c), .22, -.17, -.42, g);
    J.cyl(.045, .045, .2, 7, J.col(0xd46a1c), .22, -.15, -.6, g).rotation.x = Math.PI / 2;
    J.box(.05, .14, .07, J.col(0x2a2a2a), .22, -.26, -.34, g).rotation.x = .3;
    hand(.22, -.27, -.3, .3);
    m.muzzle.position.set(.22, -.15, -.72);
  } else if (id === 'pistol') {
    J.box(.05, .07, .26, metal, .21, -.16, -.44, g);
    J.box(.045, .05, .22, dark, .21, -.205, -.42, g);
    J.box(.045, .13, .07, dark, .21, -.26, -.35, g).rotation.x = .25;
    hand(.21, -.28, -.31, .25);
    m.muzzle.position.set(.21, -.15, -.59);
  } else if (id === 'shotgun') {
    J.cyl(.028, .028, .7, 6, metal, .18, -.15, -.62, g).rotation.x = Math.PI / 2;
    J.cyl(.024, .024, .6, 6, dark, .18, -.2, -.58, g).rotation.x = Math.PI / 2;
    J.box(.08, .1, .26, J.col(0x5a3a22), .18, -.18, -.2, g);
    m.pump = J.box(.07, .07, .18, J.col(0x5a3a22), .18, -.2, -.6, g);
    hand(.19, -.27, -.18, .2);
    hand(.14, -.24, -.6, -.1);
    m.muzzle.position.set(.18, -.15, -.98);
  } else if (id === 'cutter') {
    J.box(.12, .14, .38, J.col(0xc8a020), .2, -.2, -.45, g);
    J.box(.13, .04, .3, J.col(0x222222), .2, -.11, -.45, g);
    for (let i = 0; i < 3; i++) J.cyl(.05, .05, .03, 8, J.col(0x777777), .2, -.18, -.68 - i * .05, g).rotation.x = Math.PI / 2;
    m.glow = J.sph(.035, 6, 4, J.M('cglow', { basic: true, color: 0x66ccff }), .2, -.18, -.8, g);
    hand(.2, -.3, -.36, .25);
    hand(.1, -.24, -.55, -.2);
    m.muzzle.position.set(.2, -.18, -.82);
  } else if (id === 'rifle') {
    J.box(.08, .12, .62, J.col(0x4a4f52, { spec: 0x555555, shin: 20 }), .19, -.18, -.5, g);
    J.box(.06, .06, .3, dark, .19, -.12, -.6, g);
    J.box(.05, .16, .07, dark, .19, -.3, -.45, g).rotation.x = -.2;
    m.strip = J.box(.085, .015, .4, J.M('rstrip', { basic: true, color: 0x55ddff }), .19, -.11, -.45, g);
    J.box(.07, .1, .2, dark, .19, -.2, -.12, g);
    hand(.19, -.28, -.3, .25);
    hand(.13, -.24, -.7, -.1);
    m.muzzle.position.set(.19, -.17, -.84);
  }   // empty hands: nothing on screen, the flashlight is only its light
  g.add(m.muzzle);
  m.flash = J.sph(.06, 5, 3, J.M('mflash', { basic: true, color: 0xffd27a }), 0, 0, 0, m.muzzle); m.flash.visible = false;
  // shrink around the grip so the weapon sits smaller in the frame
  const s = id === 'cutter' || id === 'rifle' || id === 'shotgun' ? .56 : .66, an = id === 'none' || !id ? [-.2, -.25, -.42] : [.2, -.2, -.5];
  g.scale.setScalar(s); m.base = an.map(v => v * (1 - s));
  return m;
};

// the flashlight on its own at the right edge of the screen: no hand, no arm, just the torch pointing ahead
J.makeFlashVM = () => {
  const g = new THREE.Group();
  J.cyl(.03, .035, .2, 6, J.col(0x585858), 0, 0, 0, g).rotation.x = Math.PI / 2;
  J.cyl(.042, .035, .05, 6, J.col(0x8c8c8c), 0, 0, -.12, g).rotation.x = Math.PI / 2;
  return g;
};

/* ---------- props ---------- */
J.prop = {};
const MP = () => J.worldMat('panel');
J.prop.locker = (parent) => {
  const g = new THREE.Group(); parent.add(g);
  const body = J.col(0x6c7478, { spec: 0x333333, shin: 12 }), door = J.col(0x5f676b, { spec: 0x444444, shin: 16 }), dk = J.col(0x22262a);
  J.box(.8, 2.0, .6, body, 0, 1.08, 0, g); J.box(.82, .04, .62, dk, 0, 2.1, 0, g);
  for (const x of [-.36, .36]) for (const z of [-.26, .26]) J.box(.05, .08, .05, dk, x, .04, z, g);
  for (const s of [-1, 1]) {
    J.box(.37, 1.92, .02, door, s * .19, 1.08, .31, g);
    for (let i = 0; i < 4; i++) J.box(.22, .018, .02, dk, s * .19, 1.82 - i * .05, .325, g);
    J.box(.025, .16, .035, J.col(0xb8b4a8), s * .04, 1.1, .33, g);
    J.box(.14, .05, .01, J.col(0xe8e2d0), s * .19, 1.5, .322, g);
  }
  J.box(.01, 1.92, .02, dk, 0, 1.08, .315, g);
  return g;
};
J.prop.crate = (parent, w = 1.1, h = .9, d = 1.1, tex = 'crate') => {
  const g = new THREE.Group(); parent.add(g);
  const m = new THREE.Mesh(new THREE.BoxGeometry(w - .04, h - .02, d - .04), J.M('crate' + tex, { tex })); m.position.y = h / 2; g.add(m);
  const fr = J.col(tex === 'rust' ? 0x3a2418 : 0x2e3424);
  for (const sx of [-1, 1]) for (const sz of [-1, 1]) J.box(.07, h, .07, fr, sx * (w / 2 - .03), h / 2, sz * (d / 2 - .03), g);
  for (const y of [.035, h - .035]) { J.box(w, .07, .07, fr, 0, y, d / 2 - .03, g); J.box(w, .07, .07, fr, 0, y, -d / 2 + .03, g); J.box(.07, .07, d, fr, w / 2 - .03, y, 0, g); J.box(.07, .07, d, fr, -w / 2 + .03, y, 0, g); }
  return g;
};
J.prop.console = (parent, red) => {
  const g = new THREE.Group(); parent.add(g);
  const body = J.col(0x4c5256, { spec: 0x222222, shin: 10 }), dk = J.col(0x24282c);
  J.box(1.4, .85, .6, body, 0, .425, 0, g); J.box(1.42, .06, .62, dk, 0, .03, 0, g);
  for (const s of [-1, 1]) J.box(.05, .95, .62, dk, s * .7, .5, 0, g);
  // the sloped key deck sits on the body: low edge toward the operator, a riser behind it
  J.box(1.36, .12, .16, body, 0, .91, -.2, g);
  const kb = new THREE.Group(); kb.position.set(0, .85, .06); kb.rotation.x = .3; g.add(kb);
  J.box(1.36, .05, .46, J.col(0x30343a), 0, .025, 0, kb);
  for (let r = 0; r < 2; r++) for (let i = 0; i < 9; i++) J.box(.09, .025, .06, J.col(0x9a9c9e), -.56 + i * .14, .06, .1 - r * .1, kb);
  for (let i = 0; i < 6; i++) J.box(.05, .03, .05, J.col([0xd03020, 0x30c040, 0xe0c030][i % 3], { emissive: [0x701010, 0x107010, 0x706010][i % 3] }), -.5 + i * .2, .065, -.14, kb);
  // the screen on its bezel and stand
  J.box(.08, .3, .08, dk, 0, 1.12, -.22, g);
  J.box(1.06, .66, .07, dk, 0, 1.42, -.23, g);
  const s = new THREE.Mesh(new THREE.PlaneGeometry(.94, .54), J.M(red ? 'scrR' : 'scr', { basic: true, po: true, tex: red ? 'screenR' : 'screen' })); s.position.set(0, 1.42, -.19); g.add(s);
  J.box(.06, .03, .01, J.M('scrLed', { basic: true, color: red ? 0xff4030 : 0x40ff70 }), .44, 1.13, -.19, g);
  g.userData.screen = s; g.userData.settle = 'console';
  return g;
};
J.prop.bunk = (parent) => {
  const g = new THREE.Group(); parent.add(g);
  const fr = J.col(0x55595c, { spec: 0x333333, shin: 14 }), blank = J.col(0x40506a), sheet = J.col(0xd0ccc0);
  for (const [x, z] of [[-.95, -.4], [.95, -.4], [-.95, .4], [.95, .4]]) J.box(.06, 2.05, .06, fr, x, 1.02, z, g);
  for (const y of [.45, 1.45]) {
    J.box(2, .08, .9, fr, 0, y, 0, g); J.box(1.92, .12, .84, sheet, 0, y + .1, 0, g);
    J.box(1.45, .06, .86, blank, .22, y + .19, 0, g); J.box(.12, .1, .86, blank, -.5, y + .2, 0, g);
    J.box(.42, .1, .58, sheet, -.72, y + .22, 0, g);
  }
  J.box(2, .05, .05, fr, 0, 1.75, .44, g); J.box(2, .05, .05, fr, 0, 1.75, -.44, g);
  for (let i = 0; i < 4; i++) J.box(.05, .03, .26, fr, .95, .3 + i * .38, .3, g);
  return g;
};
J.prop.table = (parent, w = 1.6, d = .9) => {
  const g = new THREE.Group(); parent.add(g);
  J.box(w, .05, d, J.col(0x8a8e90, { spec: 0x444444, shin: 20 }), 0, .765, 0, g);
  J.box(w + .02, .04, d + .02, J.col(0x44484a), 0, .73, 0, g);
  for (const [x, z] of [[-1, -1], [1, -1], [-1, 1], [1, 1]]) J.box(.05, .72, .05, J.col(0x44484a), x * (w / 2 - .08), .36, z * (d / 2 - .08), g);
  J.box(w - .16, .04, .04, J.col(0x44484a), 0, .15, 0, g);
  for (const sx of [-1, 1]) J.box(.04, .04, d - .16, J.col(0x44484a), sx * (w / 2 - .08), .15, 0, g);   // end rails: the long bar meets the legs instead of floating
  return g;
};
J.prop.chair = (parent) => {
  const g = new THREE.Group(); parent.add(g);
  const seat = J.col(0x2c3a52), fr = J.col(0x3a3e42);
  J.box(.46, .06, .44, seat, 0, .46, 0, g); J.box(.44, .46, .05, seat, 0, .76, -.2, g);
  J.box(.48, .04, .04, fr, 0, .99, -.2, g);
  for (const [x, z] of [[-.19, -.18], [.19, -.18], [-.19, .18], [.19, .18]]) J.box(.035, .44, .035, fr, x, .22, z, g);
  for (const x of [-.21, .21]) J.box(.03, .5, .03, fr, x, .72, -.22, g);
  return g;
};
J.prop.barrel = (parent, c = 0x2f5a8a) => {
  const g = new THREE.Group(); parent.add(g);
  J.cyl(.32, .32, .95, 14, J.col(c, { spec: 0x333333, shin: 14 }), 0, .475, 0, g);
  for (const y of [.12, .48, .84]) J.cyl(.335, .335, .045, 14, J.col(0x222222), 0, y, 0, g);
  J.cyl(.3, .3, .02, 14, J.col(0x1a1a1a), 0, .955, 0, g); J.cyl(.05, .05, .03, 8, J.col(0x888888), .15, .97, .05, g);
  const lb = J.box(.26, .18, .01, J.M('hzB', { tex: 'hazard' }), 0, .62, .325, g);
  return g;
};J.prop.plants = (parent) => {
  const g = new THREE.Group(); parent.add(g);
  for (const y of [.4, 1.1, 1.8]) {
    J.box(2, .08, .7, J.col(0x5a5e60), 0, y, 0, g);
    J.box(1.9, .1, .6, J.col(0x3a2a1c), 0, y + .08, 0, g);
    for (let i = 0; i < 5; i++) { const p = J.box(.22, .25 + Math.random() * .15, .22, J.M('leaf', { tex: 'leaf' }), -.8 + i * .4, y + .25, 0, g); p.rotation.y = Math.random(); }
    J.box(1.9, .03, .1, J.M('grow', { basic: true, color: 0xd070ff }), 0, y + .62, 0, g);
  }
  return g;
};
J.prop.pipe = (parent, len, r = .08, c = 0x6a6e70) => { const m = J.cyl(r, r, len, 6, J.col(c), 0, 0, 0, parent); return m; };
J.prop.fusebox = (parent) => {
  const g = new THREE.Group(); parent.add(g);
  J.box(1.1, 1.2, .25, J.col(0x5a6066), 0, 1.4, 0, g);
  J.box(1.0, .2, .02, J.M('hz', { tex: 'hazard' }), 0, 2.08, .145, g);
  g.userData.slots = [];
  for (let i = 0; i < 3; i++) { const s = J.box(.18, .4, .06, J.col(0x1a1a1a), -.32 + i * .32, 1.35, .14, g); g.userData.slots.push(s); }
  return g;
};
J.prop.lightPanel = (parent, color = 0xfff2d8) => { const m = J.box(1.2, .06, .4, J.M('lp' + color, { basic: true, color }), 0, 0, 0, parent); return m; };
J.prop.door = (parent, w = 2.5, h = 3.2, color = 0x6f767b) => {
  const g = new THREE.Group(); parent.add(g);
  const mat = J.M('doorTex', { tex: 'door', spec: 0x333333, shin: 20 }), hz = J.M('hz', { tex: 'hazard' }), fr = J.col(0x24282c, { spec: 0x444444, shin: 20 });
  const l = new THREE.Group(), r = new THREE.Group(); g.add(l, r);
  J.box(w / 2 - .12, h - .1, .16, mat, -w / 4 + .06, h / 2, 0, l); J.box(w / 2 - .12, h - .1, .16, mat, w / 4 - .06, h / 2, 0, r);
  J.box(.06, h - .1, .18, hz, -.03, h / 2, 0, l); J.box(.06, h - .1, .18, hz, .03, h / 2, 0, r);
  // the frame stays put while the leaves slide
  for (const s of [-1, 1]) J.box(.16, h, .34, fr, s * (w / 2 - .08), h / 2, 0, g);
  J.box(w, .18, .34, fr, 0, h - .09, 0, g); J.box(w - .3, .08, .36, hz, 0, h - .22, 0, g);
  J.box(w - .2, .05, .3, fr, 0, .025, 0, g);
  const light = J.box(.2, .12, .24, J.M('dl', { basic: true, color: 0x40ff60 }), 0, h - .3, 0, g); light.position.z = .0;
  g.userData.l = l; g.userData.r = r; g.userData.light = light;
  return g;
};
J.prop.tape = (parent) => { const g = new THREE.Group(); parent.add(g); g.userData.settle = 'down'; J.box(.22, .04, .14, J.col(0x1a1a1a), 0, .02, 0, g); J.box(.16, .041, .06, J.col(0xe9e1cc), 0, .025, -.01, g); return g; };
J.prop.goldKey = (parent) => {
  const g = new THREE.Group(); parent.add(g);
  const gm = J.M('gk', { color: 0xf0c040, emissive: 0x806010, spec: 0xffffff, shin: 60 });
  const r = new THREE.Mesh(new THREE.TorusGeometry(.12, .035, 4, 8), gm); r.position.y = .25; g.add(r);
  J.box(.035, .3, .035, gm, 0, -.0, 0, g); J.box(.1, .04, .035, gm, .05, -.12, 0, g); J.box(.07, .04, .035, gm, .035, -.05, 0, g);
  g.position.y = .9;
  return g;
};
J.prop.pickupModel = (kind, parent) => {
  const g = new THREE.Group(); parent.add(g);
  if (kind === 'med') { J.box(.4, .26, .3, J.col(0xe8e4da), 0, .13, 0, g); J.box(.2, .06, .02, J.col(0xc02020), 0, .15, .16, g); J.box(.06, .18, .02, J.col(0xc02020), 0, .15, .16, g); }
  else if (kind === 'bat') { J.cyl(.06, .06, .2, 6, J.col(0xe0b830), 0, .1, 0, g); J.cyl(.03, .03, .03, 6, J.col(0x999999), 0, .215, 0, g); }
  else if (kind === 'o2') { J.cyl(.12, .12, .6, 7, J.col(0x3a8ad0), 0, .3, 0, g); J.cyl(.05, .05, .1, 6, J.col(0xaaaaaa), 0, .65, 0, g); }
  else if (kind === 'fuse' || kind === 'part') { J.cyl(.07, .07, .28, 6, J.M('fz', { color: 0x88ccff, emissive: 0x204060, op: .85 }), 0, .14, 0, g); J.cyl(.075, .075, .05, 6, J.col(0xbbaa66), 0, .02, 0, g); J.cyl(.075, .075, .05, 6, J.col(0xbbaa66), 0, .27, 0, g); }
  else if (kind === 'tape') { J.prop.tape(g); }
  else if (kind === 'weapon') { J.box(.8, .2, .3, J.col(0x3a4a34), 0, .1, 0, g); J.box(.7, .05, .25, J.col(0xd4a41e), 0, .22, 0, g); }
  else { J.box(.36, .22, .24, J.col(0x4a5a3a), 0, .11, 0, g); J.box(.3, .04, .25, J.col(0xd4a41e), 0, .2, 0, g); }
  return g;
};

/* ---------- sky / space ---------- */
J.makeStars = (n = 1400, r = 700) => {
  const p = new Float32Array(n * 3);
  for (let i = 0; i < n; i++) { const u = Math.random() * 2 - 1, a = Math.random() * Math.PI * 2, s = Math.sqrt(1 - u * u); p[i * 3] = Math.cos(a) * s * r; p[i * 3 + 1] = u * r; p[i * 3 + 2] = Math.sin(a) * s * r; }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.BufferAttribute(p, 3));
  return new THREE.Points(g, new THREE.PointsMaterial({ color: 0xffffff, size: 1.5, sizeAttenuation: false, fog: false }));
};
// Jupiter: a painted 1024x512 cloud map (zones and belts bent by turbulence, festoons, white ovals, the Great Red Spot),
// drawn with limb darkening and a thin warm haze at the edge. Every scene that shows the planet uses this one model.
J.jupTexHD = () => {
  if (J._tex.jupHD) return J._tex.jupHD;
  const W = 1024, H = 512, c = document.createElement('canvas'); c.width = W; c.height = H;
  const x = c.getContext('2d'), img = x.createImageData(W, H), d = img.data, r = J.seed(1610);
  // latitude profile, north (0) to south (1): [edge, r, g, b]
  const prof = [[0, 150, 140, 128], [.08, 172, 160, 140], [.16, 200, 182, 156], [.22, 178, 140, 108], [.27, 222, 208, 184], [.31, 190, 150, 112],
    [.36, 232, 222, 200], [.40, 172, 108, 64], [.455, 152, 92, 54], [.48, 236, 226, 206], [.52, 240, 232, 214], [.555, 176, 120, 80],
    [.6, 158, 104, 66], [.635, 230, 216, 192], [.68, 196, 158, 120], [.72, 224, 210, 186], [.78, 186, 156, 124], [.86, 196, 180, 156], [.93, 160, 148, 132], [1, 140, 132, 120]];
  const col = (v) => { v = Math.min(.9999, Math.max(0, v)); let i = 0; while (prof[i + 1][0] < v) i++; const a = prof[i], b = prof[i + 1], f = (v - a[0]) / (b[0] - a[0]), e = f * f * (3 - 2 * f); return [a[1] + (b[1] - a[1]) * e, a[2] + (b[2] - a[2]) * e, a[3] + (b[3] - a[3]) * e]; };
  // value noise that wraps around in x
  const N = 64, g = new Float32Array(N * N); for (let i = 0; i < g.length; i++) g[i] = r();
  const vn = (u, v) => { const X = Math.floor(u), Y = Math.floor(v), fx = u - X, fy = v - Y, sx = fx * fx * (3 - 2 * fx), sy = fy * fy * (3 - 2 * fy);
    const at = (i, j) => g[((j % N + N) % N) * N + ((i % N + N) % N)]; const a = at(X, Y), b = at(X + 1, Y), cc = at(X, Y + 1), dd = at(X + 1, Y + 1);
    return a + (b - a) * sx + (cc - a) * sy + (a - b - cc + dd) * sx * sy; };
  const fbm = (u, v) => vn(u, v) * .5 + vn(u * 2, v * 2) * .25 + vn(u * 4, v * 4) * .125 + vn(u * 8, v * 8) * .0625;
  const spot = { u: .63, v: .615, a: .085, b: .046 };
  for (let y = 0; y < H; y++) {
    const v = y / H, shear = Math.sin(v * 46) * .5;   // neighbouring bands drift in opposite directions
    for (let xx = 0; xx < W; xx++) {
      const u = xx / W, nu = u * 24 + shear * 3;
      // two layers of domain-warped noise bend the band edges
      const w1 = fbm(nu, v * 14), w2 = fbm(u * 56 + w1 * 4, v * 34 + shear);
      let dv = (w1 - .47) * .03 + (w2 - .5) * .012;
      // the spot's swirl drags the bands around it
      const du = (u - spot.u) / spot.a, dw = (v - spot.v) / spot.b, rr = du * du + dw * dw;
      if (rr < 5) { const k = Math.exp(-rr * .9); dv += Math.sin(Math.atan2(dw, du) * 2) * .01 * k; }
      let [R, G, B] = col(v + dv);
      const fine = (fbm(u * 140 + w2 * 6 + shear * 9, v * 70) - .5) * 46 + (fbm(u * 320 + w1 * 9, v * 160) - .5) * 18; R += fine; G += fine * .9; B += fine * .78;
      // festoons: blue-grey plumes trailing south-west off the northern equatorial belt, irregularly spaced
      if (v > .455 && v < .51) { const seed = fbm(u * 9, 3.7); if (seed > .52) { const lane = Math.abs(((u * 9 * 2 + (v - .455) * 18) % 1) - .5); const fe = Math.max(0, 1 - lane * 7) * (1 - (v - .455) / .055) * (seed - .52) * 6; R -= fe * 52; G -= fe * 38; B -= fe * 10; } }
      // dark brown barges inside the belts
      for (const [bu, bv] of [[.12, .43], [.37, .44], [.8, .435], [.55, .585], [.9, .59]]) { const q = ((u - bu) / .022) ** 2 + ((v - bv) / .006) ** 2; if (q < 1) { const k = (1 - q) * .55; R -= R * k * .45; G -= G * k * .55; B -= B * k * .6; } }
      // the Great Red Spot: a pale ring (the hollow), a deep salmon oval with a spiral inside
      if (rr < 2.2) {
        const rad = Math.sqrt(rr), hollow = Math.exp(-((rad - 1.15) ** 2) * 30) * .6;
        R += (246 - R) * hollow; G += (236 - G) * hollow; B += (220 - B) * hollow;
        if (rad < 1) { const k = Math.min(1, (1 - rad) * 3), sp = Math.sin(Math.atan2(dw, du) * 2 + rad * 9) * .5 + .5, sR = 200 + sp * 22 - rad * 10, sG = 66 + sp * 20, sB = 44 + sp * 12; R += (sR - R) * k; G += (sG - G) * k; B += (sB - B) * k; }
      }
      const o = (y * W + xx) * 4; d[o] = R; d[o + 1] = G; d[o + 2] = B; d[o + 3] = 255;
    }
  }
  x.putImageData(img, 0, 0);
  // a few white ovals in the southern temperate belt
  for (let i = 0; i < 6; i++) { const ox = (.1 + i * .15 + r() * .05) * W, oy = (.69 + r() * .02) * H, gr = x.createRadialGradient(ox, oy, 1, ox, oy, 10); gr.addColorStop(0, 'rgba(250,246,236,.9)'); gr.addColorStop(1, 'rgba(250,246,236,0)'); x.fillStyle = gr; x.beginPath(); x.ellipse(ox, oy, 12, 6, 0, 0, 7); x.fill(); }
  const t = new THREE.CanvasTexture(c);
  t.magFilter = THREE.LinearFilter; t.minFilter = THREE.LinearMipmapLinearFilter; t.generateMipmaps = true;
  t.wrapS = THREE.RepeatWrapping; t.wrapT = THREE.ClampToEdgeWrapping; t.anisotropy = 4;
  return (J._tex.jupHD = t);
};
J.makeJupiter = (r = 120) => {
  const g = new THREE.Group();
  // limb darkening: the disc dims toward its edge as a gas giant does
  const mat = new THREE.ShaderMaterial({
    uniforms: { map: { value: J.jupTexHD() } }, fog: false,
    vertexShader: 'varying vec2 vUv;varying vec3 vN;varying vec3 vV;void main(){vUv=uv;vec4 mv=modelViewMatrix*vec4(position,1.);vN=normalize(normalMatrix*normal);vV=normalize(-mv.xyz);gl_Position=projectionMatrix*mv;}',
    fragmentShader: 'uniform sampler2D map;varying vec2 vUv;varying vec3 vN;varying vec3 vV;void main(){float mu=clamp(dot(normalize(vN),normalize(vV)),0.,1.);vec3 c=texture2D(map,vUv).rgb;c*=.3+.7*pow(mu,.55);c=mix(c,vec3(.95,.78,.6),pow(1.-mu,5.)*.35);gl_FragColor=vec4(c,1.);}'
  });
  const m = new THREE.Mesh(new THREE.SphereGeometry(r, 64, 40), mat);
  m.rotation.z = .05; g.add(m);
  // the haze just outside the limb
  const h = new THREE.Mesh(new THREE.SphereGeometry(r * 1.045, 48, 32), new THREE.ShaderMaterial({
    transparent: true, depthWrite: false, side: THREE.BackSide, fog: false, blending: THREE.AdditiveBlending,
    vertexShader: 'varying vec3 vN;varying vec3 vV;void main(){vec4 mv=modelViewMatrix*vec4(position,1.);vN=normalize(normalMatrix*normal);vV=normalize(-mv.xyz);gl_Position=projectionMatrix*mv;}',
    fragmentShader: 'varying vec3 vN;varying vec3 vV;void main(){float mu=abs(dot(normalize(vN),normalize(vV)));float a=smoothstep(.0,.3,mu)*(1.-smoothstep(.3,.6,mu)*.6);gl_FragColor=vec4(vec3(.9,.7,.5)*a*.55,1.);}'
  }));
  g.add(h); g.userData.planet = m;
  return g;
};
// turn a Jupiter so its Great Red Spot faces a point (the spot is painted at u .63, v .615 of the map)
J.faceSpot = (jup, eye) => {
  const ph = .63 * Math.PI * 2, th = .615 * Math.PI, dx = -Math.cos(ph) * Math.sin(th), dz = Math.sin(ph) * Math.sin(th);
  const p = jup.position, n = new THREE.Vector3().subVectors(eye, p);
  jup.rotation.y = Math.atan2(n.x, n.z) - Math.atan2(dx, dz);
};
J.makeEuropa = (r = 30) => new THREE.Mesh(new THREE.SphereGeometry(r, r > 50 ? 72 : 44, r > 50 ? 48 : 30), J.europaMat());
// Earth: oceans, rough continents, ice caps, a separate cloud shell and a thin blue atmosphere rim
J.earthTex = () => {
  if (J._tex.earth) return J._tex.earth;
  const W = 512, H = 256, c = document.createElement('canvas'); c.width = W; c.height = H; const x = c.getContext('2d'), r = J.seed(2012);
  const gr = x.createLinearGradient(0, 0, 0, H); gr.addColorStop(0, '#1a3f78'); gr.addColorStop(.5, '#1f5296'); gr.addColorStop(1, '#1a3f78'); x.fillStyle = gr; x.fillRect(0, 0, W, H);
  const P = (lon, lat) => [(lon + 180) / 360 * W, (90 - lat) / 180 * H];
  const land = [
    [[-165, 65], [-140, 70], [-95, 72], [-75, 62], [-60, 50], [-70, 43], [-80, 32], [-81, 25], [-97, 18], [-88, 15], [-80, 8], [-105, 22], [-118, 33], [-125, 48], [-150, 58]],
    [[-55, 82], [-25, 82], [-20, 70], [-45, 60], [-55, 70]],
    [[-80, 10], [-60, 10], [-35, -6], [-40, -22], [-58, -38], [-68, -55], [-75, -45], [-72, -18], [-81, -3]],
    [[-17, 21], [-6, 35], [10, 37], [32, 31], [43, 12], [51, 11], [40, -15], [32, -28], [20, -35], [12, -18], [9, 4], [-8, 5], [-17, 14]],
    [[-10, 36], [-9, 44], [-4, 48], [5, 52], [9, 58], [5, 62], [15, 70], [30, 71], [40, 66], [40, 45], [28, 41], [15, 38], [0, 40]],
    [[40, 45], [40, 66], [60, 70], [100, 77], [140, 72], [180, 68], [160, 60], [140, 50], [130, 38], [121, 25], [108, 12], [100, 3], [95, 16], [80, 8], [72, 20], [58, 25], [50, 30], [43, 13], [35, 31]],
    [[113, -22], [122, -14], [132, -11], [142, -11], [153, -25], [150, -37], [140, -38], [130, -32], [115, -34]],
    [[95, 5], [105, -6], [120, -8], [140, -4], [130, 2], [110, 3]], [[44, -14], [50, -16], [48, -25], [44, -22]], [[130, 32], [140, 36], [142, 44], [136, 38]]
  ];
  for (const poly of land) {
    x.beginPath(); poly.forEach(([lo, la], i) => { const [px, py] = P(lo, la); i ? x.lineTo(px, py) : x.moveTo(px, py); }); x.closePath();
    x.fillStyle = '#3c6a32'; x.fill(); x.strokeStyle = '#5a7a3a'; x.lineWidth = 2; x.stroke();
  }
  // deserts and mountains as soft patches
  for (const [lo, la, s, col] of [[10, 22, 30, '#b8a06a'], [25, 24, 22, '#c0a46e'], [45, 24, 16, '#b09a68'], [130, -25, 22, '#b88a58'], [-110, 35, 10, '#9a8a5a'], [90, 40, 20, '#8a8460'], [-68, -22, 8, '#8a7a5a']]) {
    const [px, py] = P(lo, la), g2 = x.createRadialGradient(px, py, 1, px, py, s); g2.addColorStop(0, col); g2.addColorStop(1, 'rgba(0,0,0,0)'); x.fillStyle = g2; x.fillRect(px - s, py - s, s * 2, s * 2);
  }
  x.fillStyle = '#eef4f8'; x.fillRect(0, 0, W, H * .06); x.fillRect(0, H * .9, W, H * .1);
  return (J._tex.earth = J.smoothTex(c));
};
J.cloudTex = () => {
  if (J._tex.cloud) return J._tex.cloud;
  const W = 512, H = 256, c = document.createElement('canvas'); c.width = W; c.height = H; const x = c.getContext('2d'), r = J.seed(77);
  for (let i = 0; i < 260; i++) {
    const cx = r() * W, cy = H * (.12 + r() * .76), w = 6 + r() * 34, h = 3 + r() * 9, g2 = x.createRadialGradient(cx, cy, 1, cx, cy, w);
    g2.addColorStop(0, `rgba(255,255,255,${.5 + r() * .4})`); g2.addColorStop(1, 'rgba(255,255,255,0)'); x.fillStyle = g2;
    x.save(); x.translate(cx, cy); x.scale(1, h / w); x.beginPath(); x.arc(0, 0, w, 0, 7); x.fill(); x.restore();
  }
  return (J._tex.cloud = J.smoothTex(c));
};
J.makeEarth = (r = 30) => {
  const g = new THREE.Group();
  const m = new THREE.Mesh(new THREE.SphereGeometry(r, 32, 20), new THREE.MeshBasicMaterial({ map: J.earthTex(), fog: false })); g.add(m);
  const cl = new THREE.Mesh(new THREE.SphereGeometry(r * 1.012, 32, 20), new THREE.MeshBasicMaterial({ map: J.cloudTex(), transparent: true, depthWrite: false, fog: false })); g.add(cl);
  const at = new THREE.Mesh(new THREE.SphereGeometry(r * 1.06, 32, 20), new THREE.MeshBasicMaterial({ color: 0x6ab0ff, transparent: true, opacity: .28, side: THREE.BackSide, depthWrite: false, fog: false })); g.add(at);
  m.rotation.y = cl.rotation.y = -1.9 + Math.PI + .7;   // the Pacific faces the camera
  g.userData.clouds = cl; g.userData.planet = m;
  return g;
};

// the Odyssey 9 ship exterior (menu, launch, EVA views)
// solar cells: dark blue cells in a silver grid
J.solarTex = () => {
  if (J._tex.solar) return J._tex.solar;
  const c = document.createElement('canvas'); c.width = 128; c.height = 64; const x = c.getContext('2d');
  x.fillStyle = '#9aa0a8'; x.fillRect(0, 0, 128, 64);
  for (let i = 0; i < 16; i++) for (let j = 0; j < 8; j++) { const v = 34 + ((i * 7 + j * 3) % 5) * 4; x.fillStyle = `rgb(${v - 12},${v},${v + 52})`; x.fillRect(i * 8 + 1, j * 8 + 1, 6, 6); }
  return (J._tex.solar = J.canvasTex(c));
};
J.makeShip = () => {
  const g = new THREE.Group();
  const hull = J.M('hullM', { tex: 'hull' }), pnl = J.M('shipPnl', { tex: 'panel' }), dark = J.col(0x2a2c30), grey = J.col(0x80848a), white = J.col(0xe4e2da);
  const gold = J.col(0xc89a3a, { spec: 0xffdd88, shin: 40 }), red = J.col(0xa83a22), glass = J.col(0x18222e, { spec: 0x9ab8ff, shin: 90 });
  const lit = J.M('shipWin', { basic: true, color: 0xffe2a8 }), solar = new THREE.MeshPhongMaterial({ map: J.solarTex(), specular: 0x8899ff, shininess: 60, side: THREE.DoubleSide });
  const cz = (r1, r2, len, seg, m, z, x = 0, y = 0) => { const c = J.cyl(r1, r2, len, seg, m, x, y, z, g); c.rotation.x = Math.PI / 2; return c; };
  // the spine: an open truss from the habitat back to the engines
  for (const [x, y] of [[-.55, -.55], [.55, -.55], [-.55, .55], [.55, .55]]) J.box(.1, .1, 16, grey, x, y, -6, g);
  for (let z = -13.5; z <= 1.5; z += 1.5) { J.box(1.2, .08, .08, grey, 0, .55, z, g); J.box(1.2, .08, .08, grey, 0, -.55, z, g); J.box(.08, 1.2, .08, grey, .55, 0, z, g); J.box(.08, 1.2, .08, grey, -.55, 0, z, g); const d = J.box(.06, 1.6, .06, grey, .55, 0, z + .75, g); d.rotation.x = .8; }
  // command module and nose, with a band of cockpit glass
  cz(1.25, 1.9, 2.8, 16, hull, 11.3); cz(.45, 1.25, 1.3, 16, hull, 13.35); cz(.12, .45, .5, 10, dark, 14.25);
  for (let i = 0; i < 7; i++) { const a = -1.2 + i * .4, w = J.box(.55, .32, .06, glass, Math.sin(a) * 1.62, Math.cos(a) * 1.62, 11.6, g); w.rotation.z = -a; w.rotation.x = -.3; }
  // the habitat: the long body, window rows, dark rings and the red stripe
  cz(1.9, 1.9, .5, 16, dark, 9.7); cz(2.35, 2.35, 7.6, 18, hull, 5.6); cz(2.4, 2.4, .35, 18, dark, 9.2); cz(2.4, 2.4, .35, 18, dark, 2.0); cz(2.38, 2.38, .3, 18, red, 8.3);
  for (const s of [-1, 1]) for (let i = 0; i < 9; i++) { const w = J.box(.06, .26, .42, lit, s * 2.36, .55, 3 + i * .72, g); const w2 = J.box(.06, .26, .42, lit, s * 2.36, -.25, 3.36 + i * .72, g); if (i % 3 === 1) { w.visible = false; } }
  for (const s of [-1, 1]) { const lb = new THREE.Mesh(new THREE.PlaneGeometry(3.6, .6), J.M('o9lbl', { basic: true, tex: J.textTex('ODYSSEY 9', 128, 22, '#e4e2da', '#1a1a1a', 'bold 18px monospace') })); lb.position.set(s * 2.37, 1.35, 5.6); lb.rotation.y = s * Math.PI / 2; g.add(lb); }
  // the node with the three escape pods
  cz(1.6, 1.6, 1.6, 14, pnl, 1.0);
  for (let i = 0; i < 3; i++) { const a = i * Math.PI * 2 / 3 + .5, p = new THREE.Group(); p.position.set(Math.cos(a) * 1.9, Math.sin(a) * 1.9, 1.0); p.rotation.z = a - Math.PI / 2; g.add(p); J.cyl(.55, .7, .9, 12, white, 0, .5, 0, p); J.cyl(.2, .55, .45, 12, white, 0, 1.17, 0, p); J.cyl(.72, .72, .08, 12, gold, 0, .05, 0, p); }
  // radiators: white fins on both sides of the truss
  for (const s of [-1, 1]) { J.box(3.6, .05, 4.2, white, s * 2.45, 0, -3.2, g); J.box(.6, .06, .06, grey, s * .9, 0, -3.2, g); for (let k = 0; k < 6; k++) J.box(3.6, .055, .04, grey, s * 2.45, 0, -5.1 + k * .76, g); }
  // the solar wings: a boom, two panels a side, gold edges
  J.box(26, .14, .14, grey, 0, 0, -7.4, g);
  for (const s of [-1, 1]) for (let i = 0; i < 2; i++) { const x = s * (4.6 + i * 5.6); J.box(5.2, .04, 3.0, solar, x, 0, -7.4, g); J.box(5.3, .07, .08, gold, x, 0, -5.9, g); J.box(5.3, .07, .08, gold, x, 0, -8.9, g); }
  // propellant tanks in gold foil, the engine block and its bell
  for (const [x, y] of [[1.25, 1.25], [-1.25, 1.25], [1.25, -1.25], [-1.25, -1.25]]) J.sph(1.05, 12, 9, gold, x, y, -10.6, g);
  cz(1.9, 1.9, 2.2, 16, hull, -12.6); cz(2.0, 2.0, .25, 16, dark, -11.5);
  cz(.7, 1.9, 2.3, 16, dark, -14.85);
  const glow = new THREE.Mesh(new THREE.CircleGeometry(1.5, 16), new THREE.MeshBasicMaterial({ color: 0xff9a40, transparent: true, opacity: .35, fog: false })); glow.position.set(0, 0, -15.9); glow.rotation.y = Math.PI; g.add(glow);
  // the high-gain dish on its mast above the habitat
  J.cyl(.08, .08, 2.2, 6, grey, 0, 3.4, 4.2, g);
  const dish = J.cyl(1.7, .25, .55, 16, white, 0, 4.6, 4.2, g); dish.rotation.x = -.7; J.cyl(.03, .03, .9, 4, grey, 0, 4.95, 4.55, g).rotation.x = -.7;
  // navigation lights
  J.sph(.16, 6, 4, J.M('navR', { basic: true, color: 0xff3020 }), -13.1, 0, -7.4, g); J.sph(.16, 6, 4, J.M('navG', { basic: true, color: 0x30ff60 }), 13.1, 0, -7.4, g); J.sph(.12, 6, 4, J.M('navW', { basic: true, color: 0xffffff }), 0, 2.45, 9.7, g);
  return g;
};
// Saturn-style launch rocket for tape 1
J.makeRocket = () => {
  const g = new THREE.Group(), w = J.M('rkt', { tex: 'white', flat: false }), blk = J.col(0x1e1e1e), org = J.col(0xc4692a);
  // bands sit a little proud of the hull: at the same radius they z-fought and seemed to crawl over the rocket
  J.cyl(2.6, 2.6, 34, 12, w, 0, 17, 0, g); J.cyl(2.67, 2.67, 2, 12, blk, 0, 10, 0, g); J.cyl(2.67, 2.67, 1, 12, blk, 0, 24, 0, g);
  J.cyl(2, 2.6, 4, 12, w, 0, 36, 0, g); J.cyl(.3, 2, 6, 12, w, 0, 41, 0, g); J.cyl(.08, .3, 4, 6, blk, 0, 46, 0, g);
  for (const s of [-1, 1]) { J.cyl(1.2, 1.2, 26, 8, w, s * 3.8, 14, 0, g); J.cyl(.1, 1.2, 3, 8, w, s * 3.8, 28.5, 0, g); J.cyl(1.3, 1, 1.5, 8, blk, s * 3.8, .75, 0, g); }
  J.cyl(3, 3.5, 2, 12, J.col(0x333333), 0, 1, 0, g);
  // ODYSSEY 9 runs up the hull on a curved strip that follows two of its facets (a flat plane floated off the
  // round hull and flickered against it from the pad); its UVs are turned so the text reads bottom to top
  const lg = new THREE.CylinderGeometry(2.64, 2.64, 10.6, 2, 1, true, -Math.PI / 6, Math.PI / 3), uv = lg.attributes.uv;
  for (let i = 0; i < uv.count; i++) { const u = uv.getX(i), v = uv.getY(i); uv.setXY(i, v, 1 - u); }
  const lbl = new THREE.Mesh(lg, J.M('usa', { basic: true, po: true, tex: J.textTex('ODYSSEY 9', 128, 20, '#ece9e0', '#1a1a1a', 'bold 16px monospace') }));
  lbl.position.set(0, 17.2, 0); g.add(lbl);
  J.cyl(2.7, 2.7, 6, 12, org, 0, 3.5, 0, g);
  return g;
};
J.makeTower = () => {
  const g = new THREE.Group(), r = J.col(0xa83a22, { flat: true }), d = J.col(0x3a3a3a);
  for (const [x, z] of [[-2, -2], [2, -2], [-2, 2], [2, 2]]) J.box(.3, 52, .3, r, x, 26, z, g);
  for (let y = 2; y < 52; y += 4) { J.box(4.3, .25, .25, r, 0, y, -2, g); J.box(4.3, .25, .25, r, 0, y, 2, g); J.box(.25, .25, 4.3, r, -2, y, 0, g); J.box(.25, .25, 4.3, r, 2, y, 0, g); const x1 = J.box(.15, 5.6, .15, r, 0, y + 2, -2, g); x1.rotation.z = .78; const x2 = J.box(.15, 5.6, .15, r, -2, y + 2, 0, g); x2.rotation.x = .78; }
  for (const y of [8, 38]) { J.box(5.6, .2, 1.3, d, 4.4, y, 0, g); }
  return g;
};
J.makeShuttle = () => {
  const g = new THREE.Group(), w = J.M('shw', { tex: 'lander' }), d = J.col(0x2a2c30, { spec: 0x666666, shin: 20 }), m = J.col(0x8a8e92, { spec: 0xcccccc, shin: 40 });
  const gold = J.M('ldFoil', { color: 0xc89a3a, spec: 0xffe6a0, shin: 70, flat: true }), wh = J.col(0xe6e4dc, { spec: 0x888888, shin: 30 }), blk = J.col(0x141416, { spec: 0x444444, shin: 20 });
  const cg = J.M('cockpit', { color: 0x2a4a60, spec: 0xffffff, shin: 90, emissive: 0x0a1a28 });
  const up = new THREE.Vector3(0, 1, 0);
  const strut = (a, b, r, mat) => { const A = new THREE.Vector3(...a), B = new THREE.Vector3(...b), dv = B.clone().sub(A), c = J.cyl(r, r, dv.length(), 6, mat, 0, 0, 0, g); c.position.copy(A).add(B).multiplyScalar(.5); c.quaternion.setFromUnitVectors(up, dv.normalize()); return c; };
  const onHull = (mesh, x, y, z, nx, ny, nz) => { mesh.position.set(x, y, z); mesh.lookAt(x + nx, y + ny, z + nz); g.add(mesh); return mesh; };
  // the cabin: a long pressure hull lying along z, seam rings, a gold-foil descent skirt underneath
  const body = J.cyl(1.75, 1.85, 6, 16, w, 0, 2.2, 0, g); body.rotation.x = Math.PI / 2;
  for (const z of [-2.3, -.75, .85, 2.45]) J.cyl(1.87, 1.87, .07, 16, d, 0, 2.2, z, g).rotation.x = Math.PI / 2;
  const sk = new THREE.Mesh(new THREE.CylinderGeometry(1.9, 1.95, 5.4, 16, 1, true, -1.05, 2.1), gold); sk.position.set(0, 2.2, -.2); sk.rotation.x = Math.PI / 2; g.add(sk);
  J.box(3.2, .35, 4.6, gold, 0, .72, -.3, g); J.box(3.3, .06, 4.7, d, 0, .92, -.3, g);   // descent stage
  // the nose: a cone with a docking ring and four framed cockpit windows
  const n = J.cyl(.55, 1.75, 1.8, 16, w, 0, 2.2, 3.9, g); n.rotation.x = Math.PI / 2;
  const dr = new THREE.Mesh(new THREE.TorusGeometry(.5, .07, 6, 16), d); dr.position.set(0, 2.2, 4.82); g.add(dr);
  const dh = new THREE.Mesh(new THREE.CircleGeometry(.44, 16), blk); dh.position.set(0, 2.2, 4.81); g.add(dh);
  J.box(.3, .02, .02, J.col(0xe8e6de), 0, 2.2, 4.83, g); J.box(.02, .3, .02, J.col(0xe8e6de), 0, 2.2, 4.83, g);   // docking target
  const cs = Math.cos(.588), sn = Math.sin(.588);   // the cone's slope
  for (const a of [-.95, -.32, .32, .95]) {
    const z = 3.45, r = 1.75 - 1.2 * (z - 3) / 1.8, x = Math.sin(a) * r, y = 2.2 + Math.cos(a) * r, nx = Math.sin(a) * cs, ny = Math.cos(a) * cs;
    onHull(J.box(.6, .4, .03, d), x, y, z, nx, ny, sn); onHull(J.box(.5, .3, .04, cg), x + nx * .02, y + ny * .02, z + sn * .02, nx, ny, sn);
  }
  // round portholes along the cabin, lit from inside
  for (const z of [-1.5, .2, 1.8]) for (const s of [-1, 1]) { const ph = J.cyl(.17, .17, .06, 12, J.M('shipPort', { basic: true, color: 0xffd9a0 }), s * 1.83, 2.55, z, g); ph.rotation.z = Math.PI / 2; const fr = new THREE.Mesh(new THREE.TorusGeometry(.19, .035, 4, 12), d); fr.position.set(s * 1.85, 2.55, z); fr.rotation.y = Math.PI / 2; g.add(fr); }
  // the stern: thrust plate, two gimballed main engines, glowing throats
  J.cyl(1.7, 1.7, .12, 16, d, 0, 2.2, -3.05, g).rotation.x = Math.PI / 2;
  for (const s of [-1, 1]) {
    J.box(.4, .4, .3, m, s * .8, 2.2, -3.25, g);
    const e = J.cyl(.3, .72, 1.1, 14, d, s * .8, 2.2, -3.95, g); e.rotation.x = Math.PI / 2;
    const er = new THREE.Mesh(new THREE.TorusGeometry(.72, .03, 4, 14), m); er.position.set(s * .8, 2.2, -4.5); g.add(er);
    const gl = J.cyl(.5, .5, .04, 12, J.M('engGlow', { basic: true, color: 0x302010 }), s * .8, 2.2, -4.45, g); gl.rotation.x = Math.PI / 2;
  }
  // RCS quads: a block with three little nozzles at each shoulder
  for (const [x, y, z] of [[1.25, 3.45, 2.6], [-1.25, 3.45, 2.6], [1.3, 3.4, -2.6], [-1.3, 3.4, -2.6]]) {
    J.box(.22, .22, .22, m, x, y, z, g);
    for (const [dx, dy, dz] of [[Math.sign(x) * .16, 0, 0], [0, .16, 0], [0, 0, Math.sign(z) * .16]]) { const nz = J.cyl(.035, .06, .1, 6, blk, x + dx, y + dy, z + dz, g); if (dx) nz.rotation.z = -Math.sign(dx) * Math.PI / 2; if (dz) nz.rotation.x = Math.sign(dz) * Math.PI / 2; }
  }
  // landing legs: a shock strut from the hull, two side braces, a dished footpad
  for (const [sx, sz] of [[-1, -1], [1, -1], [-1, 1], [1, 1]]) {
    const fx = sx * 1.95, fz = sz * 2.55, top = [sx * 1.45, 1.55, sz * 1.95];
    strut(top, [fx, .32, fz], .07, m);
    strut([sx * 1.45 + (fx - sx * 1.45) * .15, 1.55 - 1.23 * .15, sz * 1.95 + (fz - sz * 1.95) * .15], [sx * 1.45 + (fx - sx * 1.45) * .55, 1.55 - 1.23 * .55, sz * 1.95 + (fz - sz * 1.95) * .55], .11, d);   // the damper
    strut([sx * 1.2, .9, sz * 1.1], [fx, .3, fz], .04, m); strut([sx * .9, .9, sz * 2.4], [fx, .3, fz], .04, m);
    J.cyl(.36, .44, .08, 12, m, fx, .12, fz, g); J.cyl(.2, .36, .1, 12, d, fx, .03, fz, g); J.cyl(.06, .06, .14, 6, d, fx, .25, fz, g);
  }
  // the hatch on the starboard side: a framed door with a window and a handle, a grated ramp with rails
  J.box(1.4, 1.9, .06, J.col(0x1a1c1e), 1.9, 1.75, -.2, g).rotation.y = Math.PI / 2;
  for (const [y, h, z, w2] of [[2.74, .1, -.2, 1.6], [.8, .1, -.2, 1.6]]) J.box(.08, h, w2, wh, 1.92, y, z, g);
  for (const z of [-.98, .58]) J.box(.08, 2.04, .1, wh, 1.92, 1.77, z, g);
  J.box(.03, .3, .3, cg, 1.94, 2.15, -.2, g); J.box(.05, .05, .25, m, 1.95, 1.6, .2, g);
  const ramp = J.box(1.3, .08, 2.2, J.M('grateR', { tex: 'grate' }), 2.4, .55, -.2, g); ramp.rotation.z = .42;
  for (const z of [-1.25, .85]) { strut([1.95, 1.75, z], [2.95, .85, z], .025, m); strut([2.95, .85, z], [2.95, .1, z], .025, m); }
  // top: the high-gain dish on its mast, a whip antenna, the beacon
  J.cyl(.05, .05, .8, 6, m, 0, 4.3, -1.6, g);
  const dish = J.cyl(.5, .08, .18, 14, wh, 0, 4.75, -1.6, g); dish.rotation.x = -.6; J.cyl(.015, .015, .35, 4, m, 0, 4.95, -1.45, g).rotation.x = -.6;
  J.cyl(.012, .012, 1.1, 4, blk, .7, 4.35, -2.4, g);
  J.sph(.08, 6, 4, J.M('navR', { basic: true, color: 0xff3020 }), 0, 4.05, 1.2, g);
  for (const s of [-1, 1]) J.box(.18, .1, .06, J.M('ldLamp', { basic: true, color: 0xfff2d0 }), s * .7, 1.05, 3.35, g);   // landing lights
  const lb = new THREE.Mesh(new THREE.PlaneGeometry(2.6, .4), J.M('lndLbl', { basic: true, po: true, tex: J.textTex('ODYSSEY 9 · L-1', 128, 20, '#d6d4cc', '#1a1a1a', 'bold 14px monospace') })); lb.position.set(-1.83, 2.4, .2); lb.rotation.y = -Math.PI / 2; g.add(lb);
  return g;
};
// Europa Research Station seen from outside: a hub, a ring of modules, a docking arm and solar wings
J.makeStation = () => {
  const g = new THREE.Group(), w = J.M('stw', { tex: 'hull' }), d = J.col(0x2a2c30), lit = J.M('stwin', { basic: true, color: 0xffd8a0 });
  J.cyl(5, 5, 14, 10, w, 0, 0, 0, g).rotation.z = Math.PI / 2;
  const ring = new THREE.Mesh(new THREE.TorusGeometry(16, 1.8, 6, 18), w); ring.rotation.y = Math.PI / 2; g.add(ring);
  for (let i = 0; i < 6; i++) { const a = i / 6 * Math.PI * 2, sp = J.box(1, 14, 1, d, 0, Math.cos(a) * 8, Math.sin(a) * 8, g); sp.rotation.x = -a; }
  for (let i = 0; i < 12; i++) { const a = i / 12 * Math.PI * 2; J.box(.6, .4, .6, lit, 1.85, Math.cos(a) * 16, Math.sin(a) * 16, g); }
  J.cyl(2, 2, 10, 8, w, 12, 0, 0, g).rotation.z = Math.PI / 2;           // docking arm
  J.cyl(2.6, 2.6, .8, 8, d, 17.2, 0, 0, g).rotation.z = Math.PI / 2;     // docking port
  for (const s of [-1, 1]) J.box(2, .2, 30, J.M('solar', { color: 0x1c2a5a, spec: 0x8899ff, shin: 60 }), -4, 0, s * 26, g);
  const lbl = new THREE.Mesh(new THREE.PlaneGeometry(10, 1.6), J.M('stlbl', { basic: true, tex: J.textTex('EUROPA · 238', 128, 20, '#dedcd2', '#1a1a1a', 'bold 15px monospace') }));
  lbl.position.set(0, 5.05, 0); lbl.rotation.x = -Math.PI / 2; g.add(lbl);
  g.userData.port = new THREE.Vector3(17.6, 0, 0);
  return g;
};
// an escape pod on its launch cradle: hull, orange band, round hatch with a porthole, rails into the wall, umbilicals, a status lamp
J.makePod = (n) => {
  const g = new THREE.Group();
  const hull = J.M('podw', { tex: 'hull' }), white = J.col(0xd8d6ce, { spec: 0xffffff, shin: 30 }), dark = J.col(0x2a2d31, { spec: 0x888888, shin: 20 });
  const metal = J.col(0x6a6e72, { spec: 0xcccccc, shin: 50 }), orange = J.col(0xd0602a, { spec: 0x664433, shin: 10 }), hz = J.M('hz', { tex: 'hazard' });
  const RR = 1.25, LL = 3.0, cy = 1.55;
  const body = J.cyl(RR, RR, LL, 16, hull, 0, cy, 0, g); body.rotation.x = Math.PI / 2;
  for (const z of [-LL / 2 + .15, LL / 2 - .12]) { const r = new THREE.Mesh(new THREE.TorusGeometry(RR + .02, .07, 6, 20), dark); r.position.set(0, cy, z); g.add(r); }
  const band = J.cyl(RR + .015, RR + .015, .32, 16, orange, 0, cy, -.25, g); band.rotation.x = Math.PI / 2;
  const dome = J.sph(RR, 16, 8, hull, 0, cy, -LL / 2, g); dome.scale.z = .55;
  const bell = J.cyl(.35, .62, .55, 12, dark, 0, cy, -LL / 2 - .9, g); bell.rotation.x = -Math.PI / 2;
  const cap = J.cyl(RR, RR, .05, 16, white, 0, cy, LL / 2, g); cap.rotation.x = Math.PI / 2;
  const frame = new THREE.Mesh(new THREE.TorusGeometry(.8, .09, 6, 22), metal); frame.position.set(0, cy - .05, LL / 2 + .04); g.add(frame);
  const door = J.cyl(.76, .76, .08, 22, dark, 0, cy - .05, LL / 2 + .04, g); door.rotation.x = Math.PI / 2;
  const win = J.cyl(.21, .21, .1, 14, J.M('podwin', { basic: true, color: 0xffcf80 }), 0, cy + .27, LL / 2 + .07, g); win.rotation.x = Math.PI / 2;
  const wr = new THREE.Mesh(new THREE.TorusGeometry(.23, .03, 4, 14), metal); wr.position.set(0, cy + .27, LL / 2 + .1); g.add(wr);
  const wheel = new THREE.Mesh(new THREE.TorusGeometry(.17, .025, 4, 12), metal); wheel.position.set(0, cy - .32, LL / 2 + .13); g.add(wheel);
  J.box(.36, .025, .025, metal, 0, cy - .32, LL / 2 + .13, g); J.box(.025, .36, .025, metal, 0, cy - .32, LL / 2 + .13, g);
  for (const s of [-1, 1]) J.box(.12, 1.5, .03, hz, s * 1.0, cy - .05, LL / 2 + .05, g);
  for (const z of [-.9, .9]) { J.box(2.3, .24, .36, metal, 0, .2, z, g); for (const s of [-1, 1]) J.box(.24, .82, .36, metal, s * .96, .62, z, g); }
  for (const x of [-.55, .55]) J.box(.12, .1, 4.4, dark, x, .06, -1.2, g);
  for (const x of [-.72, .72]) { const c = J.cyl(.05, .05, 1.7, 6, dark, x, 2.55, -1.75, g); c.rotation.x = .95; }
  g.userData.lamp = J.sph(.09, 8, 6, J.M('podLampR', { basic: true, color: 0xff3020 }), 0, cy + RR + .05, .6, g);
  J.box(1.4, .18, .5, hz, 0, .09, LL / 2 + .5, g);
  if (n) for (const s of [-1, 1]) {
    const lb = new THREE.Mesh(new THREE.PlaneGeometry(.75, .75), J.M('podnum' + n, { basic: true, po: true, tex: J.textTex(String(n), 32, 32, '#d8d6ce', '#1a1a1a', 'bold 26px monospace') }));
    lb.position.set(s * (RR + .012), cy + .32, .55); lb.rotation.y = s * Math.PI / 2; g.add(lb);
  }
  return g;
};
J.makeHangingKeys = (parent, n = 8, spread = 1.2, top = 3.1, rnd = Math.random, low = -1) => {
  // low: the lowest a key may reach (e.g. the top of a bunk frame), so no key dips into furniture below
  const g = new THREE.Group(); parent.add(g);
  const m = J.M('hkey', { color: 0xb89a52, spec: 0xffeeaa, shin: 40 }), str = J.col(0x222222);
  const maxL = Math.max(.06, top - low - .2), hang = []; g.userData.settle = 'hang'; g.userData.hang = hang;
  for (let i = 0; i < n; i++) {
    const x = (rnd() - .5) * spread * 2, z = (rnd() - .5) * spread * 2, len = low >= 0 ? .05 + rnd() * (maxL - .05) : .3 + rnd() * 1.2;
    const s = J.box(.01, len, .01, str, x, top - len / 2, z, g);
    const k = new THREE.Group(); k.position.set(x, top - len - .1, z); g.add(k); hang.push({ s, k, len });
    const r = new THREE.Mesh(new THREE.TorusGeometry(.05, .015, 3, 6), m); r.position.y = .06; k.add(r);
    J.box(.015, .12, .015, m, 0, -.03, 0, k); J.box(.04, .015, .015, m, .02, -.08, 0, k);
    k.rotation.y = rnd() * 6;
  }
  // made after the level was settled (during a scene): fit it once its position is set
  const L = J.G && J.G.L; if (L && L.settled && J.settleHang) setTimeout(() => { if (J.G.L === L) J.settleHang(L, g); }, 0);
  return g;
};
})();
