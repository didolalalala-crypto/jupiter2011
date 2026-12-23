'use strict';
// ---- camera: only ever opened by a tap, always stopped by the screen that opened it
const Cam = {
  stream: null, blocked: false,
  async open(video) {
    if (!navigator.mediaDevices || !navigator.mediaDevices.getUserMedia) { this.blocked = true; throw new Error('yok'); }
    try { this.stream = await navigator.mediaDevices.getUserMedia({ video: { facingMode: 'user', width: { ideal: 960 }, height: { ideal: 1280 } }, audio: false }); } catch (e) { this.blocked = true; throw e; }
    video.srcObject = this.stream; video.muted = true; video.playsInline = true; await video.play().catch(() => { }); return this.stream;
  },
  stop() { if (this.stream) for (const t of this.stream.getTracks()) t.stop(); this.stream = null; }
};
const mirrorVideo = () => h('video', { playsinline: true, muted: true, autoplay: true, class: 'cam', 'aria-label': _t('Your front camera') });

// ---- face points, found on the device by MediaPipe (files under mp/, fetched the first time a face is scanned)
const Eye = {
  lm: null, mode: null,
  async load(onP) {
    if (this.lm) return this.lm; if (this.wait) return this.wait;
    return this.wait = (async () => {
      const files = ['mp/vision_wasm_internal.wasm', 'mp/face_landmarker.json'], want = [9423986, 5011520], got = [0, 0], buf = [];
      await Promise.all(files.map(async (f, i) => { const r = await fetch(f); if (!r.ok) throw new Error(f + ' ' + r.status); const rd = r.body.getReader(), parts = []; for (; ;) { const { done, value } = await rd.read(); if (done) break; parts.push(value); got[i] += value.length; onP && onP(Math.min(.98, (got[0] + got[1]) / (want[0] + want[1]))); } const o = new Uint8Array(got[i]); let p = 0; for (const x of parts) { o.set(x, p); p += x.length; } buf[i] = o; }));
      const bin = atob(JSON.parse(new TextDecoder().decode(buf[1])).base64), model = Uint8Array.from(bin, c => c.charCodeAt(0));     // the model travels as text, so every host serves it
      const at = f => new URL('mp/' + f, document.baseURI).href, V = await import(at('vision_bundle.mjs'));
      this.lm = await V.FaceLandmarker.createFromOptions({ wasmLoaderPath: at('vision_wasm_internal.js'), wasmBinaryPath: at('vision_wasm_internal.wasm') }, { baseOptions: { modelAssetBuffer: model, delegate: 'CPU' }, runningMode: 'IMAGE', numFaces: 1, outputFaceBlendshapes: true });
      this.mode = 'IMAGE'; return this.lm;
    })().catch(e => { this.wait = null; throw e; });
  },
  async set(m) { if (this.mode !== m) { await this.lm.setOptions({ runningMode: m }); this.mode = m; } },
  // → { p: 478 points in pixels, w, h, smile 0..1 } or null
  read(src, w, ht, video) {
    const r = video ? this.lm.detectForVideo(src, performance.now()) : this.lm.detect(src), f = r.faceLandmarks && r.faceLandmarks[0]; if (!f) return null;
    const b = r.faceBlendshapes && r.faceBlendshapes[0], c = n => { const x = b && b.categories.find(k => k.categoryName === n); return x ? x.score : 0; };
    return { p: f.map(q => [q.x * w, q.y * ht]), w, h: ht, smile: (c('mouthSmileLeft') + c('mouthSmileRight')) / 2 };
  }
};
const LM = { alin: 10, alinA: 9, cene: 152, L: { kasIc: 55, kas: 105, sakak: 127, gozIc: 133, gozAlt: 230, burun: 129, elma: 50, yanakA: 205, agiz: 61, ceneY: 176, cenek: 172, kulak: 132, alinY: 103 }, R: { kasIc: 285, kas: 334, sakak: 356, gozIc: 362, gozAlt: 450, burun: 358, elma: 280, yanakA: 425, agiz: 291, ceneY: 400, cenek: 397, kulak: 361, alinY: 332 } };
const LINES = { oval: [10, 338, 297, 332, 284, 251, 389, 356, 454, 323, 361, 288, 397, 365, 379, 378, 400, 377, 152, 148, 176, 149, 150, 136, 172, 58, 132, 93, 234, 127, 162, 21, 54, 103, 67, 109, 10], eL: [33, 246, 161, 160, 159, 158, 157, 173, 133, 155, 154, 153, 145, 144, 163, 7, 33], eR: [263, 466, 388, 387, 386, 385, 384, 398, 362, 382, 381, 380, 374, 373, 390, 249, 263], bL: [70, 63, 105, 66, 107], bR: [300, 293, 334, 296, 336], lipO: [61, 185, 40, 39, 37, 0, 267, 269, 270, 409, 291, 375, 321, 405, 314, 17, 84, 181, 91, 146, 61], lipM: [78, 191, 80, 81, 82, 13, 312, 311, 310, 415, 308], nose: [168, 6, 197, 195, 5], base: [129, 98, 97, 2, 326, 327, 358] };
// the named massage points of one face, neck included (worked out from the jaw)
function facePoints(p) {
  const g = i => p[i], o = { alin: g(LM.alin), alinA: g(LM.alinA), cene: g(LM.cene), L: {}, R: {} }, H = Math.hypot(o.cene[0] - o.alin[0], o.cene[1] - o.alin[1]), dn = [(o.cene[0] - o.alin[0]) / H, (o.cene[1] - o.alin[1]) / H];
  for (const s of ['L', 'R']) { for (const k in LM[s]) o[s][k] = g(LM[s][k]); const k = o[s].kulak, c = o.cene; o[s].boyunY = [lerp(k[0], c[0], .24) + dn[0] * H * .3, lerp(k[1], c[1], .55) + dn[1] * H * .2]; o[s].kopru = [lerp(k[0], c[0], .5) + dn[0] * H * .5, c[1] + dn[1] * H * .33]; }
  return o;
}
// upright portrait in a 300 by 380 box: only lines are kept, never the photo
function portrait(r) {
  const p = r.p, a = Math.atan2(p[263][1] - p[33][1], p[263][0] - p[33][0]), cx = (p[10][0] + p[152][0]) / 2, cy = (p[10][1] + p[152][1]) / 2, s = 214 / Math.hypot(p[10][0] - p[152][0], p[10][1] - p[152][1]), q = p.map(([x, y]) => { const dx = x - cx, dy = y - cy; return [Math.round((150 + (dx * Math.cos(-a) - dy * Math.sin(-a)) * s) * 10) / 10, Math.round((178 + (dx * Math.sin(-a) + dy * Math.cos(-a)) * s) * 10) / 10]; });
  const lines = {}; for (const k in LINES) lines[k] = LINES[k].map(i => q[i]); return { lines, pts: facePoints(q), at: Date.now() };
}
const curve = (P, close) => { let d = `M${P[0]}`; for (let i = 0; i < P.length - 1; i++) { const a = P[i - 1] || (close ? P[P.length - 2] : P[i]), b = P[i], c = P[i + 1], e = P[i + 2] || (close ? P[1] : c); d += `C${(b[0] + (c[0] - a[0]) / 6).toFixed(1)} ${(b[1] + (c[1] - a[1]) / 6).toFixed(1)} ${(c[0] - (e[0] - b[0]) / 6).toFixed(1)} ${(c[1] - (e[1] - b[1]) / 6).toFixed(1)} ${c[0].toFixed(1)} ${c[1].toFixed(1)}`; } return d; };
// a drawn face for people who skip the scan
const PLAIN = (() => {
  const L = { kasIc: [130, 146], kas: [104, 136], sakak: [64, 158], gozIc: [130, 166], gozAlt: [106, 184], burun: [135, 208], elma: [96, 206], yanakA: [94, 236], agiz: [122, 244], ceneY: [118, 278], cenek: [80, 244], kulak: [63, 200], alinY: [98, 92], boyunY: [97, 312], kopru: [118, 358] }, m = ([x, y]) => [300 - x, y], R = {}; for (const k in L) R[k] = m(L[k]);
  const eL = [[88, 168], [96, 160], [108, 157], [120, 160], [130, 169], [120, 174], [107, 176], [95, 174], [88, 168]], bL = [[82, 146], [94, 138], [108, 135], [121, 139], [131, 145]], half = [[150, 71], [116, 75], [86, 94], [69, 124], [63, 160], [63, 200], [70, 230], [86, 257], [112, 279], [134, 286], [150, 287]];
  return { pts: { alin: [150, 78], alinA: [150, 142], cene: [150, 284], L, R }, lines: { oval: [...half, ...half.slice(0, -1).reverse().map(m)], eL, eR: eL.map(m), bL, bR: bL.map(m), lipO: [[122, 244], [136, 236], [146, 234], [150, 236], [154, 234], [164, 236], [178, 244], [166, 254], [150, 258], [134, 254], [122, 244]], lipM: [[125, 244], [140, 244], [150, 245], [160, 244], [175, 244]], nose: [[150, 158], [149, 178], [149, 196]], base: [[136, 208], [142, 214], [150, 216], [158, 214], [164, 208]] } };
})();

