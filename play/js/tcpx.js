'use strict';
/* Low-resolution lettering for the touch buttons: each label is drawn small on a canvas and scaled up with hard edges,
   so its pixels are about the size of the game picture's. The real text stays in place, unseen, and sets the layout. */
(() => {
const J = window.J, layer = document.getElementById('tcl'), skip = document.getElementById('skip');
if (!layer) return;
const btns = [...layer.querySelectorAll('button')]; if (skip) btns.push(skip);
const range = document.createRange();
function paint(b) {
  const on = document.body.classList.contains('tc'), W = b.clientWidth, H = b.clientHeight;
  if (!on || !W) { if (!on && b._px) { b._px.remove(); b._px = null; b._sig = ''; b.classList.remove('px'); } return; }
  const r = devicePixelRatio || 1, ts = parseFloat(getComputedStyle(layer).getPropertyValue('--ts')) || 1;
  const kids = [...b.children].filter(k => k !== b._px && k.offsetWidth && k.textContent.trim()).map(k => [k, getComputedStyle(k)]);
  const sig = [W, H, r, ts, J.set.lang, ...kids.map(([k, c]) => k.textContent + c.color + c.fontSize)].join('~');
  if (sig === b._sig) return; b._sig = sig;
  let c = b._px; if (!c) { c = b._px = document.createElement('canvas'); c.className = 'pxc'; b.appendChild(c); b.classList.add('px'); }
  const dot = Math.max(1, Math.round(1.3 * ts * r)) / r, w = Math.ceil(W / dot), h = Math.ceil(H / dot);   // whole screen pixels per dot
  c.width = w; c.height = h; c.style.width = w * dot + 'px'; c.style.height = h * dot + 'px';
  const g = c.getContext('2d'), box = b.getBoundingClientRect(), x0 = box.left + b.clientLeft, y0 = box.top + b.clientTop; g.textAlign = 'center';
  for (const [k, cs] of kids) {
    g.font = `${cs.fontWeight} ${parseFloat(cs.fontSize) / dot}px ${cs.fontFamily}`;
    const m = g.measureText('H'), up = cs.textTransform === 'uppercase', walk = document.createTreeWalker(k, NodeFilter.SHOW_TEXT);
    for (let n; (n = walk.nextNode());) for (const word of n.data.matchAll(/\S+/g)) {
      range.setStart(n, word.index); range.setEnd(n, word.index + word[0].length); const q = range.getBoundingClientRect();
      const t = up ? word[0].toLocaleUpperCase(J.set.lang === 'en' ? 'en' : 'tr') : word[0];
      const x = Math.round((q.left + q.width / 2 - x0) / dot), y = Math.round((q.top + q.height / 2 - y0) / dot + (m.fontBoundingBoxAscent - m.fontBoundingBoxDescent) / 2);
      g.fillStyle = '#000'; g.fillText(t, x + 1, y + 1); g.fillStyle = cs.color; g.fillText(t, x, y);
    }
  }
}
const all = () => btns.forEach(paint);
new MutationObserver((ms) => { if (ms.some(m => m.target === layer)) all(); }).observe(layer, { attributes: true, attributeFilter: ['class'] });
setInterval(all, 140);   // new labels, ammunition, the USE blink, size changes
if (document.fonts) document.fonts.load("600 16px Tektur", 'AĞş').then(() => { btns.forEach(b => { b._sig = ''; }); all(); }).catch(() => {});
})();
