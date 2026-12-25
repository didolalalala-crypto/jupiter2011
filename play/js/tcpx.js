'use strict';
/* Touch buttons drawn in the game's own pixels: outline, fill and label go on a small canvas whose dots have the size and
   the grid of the 3D picture's (J.rt), scaled up with hard edges and no smoothing. The real label stays in place, unseen. */
(() => {
const J = window.J, layer = document.getElementById('tcl'), skip = document.getElementById('skip');
if (!layer) return;
const btns = [...layer.querySelectorAll('button')]; if (skip) btns.push(skip);
const tmp = document.createElement('canvas'), tc = tmp.getContext('2d', { willReadFrequently: true });
const FONT = (e) => `600 ${e}px Tektur, sans-serif`, wide = (t) => tc.measureText(t).width;
// text as on/off dots
function stamp(g, t, x, y, e, color, w, h) {
  tmp.width = w; tmp.height = h; tc.font = FONT(e); tc.fillStyle = '#fff'; tc.fillText(t, x, y);
  const s = tc.getImageData(0, 0, w, h), d = s.data, on = []; for (let i = 3; i < d.length; i += 4) if (d[i] > 118) on.push(i >> 2);
  g.fillStyle = '#000'; for (const i of on) g.fillRect(i % w + 1, (i / w | 0) + 1, 1, 1);
  g.fillStyle = color; for (const i of on) g.fillRect(i % w, i / w | 0, 1, 1);
}
// our own 5 by 7 capitals for small labels: at this size an outline font breaks up
const SM = {}; for (const a of ('A:01110/10001/10001/11111/10001/10001/10001 B:11110/10001/10001/11110/10001/10001/11110 C:01111/10000/10000/10000/10000/10000/01111 D:11110/10001/10001/10001/10001/10001/11110 E:11111/10000/10000/11110/10000/10000/11111 F:11111/10000/10000/11110/10000/10000/10000 G:01111/10000/10000/10111/10001/10001/01111 H:10001/10001/10001/11111/10001/10001/10001 I:111/010/010/010/010/010/111 J:00111/00001/00001/00001/10001/10001/01110 K:10001/10010/10100/11000/10100/10010/10001 L:10000/10000/10000/10000/10000/10000/11111 M:10001/11011/10101/10101/10001/10001/10001 N:10001/11001/10101/10011/10001/10001/10001 O:01110/10001/10001/10001/10001/10001/01110 P:11110/10001/10001/11110/10000/10000/10000 Q:01110/10001/10001/10001/10101/10010/01101 R:11110/10001/10001/11110/10100/10010/10001 S:01111/10000/10000/01110/00001/00001/11110 T:11111/00100/00100/00100/00100/00100/00100 U:10001/10001/10001/10001/10001/10001/01110 V:10001/10001/10001/10001/10001/01010/00100 W:10001/10001/10001/10101/10101/11011/10001 X:10001/10001/01010/00100/01010/10001/10001 Y:10001/10001/01010/00100/00100/00100/00100 Z:11111/00001/00010/00100/01000/10000/11111 0:01110/10001/10001/10001/10001/10001/01110 1:010/110/010/010/010/010/111 2:11110/00001/00001/01110/10000/10000/11111 3:11110/00001/00001/01110/00001/00001/11110 4:10001/10001/10001/11111/00001/00001/00001 5:11111/10000/10000/11110/00001/00001/11110 6:01110/10000/10000/11110/10001/10001/01110 7:11111/00001/00001/00010/00100/00100/00100 8:01110/10001/10001/01110/10001/10001/01110 9:01110/10001/10001/01111/00001/00001/01110 ?:01110/10001/00001/00110/00100/00000/00100 /:0001/0001/0010/0010/0100/0100/1000 -:000/000/000/111/000/000/000 .:0/0/0/0/0/0/1').split(' ')) SM[a[0]] = a.slice(2).split('/');
const TRK = { 'Ç': 'Cc', 'Ş': 'Sc', 'Ğ': 'Gb', 'İ': 'Ii', 'Ö': 'Ou', 'Ü': 'Uu' }, MARK = { c: [[2, 7], [2, 8], [1, 8]], b: [[1, -3], [3, -3], [2, -2]], u: [[1, -2], [3, -2]], i: [[1, -2]] };
const small = (t) => [...t].every(ch => ch === ' ' || SM[ch] || TRK[ch]), sw = (t) => [...t].reduce((n, ch) => n + (ch === ' ' ? 4 : SM[(TRK[ch] || ch)[0]][0].length + 1), -1);
function letters(g, t, x, y, color) {                // y is the top of the capitals
  for (const [o, col] of [[1, '#000'], [0, color]]) {
    let px = x + o; g.fillStyle = col;
    for (const ch of t) {
      if (ch === ' ') { px += 4; continue; } const k = TRK[ch] || ch, m = SM[k[0]];
      m.forEach((r, j) => { for (let i = 0; i < r.length; i++) if (r[i] === '1') g.fillRect(px + i, y + o + j, 1, 1); });
      if (k[1]) for (const [i, j] of MARK[k[1]]) g.fillRect(px + i, y + o + j, 1, 1);
      px += m[0].length + 1;
    }
  }
}
function wrap(text, room, wide = (t) => tc.measureText(t).width) {
  const lines = []; for (const a of text.split(/\s+/)) { const l = lines[lines.length - 1]; if (l !== undefined && wide(l + ' ' + a) <= room) lines[lines.length - 1] = l + ' ' + a; else lines.push(a); }
  return lines;
}
function paint(b) {
  const on = document.body.classList.contains('tc') && J.rt && J.frame, box = on && b.getBoundingClientRect();
  if (!on || !box.width) { if (!on && b._px) { b._px.remove(); b._px = null; b._sig = ''; b.classList.remove('px'); } return; }
  const ts = b === skip ? 1 : parseFloat(getComputedStyle(layer).getPropertyValue('--ts')) || 1;
  let dot = J.frame.h / J.rt.height; while (12 * ts / dot < 6.5) dot /= 2;   // on a tall tablet one game pixel would be too big for letters
  const kids = [...b.children].filter(k => k !== b._px && k.offsetWidth && k.textContent.trim()).map(k => { const c = getComputedStyle(k); return { t: k.textContent.trim(), c: c.color, f: parseFloat(c.fontSize) }; });
  const bs = getComputedStyle(b), edge = b.matches('.dn, :active') ? '#fff' : bs.outlineColor;
  // the button's box, moved to the nearest line of the game's pixel grid
  const gx = Math.round((box.left - J.frame.x) / dot), gy = Math.round((box.top - J.frame.y) / dot), w = Math.round(box.width / dot), h = Math.round(box.height / dot);
  const sig = [box.left, box.top, gx, gy, w, h, dot, edge, J.set.lang, ...kids.map(k => k.t + k.c + k.f)].join('~');
  if (sig === b._sig) return; b._sig = sig;
  let c = b._px; if (!c) { c = b._px = document.createElement('canvas'); c.className = 'pxc'; b.appendChild(c); b.classList.add('px'); }
  c.width = w; c.height = h; Object.assign(c.style, { width: w * dot + 'px', height: h * dot + 'px', left: J.frame.x + gx * dot - box.left + 'px', top: J.frame.y + gy * dot - box.top + 'px' });
  const g = c.getContext('2d'), R = Math.min(9, Math.round(12 * ts / dot), h >> 1), rnd = (y) => { const k = Math.min(y, h - 1 - y); return k >= R ? 0 : Math.round(R - Math.sqrt(R * R - (R - k - .5) ** 2)); };
  for (let y = 0; y < h; y++) {                       // rounded box, row by row, one dot of outline
    const i = rnd(y), j = y === 0 || y === h - 1 ? w >> 1 : Math.max(i + 1, rnd(y - 1), rnd(y + 1));
    g.fillStyle = 'rgba(6,6,7,.5)'; g.fillRect(i, y, w - 2 * i, 1); g.clearRect(i, y, j - i, 1); g.clearRect(w - j, y, j - i, 1);
    g.fillStyle = edge; g.fillRect(i, y, j - i, 1); g.fillRect(w - j, y, j - i, 1);
    if (j === w >> 1 && w & 1) g.fillRect(j, y, 1, 1);
  }
  const up = (t) => t.toLocaleUpperCase(J.set.lang === 'en' ? 'en' : 'tr'), room = w - 5;
  const rows = [];
  if (b === skip) kids.splice(0, kids.length, ...(kids.length ? [{ ...kids[0], arrow: kids.find(k => k.t === '▸') }] : []));
  for (const k of kids) {
    let e = Math.max(9, Math.round(k.f / dot)), l, t = up(k.t).replace(/\s*\/\s*/, '/'), rm = room - (k.arrow ? 8 : 0);
    if (small(t) && (k.f / dot < 14 || (tc.font = FONT(e), Math.max(...wrap(t, rm).map(wide)) > rm - 3))) { for (const s of wrap(t, room + 2 - (k.arrow ? 8 : 0), sw)) rows.push({ s, e: 0, c: k.c, w: sw(s) + (k.arrow ? 8 : 0), arrow: k.arrow }); continue; }
    for (;; e--) { tc.font = FONT(e); l = wrap(t, rm); if (e <= 7 || (Math.max(...l.map(wide)) <= rm && l.length * e < h)) break; }
    for (const s of l) rows.push({ s, e, c: k.c, w: wide(s) + (k.arrow ? 8 : 0), arrow: k.arrow });
  }
  const cap = (q) => q.e ? Math.round(q.e * .7) : 7, gap = rows.some(q => /[ÇŞĞİÖÜ]/.test(q.s)) ? (rows.every(q => !q.e) ? 5 : 7) : 4; let y = Math.round((h - rows.reduce((n, q) => n + cap(q), 0) - gap * (rows.length - 1)) / 2);
  for (const q of rows) {
    y += cap(q); const x = Math.round((w - q.w) / 2); if (q.e) stamp(g, q.s, x, y, q.e, q.c, w, h); else letters(g, q.s, x, y - 7, q.c);
    if (q.arrow) { const n = 3, ax = x + Math.round(q.w) - 4, ay = y - (cap(q) >> 1) - 1; g.fillStyle = q.arrow.c; for (let i = 0; i <= n; i++) g.fillRect(ax + i, ay - n + i, 1, 2 * (n - i) + 1); }
    y += gap;
  }
}
const all = () => btns.forEach(paint);
new MutationObserver(all).observe(layer, { subtree: true, attributes: true, attributeFilter: ['class'] });
if (skip) for (const e of ['pointerdown', 'pointerup', 'pointercancel', 'pointerleave']) skip.addEventListener(e, () => requestAnimationFrame(() => paint(skip)));
setInterval(all, 120);   // new labels, ammunition, the USE blink, size changes
if (document.fonts) document.fonts.load('600 16px Tektur', 'AĞş').then(() => { btns.forEach(b => { b._sig = ''; }); all(); }).catch(() => {});
})();
