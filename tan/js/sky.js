'use strict';
// The sky is the progress bar. `t` is the light (0 night, .5 sunrise, 1 day, 1.5 dusk, 2 night), `alt` how high the sun stands over the horizon.
const LIGHT = [
  [0, '#08222e', '#0f3b49', '#1f5a64', '#ff8a66', '#164a56', '#0f3a46', '#071c26'],
  [.25, '#0d3646', '#3b7078', '#ee8a6c', '#ff7a55', '#2a5a66', '#174450', '#082430'],
  [.5, '#2b7f96', '#f2a88a', '#ffd195', '#ff6d49', '#7d8f8d', '#2f6570', '#0b2c39'],
  [.75, '#4fabc9', '#b9e1e2', '#ffe0a8', '#ffb02e', '#93c8c2', '#4fa09a', '#ffffff'],
  [1, '#3fabdf', '#9ad7f4', '#e4f5f2', '#ffc71f', '#a5dacf', '#5fb8a0', '#ffffff'],
  [1.25, '#3f8fc4', '#f3c3a0', '#ffe0a0', '#ff9a3c', '#a9b9a8', '#5a9a90', '#ffffff'],
  [1.5, '#27476b', '#d86f6b', '#ffb27c', '#ff6340', '#6f5a70', '#3d4460', '#12222f'],
  [2, '#07182a', '#10304a', '#23506a', '#f3f1e2', '#173e55', '#0f2d42', '#081a28']
].map(([t, ...c]) => [t, c.map(x => [1, 3, 5].map(i => parseInt(x.slice(i, i + 2), 16)))]);
function lightAt(t) { t = clamp(t, 0, 2); let i = 0; while (i < LIGHT.length - 2 && t > LIGHT[i + 1][0]) i++; const [a, A] = LIGHT[i], [b, B] = LIGHT[i + 1], k = clamp((t - a) / (b - a)); return A.map((c, j) => c.map((v, n) => Math.round(lerp(v, B[j][n], k)))); }
const rgb = (c, a) => a == null ? `rgb(${c})` : `rgba(${c},${a})`;

