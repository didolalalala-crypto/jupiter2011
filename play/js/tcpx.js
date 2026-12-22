'use strict';
/* Touch buttons drawn at the game's own low resolution: brackets and label go on a small canvas,
   one canvas dot about the size of a game pixel on a phone, scaled up with hard edges. The real label stays in the button, unseen. */
(() => {
const J = window.J, layer = document.getElementById('tcl'), skip = document.getElementById('skip');
if (!layer) return;
const mask = document.createElement('canvas'), mc = mask.getContext('2d', { willReadFrequently: true });
const rgb = (s) => { const m = String(s).match(/[\d.]+/g) || [255, 255, 255]; return [+m[0], +m[1], +m[2]]; };
const hex = (s) => { s = s.trim(); if (s[0] !== '#') return rgb(s); if (s.length === 4) s = '#' + s[1] + s[1] + s[2] + s[2] + s[3] + s[3]; return [1, 3, 5].map(i => parseInt(s.substr(i, 2), 16)); };
const btns = [...layer.querySelectorAll('button')]; if (skip) btns.push(skip);

function paint(b) {
  const on = document.body.classList.contains('tc');
  const W = b.offsetWidth, H = b.offsetHeight;
  if (!on || !W) { if (!on && b._px) { b._px.remove(); b._px = null; b._sig = ''; b.classList.remove('px'); } return; }
  const dot = 1.34 * (parseFloat(getComputedStyle(layer).getPropertyValue('--ts')) || 1), w = Math.max(8, Math.round(W / dot)), h = Math.max(8, Math.round(H / dot));
  const cs = getComputedStyle(b), kids = [...b.children].filter(k => k !== b._px && k.textContent.trim() && k.offsetWidth);
  const bc = cs.getPropertyValue('--bc') || '#fff', parts = kids.map(k => { const c = getComputedStyle(k); return { t: k.textContent.trim(), c: c.color, f: parseFloat(c.fontSize), x: k.offsetLeft + k.offsetWidth / 2, y: k.offsetTop + k.offsetHeight / 2 }; });
  const sig = [w, h, bc, b.classList.contains('dn'), ...parts.map(p => p.t + p.c + p.f + '|' + (p.x | 0) + '|' + (p.y | 0))].join('~');
  if (sig === b._sig) return; b._sig = sig;
  let c = b._px; if (!c) { c = b._px = document.createElement('canvas'); c.className = 'pxc'; b.appendChild(c); b.classList.add('px'); }
  c.width = mask.width = w; c.height = mask.height = h;
  const g = c.getContext('2d'), col = hex(bc), n = Math.max(4, Math.round(Math.min(w, h) * .14));
  g.fillStyle = `rgb(${col})`;
  for (const [x, y, ww, hh] of [[0, 0, n, 1], [0, 0, 1, n], [w - n, 0, n, 1], [w - 1, 0, 1, n], [0, h - 1, n, 1], [0, h - n, 1, n], [w - n, h - 1, n, 1], [w - 1, h - n, 1, n]]) g.fillRect(x, y, ww, hh);
  for (const p of parts) {
    // Pixelify Sans is drawn on a grid of 11 to the em: at 11 (or 22) dots every stroke lands on whole dots
    let k0 = p.f / dot >= 17 ? 2 : 1, lines; const text = /\d/.test(p.t) ? p.t.replace(/\s*\/\s*/, '/') : p.t;
    const adv = (ch) => ch === ' ' ? 3 * k0 : Math.max(2, Math.floor(mc.measureText(ch).width / k0 + .2)) * k0, wide = (t) => [...t].reduce((n, ch) => n + adv(ch), 0);
    for (;; k0--) {
      mc.font = `400 ${11 * k0}px 'Pixelify Sans', sans-serif`; lines = [];
      for (const word of text.split(/\s+/)) { const last = lines[lines.length - 1]; if (last !== undefined && wide(last + ' ' + word) <= w - 5) lines[lines.length - 1] = last + ' ' + word; else lines.push(word); }
      if (k0 === 1 || Math.max(...lines.map(wide)) <= w - 5) break;
    }
    mc.clearRect(0, 0, w, h); mc.fillStyle = '#fff'; mc.textBaseline = 'alphabetic';
    const lh = 11 * k0, cap = 7 * k0; let y = Math.round(p.y / dot - ((lines.length - 1) * lh - cap) / 2);
    for (const l of lines) { let x = Math.round(p.x / dot - (wide(l) + k0) / 2); for (const ch of l) { mc.fillText(ch, x + .34 * k0, y - .13 * k0); x += adv(ch); } y += lh; }
    // every dot is on or off, with a one-dot black shadow: no smooth edges
    const src = mc.getImageData(0, 0, w, h).data, im = g.getImageData(0, 0, w, h), d = im.data, k = rgb(p.c), put = (i, r, gg, bb) => { d[i] = r; d[i + 1] = gg; d[i + 2] = bb; d[i + 3] = 255; };
    for (let yy = 0; yy < h - 1; yy++) for (let xx = 0; xx < w - 1; xx++) if (src[(yy * w + xx) * 4 + 3] > 105) put(((yy + 1) * w + xx + 1) * 4, 0, 0, 0);
    for (let i = 0; i < src.length; i += 4) if (src[i + 3] > 105) put(i, k[0], k[1], k[2]);
    g.putImageData(im, 0, 0);
  }
}
const all = () => btns.forEach(paint);
new MutationObserver((ms) => { for (const m of ms) { const b = m.target.closest && m.target.closest('button'); if (b) paint(b); else { all(); return; } } }).observe(layer, { subtree: true, attributes: true, attributeFilter: ['class'] });
setInterval(all, 140);   // new labels, ammunition, the USE blink, size changes
if (document.fonts) document.fonts.load("400 16px 'Pixelify Sans'", 'AĞş').then(() => { btns.forEach(b => { b._sig = ''; }); all(); }).catch(() => {});
})();
