'use strict';
/* Touch buttons drawn in big square dots: the label in Pixelspace (a 5 by 7 dot font) and brackets one dot thick.
   A dot is always a whole number of screen pixels, so it stays square. The real label stays in the button, unseen. */
(() => {
const J = window.J, layer = document.getElementById('tcl'), skip = document.getElementById('skip');
if (!layer) return;
const rgb = (s) => { const m = String(s).match(/[\d.]+/g) || [255, 255, 255]; return `rgb(${m[0]},${m[1]},${m[2]})`; };
const btns = [...layer.querySelectorAll('button')]; if (skip) btns.push(skip);

// the font's own Turkish marks run into the letters at this size, so the plain letter is used and the mark set in clear dots
const TRM = { 'Ş': ['S', 'c'], 'ş': ['s', 'c'], 'Ç': ['C', 'c'], 'ç': ['c', 'c'], 'Ö': ['O', 'u'], 'ö': ['o', 'u'], 'Ü': ['U', 'u'], 'ü': ['u', 'u'], 'Ğ': ['G', 'b'], 'ğ': ['g', 'b'], 'İ': ['I', 'i'] };
function letter(g, ch, x, y, d) {
  const m = TRM[ch]; if (!m) { g.fillText(ch, x, y); return; }
  g.fillText(m[0], x, y);
  const up = y - (Math.round(g.measureText(m[0]).actualBoundingBoxAscent / d) + 2) * d, dot = (i, yy) => g.fillRect(x + i * d, yy, d, d);
  if (m[1] === 'c') { dot(2, y + d); dot(2, y + 2 * d); dot(1, y + 2 * d); } else if (m[1] === 'u') { dot(1, up); dot(3, up); } else if (m[1] === 'i') dot(2, up); else { dot(1, up - d); dot(3, up - d); dot(2, up); }
}

function paint(b) {
  const on = document.body.classList.contains('tc'), W = b.offsetWidth, H = b.offsetHeight;
  if (!on || !W) { if (!on && b._px) { b._px.remove(); b._px = null; b._sig = ''; b.classList.remove('px'); } return; }
  const r = devicePixelRatio || 1, ts = parseFloat(getComputedStyle(layer).getPropertyValue('--ts')) || 1;
  const cs = getComputedStyle(b), bc = (cs.getPropertyValue('--bc') || '#fff').trim();
  const parts = [...b.children].filter(k => k !== b._px && k.textContent.trim() && k.offsetWidth).map(k => { const c = getComputedStyle(k); return { t: k.textContent.trim(), c: rgb(c.color), f: parseFloat(c.fontSize) / ts, x: k.offsetLeft + k.offsetWidth / 2, y: k.offsetTop + k.offsetHeight / 2 }; });
  const sig = [W, H, r, bc, ...parts.map(p => p.t + p.c + p.f + '|' + (p.x | 0) + '|' + (p.y | 0))].join('~');
  if (sig === b._sig) return; b._sig = sig;
  let c = b._px; if (!c) { c = b._px = document.createElement('canvas'); c.className = 'pxc'; b.appendChild(c); b.classList.add('px'); }
  const w = c.width = Math.round(W * r), h = c.height = Math.round(H * r), g = c.getContext('2d');
  const D = Math.max(1, Math.round(1.6 * ts * r)), n = D * 6;
  g.fillStyle = bc;
  for (const x of [0, w - n]) for (const y of [0, h - D]) g.fillRect(x, y, n, D);
  for (const x of [0, w - D]) for (const y of [0, h - n]) g.fillRect(x, y, D, n);
  // the largest dot the label fits with, up to a size set by its rank in the button
  const set = parts.map(p => {
    const text = p.t.replace(/\s*\/\s*/, '/'), room = w - 6 * D; let d = Math.max(1, Math.round((p.f > 40 ? 6 : p.f > 24 ? 2.6 : p.f > 17 ? 2.2 : 1.6) * ts * r)), lines;
    for (;; d--) {
      lines = [];
      for (const word of text.split(/\s+/)) { const l = lines[lines.length - 1]; if (l !== undefined && (l.length + word.length + 1) * 6 * d <= room) lines[lines.length - 1] = l + ' ' + word; else lines.push(word); }
      if (d === 1 || Math.max(...lines.map(l => l.length)) * 6 * d - d <= room) break;
    }
    return { ...p, d, lines };
  });
  const row = b === skip; let rx = 0;
  if (row) {
    const n = set.reduce((a, p) => a + (p.t === '▸' ? 6 : p.t.length * 6), 0); let d = Math.max(1, Math.round(1.9 * ts * r)); while (d > 1 && n * d > w - 6 * D) d--;
    rx = Math.round((w - n * d) / 2); for (const p of set) { p.d = d; p.lines = [p.t]; }
  }
  const pitch = set.some(p => p.lines.length > 1 && /[ŞşÇçÖöÜüĞğİ]/.test(p.t)) ? 10 : 9, tall = set.reduce((s, p) => s + p.lines.length * pitch * p.d, 0); let top = Math.round((h - tall) / 2);
  for (const p of set) {
    const { d } = p; g.font = `${7 * d}px Pixelspace, monospace`; g.textBaseline = 'alphabetic';
    let y = row ? Math.round(h / 2 + 2.5 * d) : top + 7 * d;
    for (const l of p.lines) {
      const x = row ? rx : Math.round(w / 2 - (l.length * 6 - 1) * d / 2);
      const put = (ox, oy, col) => {
        g.fillStyle = col;
        if (l === '▸') { for (let i = 0; i < 4; i++) for (let j = i; j < 7 - i; j++) g.fillRect(x + ox + (i + 2) * d, y + oy + (j - 6) * d, d, d); return; }
        [...l].forEach((ch, i) => letter(g, ch, x + ox + i * 6 * d, y + oy, d));
      };
      put(d, d, '#000'); put(0, 0, p.c); y += pitch * d; if (row) rx += l === '▸' ? 4 * d : l.length * 6 * d;
    }
    top += p.lines.length * pitch * d;
  }
}
const all = () => btns.forEach(paint);
new MutationObserver((ms) => { for (const m of ms) { const b = m.target.closest && m.target.closest('button'); if (b) paint(b); else { all(); return; } } }).observe(layer, { subtree: true, attributes: true, attributeFilter: ['class'] });
setInterval(all, 140);   // new labels, ammunition, the USE blink, size changes
if (document.fonts) document.fonts.load('14px Pixelspace').then(() => { btns.forEach(b => { b._sig = ''; }); all(); }).catch(() => {});
})();