const Sky = {
  cv: null, now: { t: .06, alt: -.55, x: .5, hor: .62, r: .3, stars: 0 }, to: {}, extra: [], raf: 0,
  init() { this.cv = $('#sky'); this.g = this.cv.getContext('2d'); const r = rng('yıldız'); this.st = [...Array(90)].map(() => [r(), r() * .75, .5 + r() * 1.3, r()]); addEventListener('resize', () => this.size()); this.size(); },
  size() { const d = Math.min(2, devicePixelRatio || 1); this.w = innerWidth; this.h = innerHeight; this.cv.width = this.w * d; this.cv.height = this.h * d; this.g.setTransform(d, 0, 0, d, 0, 0); this.draw(); },
  // move to a new light; ms 0 jumps
  go(o, ms = 1400) { const from = { ...this.now }, to = { ...this.now, ...o }; this.target = to; cancelAnimationFrame(this.raf); if (!ms || calm()) { this.now = to; this.draw(); return Promise.resolve(); } const t0 = performance.now(); return new Promise(res => { const f = n => { const k = ease((n - t0) / ms); for (const i in to) this.now[i] = lerp(from[i] ?? to[i], to[i], k); this.draw(); if (n - t0 < ms) this.raf = requestAnimationFrame(f); else res(); }; this.raf = requestAnimationFrame(f); setTimeout(res, ms + 300); }); },
  addStar() { this.extra.push([.15 + Math.random() * .7, .06 + Math.random() * .3]); this.draw(); },
  draw() {
    const { g, w, h: H, now: n } = this; if (!g) return; const L = lightAt(n.t), hy = n.hor * H, m = Math.min(w, 560);
    const s = g.createLinearGradient(0, 0, 0, hy); s.addColorStop(0, rgb(L[0])); s.addColorStop(.62, rgb(L[1])); s.addColorStop(1, rgb(L[2])); g.fillStyle = s; g.fillRect(0, 0, w, H);
    const night = clamp(n.t < 1 ? 1 - n.t / .5 : (n.t - 1.45) / .4); if (night > 0) { for (const [x, y, r, a] of this.st) { g.globalAlpha = night * (.25 + a * .6); g.fillStyle = '#fff'; g.beginPath(); g.arc(x * w, y * hy, r, 0, 7); g.fill(); } g.globalAlpha = 1; }
    for (const [x, y] of this.extra) { g.globalAlpha = clamp(1.4 - n.t); this.spark(x * w, y * H, 9); g.globalAlpha = 1; }
    // sun
    const R = n.r * m, sx = w / 2 + (n.x - .5) * m, sy = hy - n.alt * (hy * .8) + 0;
    const halo = g.createRadialGradient(sx, sy, R * .6, sx, sy, R * 3); halo.addColorStop(0, rgb(L[3], .42)); halo.addColorStop(.4, rgb(L[3], .13)); halo.addColorStop(1, rgb(L[3], 0)); g.fillStyle = halo; g.fillRect(0, 0, w, hy + 4);
    g.save(); g.beginPath(); g.rect(0, 0, w, hy + 40); g.clip(); g.fillStyle = rgb(L[3]); g.beginPath(); g.arc(sx, sy, R, 0, 7); g.fill(); g.fillStyle = 'rgba(255,255,255,.13)'; g.beginPath(); g.arc(sx - R * .12, sy - R * .12, R * .82, 0, 7); g.fill(); g.restore();
    // land: far to near
    const hill = (c, base, a, f, p) => { g.fillStyle = rgb(c); g.beginPath(); g.moveTo(0, H); for (let x = 0; x <= w + 12; x += 12) { const u = (x - w / 2) / m; g.lineTo(x, hy + base - (Math.sin(u * f + p) * .6 + Math.sin(u * f * 1.9 + p * 2.3) * .4) * a); } g.lineTo(w, H); g.closePath(); g.fill(); };
const day = clamp(1 - Math.abs(n.t - 1) / .42), dark = clamp(n.t < 1 ? 1 - n.t / .62 : (n.t - 1.3) / .4), far = [-32, 20, 3.1, 1.2], near = [-15, 13, 2.3, 4.1];
    if (day > 0) { g.fillStyle = '#fff'; for (const [x, y, k] of [[.13, .34, 1], [.88, .45, .8], [.7, .25, .6]]) { g.globalAlpha = day * .5; const cx = w / 2 + (x - .5) * m * 1.05, cy = hy * y + 26, z = k * 15; g.beginPath(); g.arc(cx, cy, z, Math.PI, 0); g.arc(cx + z * 1.35, cy, z * .72, Math.PI * 1.15, 0); g.lineTo(cx - z * 1.75, cy); g.arc(cx - z * 1.1, cy, z * .65, Math.PI, Math.PI * 1.9); g.fill(); } g.globalAlpha = 1; }
    hill(L[4], ...far); if (typeof mornings !== 'undefined' && !this.bare) this.things(m, hy, near, L[5], dark); hill(L[5], ...near);
  },
  // the ridge of a hill at x, and what stands on it
  ridge: (x, w, m, hy, [base, a, f, p]) => { const u = (x - w / 2) / m; return hy + base - (Math.sin(u * f + p) * .6 + Math.sin(u * f * 1.9 + p * 2.3) * .4) * a; },
  things(m, hy, near, hill, dark) {
    const { g, w } = this, N = this.count ?? mornings(), from = Math.max(1, N - 60), paint = thingPaint(hill, dark), list = [0]; for (let i = from; i <= N; i++) list.push(i);
    for (const i of list) { const k = thingOf(i), x = w / 2 + (placeOf(i) - .5) * m, y = this.ridge(x, w, m, hy, near) + 3, z = (k === 'balloon' ? 1 : 1.12) * (i && i === N ? this.pop ?? 1 : 1); g.save(); g.translate(x, y); g.scale(z, z); for (const [c, d] of THINGS[k]) { if (c === 'beam') { if (dark < .4) continue; g.globalAlpha = .16; } g.fillStyle = rgb(paint[c]); g.fill(this.paths[d] || (this.paths[d] = new Path2D(d))); g.globalAlpha = 1; } g.restore(); }
  },
  paths: {},
  // the newest thing springs up
  grow() { const t0 = performance.now(), f = t => { const k = clamp((t - t0) / 900); this.pop = k < 1 ? 1 - Math.pow(1 - k, 3) * Math.cos(k * 7) : undefined; this.draw(); if (k < 1) requestAnimationFrame(f); }; if (!calm()) requestAnimationFrame(f); },
  spark(x, y, r) { const g = this.g; g.fillStyle = '#fff'; g.beginPath(); for (let i = 0; i < 8; i++) { const a = i * Math.PI / 4, q = i % 2 ? r * .28 : r; g.lineTo(x + Math.cos(a) * q, y + Math.sin(a) * q); } g.closePath(); g.fill(); }
};
// text and panels follow the light: dark ground until the sun is well up, white in daylight, dark again at dusk
function shade(t = Sky.target ? Sky.target.t : Sky.now.t) { const day = t >= .64 && t <= 1.36; document.documentElement.dataset.light = day ? 'day' : 'night'; const m = $('meta[name=theme-color]'); m && m.setAttribute('content', rgb(lightAt(t)[0])); }
// the light that belongs to a clock time once the morning is done
function clockLight(m = nowMin()) { const w = mins(P().wake); return m < 270 ? 2 : m < w + 60 ? clamp((m - 270) / Math.max(60, w - 210) * .5, 0, .6) : m < 960 ? 1 : m < 1110 ? 1 + (m - 960) / 300 : m < 1260 ? 1.5 + (m - 1110) / 300 : 2; }