class FaceMap {
  constructor(opt = {}) {
    this.geo = opt.geo || (S.scans.face && S.scans.face.lines ? S.scans.face : PLAIN); this.live = !!opt.live; this.u = this.live ? 1 : 1;
    this.svg = svg('svg', { viewBox: '0 0 300 380', class: 'facemap', role: 'img', 'aria-label': _t('Face map with the massage path') });
    this.svg.innerHTML = `<g class="fdraw"></g><g class="fpath"></g><g class="tool"><path fill="#17a38c" d="M-22-13C-10-22 14-21 23-10C26-4 18 1 15 6C10 14-8 16-19 9C-26 4-28-7-22-13Z"/><path fill="#5fd0ba" d="M-18-11C-8-17 10-17 18-8C8-11-6-10-17-2C-20-5-20-9-18-11Z"/></g>`;
    this.gd = this.svg.querySelector('.fdraw'); this.gp = this.svg.querySelector('.fpath'); this.tool = this.svg.querySelector('.tool'); this.t = 0; if (!this.live) this.drawFace(); this.set(null);
  }
  drawFace() {
    const L = this.geo.lines, P = this.geo.pts, ln = (k, w = 2.4, c) => `<path d="${curve(L[k], c)}" stroke-width="${w}"/>`, n = P.L.kulak, m = P.R.kulak, lid = k => { const q = L[k].slice(L[k].length >> 1); return `<path d="${curve(q)}" stroke-width="4"/>` + [.2, .5, .8].map(u => { const a = q[Math.round(u * (q.length - 1))], s = (u - .5) * (k === 'eL' ? -10 : -10); return `<path d="M${a[0]} ${a[1]}l${s} 7" stroke-width="2.400"/>`; }).join(''); };
    this.gd.innerHTML = `<circle class="hair" cx="150" cy="30" r="27"/><path class="fneck" d="M${P.L.cenek[0] + 10} ${P.L.cenek[1]}L${P.L.cenek[0] + 14} 322Q${P.L.cenek[0]} 348 10 366V380H290V366Q${P.R.cenek[0]} 348 ${P.R.cenek[0] - 14} 322L${P.R.cenek[0] - 10} ${P.R.cenek[1]}Z"/><path class="fskin" d="${curve(L.oval, 1)}Z"/>
      <path class="hair" d="M${n[0] - 7} ${n[1] - 20}C${n[0] - 52} 0 ${m[0] + 52} 0 ${m[0] + 7} ${m[1] - 20}C${m[0] + 2} 120 ${P.R.alinY[0] + 6} ${P.alin[1] + 4} 150 ${P.alin[1] - 2}C${P.L.alinY[0] - 6} ${P.alin[1] + 4} ${n[0] - 2} 120 ${n[0] - 7} ${n[1] - 20}Z"/>
      <g class="blush"><ellipse cx="${P.L.elma[0] - 4}" cy="${P.L.elma[1] + 8}" rx="19" ry="11"/><ellipse cx="${P.R.elma[0] + 4}" cy="${P.R.elma[1] + 8}" rx="19" ry="11"/></g><path class="lips" d="${curve(L.lipO, 1)}Z"/><g class="fl">${lid('eL', -1)}${lid('eR', 1)}${ln('bL', 5)}${ln('bR', 5)}${ln('nose', 1.6)}${ln('base')}${ln('lipM', 2)}</g>`;
  }
  // item: { s: strokes, dots, t }; passes: how many times per side
  set(item, passes = 5) { this.item = item; this.passes = passes; this.t = 0; this.build(); }
  build() {
    const it = this.item, P = this.geo.pts; this.gp.innerHTML = ''; this.paths = []; this.tool.style.display = it && it.s && !it.dots ? '' : 'none'; if (!it || !P) return;
    const at = (n, s) => P[n] || P[s][n], u = this.k = this.live ? this.unit : 1;
    if (it.dots) { this.dots = []; for (const n of it.dots) for (const s of P[n] ? ['L'] : ['L', 'R']) { const [x, y] = at(n, s), c = svg('circle', { cx: x, cy: y, r: 9 * u, class: 'fdot' }); this.gp.append(c); this.dots.push([c, it.dots.indexOf(n)]); } return; }
    for (const s of ['L', 'R']) for (const st of it.s) { const pts = st.map(n => at(n, s)), d = curve(pts), a = svg('path', { d, class: 'fguide', 'stroke-width': 3 * u, 'stroke-dasharray': `${2 * u} ${8 * u}` }), b = svg('path', { d, class: 'ftrail', 'stroke-width': 9 * u }); this.gp.append(a, b); const len = b.getTotalLength(); b.setAttribute('stroke-dasharray', `${len} ${len}`); b.setAttribute('stroke-dashoffset', len); this.paths.push({ b, len, s }); }
  }
  follow(r) { this.geo = { pts: facePoints(r.p) }; const w = Math.hypot(r.p[234][0] - r.p[454][0], r.p[234][1] - r.p[454][1]); this.unit = w / 180; if (this.vb !== r.w) { this.vb = r.w; this.svg.setAttribute('viewBox', `0 0 ${r.w} ${r.h}`); this.svg.setAttribute('preserveAspectRatio', 'xMidYMid slice'); } this.build(); this.tick(0); }
  tick(dt, pace = 1700) {
    this.t += dt; const it = this.item; if (!it) return;
    if (it.dots) { const n = Math.floor(this.t / 700) % it.dots.length, k = (this.t % 700) / 700; for (const [c, i] of this.dots) { const on = i === n; c.setAttribute('r', (on ? 9 + Math.sin(k * Math.PI) * 7 : 7) * this.k); c.classList.toggle('on', on); } return; }
    if (!this.paths.length) return; const half = this.paths.length / 2, tot = half * this.passes, i = Math.floor(this.t / pace) % (tot * 2), side = i < tot ? 0 : 1, q = this.paths[side * half + (i % tot) % half], k = ease((this.t % pace) / pace / .86);
    this.count = Math.floor((i % tot) / half) + 1; this.side = side;
    for (const x of this.paths) x.b.setAttribute('stroke-dashoffset', x === q ? x.len * (1 - k) : x.len);
    const a = q.b.getPointAtLength(q.len * k), b = q.b.getPointAtLength(Math.min(q.len, q.len * k + 2)), c = q.b.getPointAtLength(Math.max(0, q.len * k - 2)), an = Math.atan2(b.y - c.y, b.x - c.x) * 180 / Math.PI;
    this.tool.setAttribute('transform', `translate(${a.x} ${a.y}) scale(${this.k}) rotate(${an + 90}) translate(0 2)`);
  }
}