// ---- a dawn for every day: seeded by its date, shaped by what was done that morning
const DAWNS = [['#0d3b57', '#ef7d6b', '#ffd48a', '#fff3d1', '#5d6f86', '#1d3c4f'], ['#1b6f8a', '#8fd0d3', '#ffe2a6', '#ff8a4c', '#5ca39a', '#23606a'], ['#3a4f8f', '#f08fa0', '#ffc99a', '#ffe95e', '#6b6a95', '#2d355f'], ['#0f5d5a', '#7fc8a9', '#f7f0b0', '#ff6f59', '#3c8a78', '#134843'], ['#b9405a', '#ff8f5e', '#ffd36b', '#fff6df', '#8b3a55', '#4c2038'], ['#2b83c6', '#a4dcf2', '#fdf4d4', '#ffc51f', '#74bfae', '#2f7f78'], ['#123a63', '#4f8fb8', '#ffb592', '#ff5e4d', '#38658a', '#173553'], ['#0b4a5c', '#f2b277', '#fbe6a8', '#e8443a', '#4d8285', '#143d47'], ['#5f3a72', '#e8707a', '#ffb86b', '#ffe9a0', '#5b3f6a', '#2c2342'], ['#3d9ab0', '#d9eec6', '#ffe58a', '#ff7f3f', '#8dbf8a', '#3f7f6c']];
function dawnSVG(key, d, big) {
  const r = rng('tan' + key), [a, b, c, sun, h1, h2] = DAWNS[Math.floor(r() * DAWNS.length)], n = Object.keys(d.steps || {}).length, q = clamp(n / 11), id = 'd' + key.replace(/\D/g, '') + (big ? 'b' : ''), sr = 17 + r() * 13, sx = 28 + r() * 44, sy = 84 - q * 46;
  const wave = (y, am, f, p, col) => { let s = `M0 120V${y}`; for (let x = 0; x <= 100; x += 2.5) s += `L${x} ${(y - Math.sin(x / 100 * f + p) * am - Math.sin(x / 47 * f + p) * am * .4).toFixed(1)}`; return `<path fill="${col}" d="${s}V120Z"/>`; };
  const stars = (d.grat || []).map(() => { const x = 10 + r() * 80, y = 8 + r() * 24; return `<path fill="#fff" d="M${x} ${y - 4}l1.100 2.900 2.900 1.100-2.900 1.100-1.100 2.900-1.100-2.900-2.900-1.100 2.900-1.100Z"/>`; }).join('');
  const birds = [...Array(Math.min(6, d.breaks || 0))].map(() => { const x = 12 + r() * 72, y = 30 + r() * 24; return `<path fill="none" stroke="${h2}" stroke-width="1.500" stroke-linecap="round" d="M${x} ${y}q2.500-3 4 0q1.500-3 4 0"/>`; }).join('');
  const clouds = [...Array(Math.min(4, d.skipped || 0))].map(() => { const x = 8 + r() * 62, y = 34 + r() * 22; return `<path fill="#fff" opacity=".7" d="M${x} ${y}a4 4 0 0 1 5-4a6 6 0 0 1 11 1a4 4 0 0 1 2 7.500H${x + 2}a3.500 3.500 0 0 1-2-4.500Z"/>`; }).join('');
  const sea = Math.min(5, Math.floor((d.water || 0) / 500)), lines = [...Array(sea)].map((_, i) => `<path stroke="#fff" stroke-opacity=".5" stroke-width="1.400" stroke-linecap="round" d="M${14 + r() * 30} ${100 + i * 4}h${14 + r() * 26}"/>`).join('');
  return `<svg viewBox="0 0 100 120" preserveAspectRatio="xMidYMid slice" aria-hidden="true"><defs><linearGradient id="${id}" x1="0" y1="0" x2="0" y2="1"><stop stop-color="${a}"/><stop offset=".5" stop-color="${b}"/><stop offset=".8" stop-color="${c}"/></linearGradient></defs><rect width="100" height="120" fill="url(#${id})"/>${stars}${d.comeback ? ['#ff6b57', '#ffb13d', '#ffe66b', '#5fc7a0', '#4da3e0'].map((c, i) => `<path fill="none" stroke="${c}" stroke-width="3" opacity=".85" d="M${6 + i * 3} 104A${44 - i * 3} ${52 - i * 3} 0 0 1 ${94 - i * 3} 104"/>`).join('') : ''}<circle cx="${sx}" cy="${sy}" r="${sr}" fill="${sun}"/>${clouds}${birds}${wave(88, 5 + r() * 5, 4 + r() * 4, r() * 6, h1)}${wave(98, 3 + r() * 4, 3 + r() * 4, r() * 6, h2)}${lines}</svg>`;
}
