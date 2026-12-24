'use strict';
// The coaches as drawn, jointed figures: one head per coach, one body with arms and legs solved from hand and foot targets.
// Everything is SVG built once and moved every frame, so a movement looks like a small film.

const LOOKS = {
  nil: { skin: '#f0c3a0', shade: '#dca37d', lip: '#d9776f', line: '#9c4742', top: '#2f9a94', topD: '#247c78', pants: '#17505c', pantsD: '#0f3b45', shoe: '#ffffff', hair: '#2a1c1a', hairL: '#4a302b' },
  ates: { skin: '#cd9064', shade: '#b3764c', lip: '#b0665a', line: '#6b332b', top: '#ff6b47', topD: '#dc5030', pants: '#22384a', pantsD: '#172938', shoe: '#ffffff', hair: '#1d1512', hairL: '#3a2a22' },
  defne: { skin: '#94603f', shade: '#784a2e', lip: '#a8514f', line: '#5d2325', top: '#f6f7f4', topD: '#d5dcda', pants: '#3f74b5', pantsD: '#2f5b92', shoe: '#ffcf3f', hair: '#1a1416', hairL: '#3b2b2e' },
  mujgan: { skin: '#f4cfb2', shade: '#e0ad8b', lip: '#d8234a', line: '#8c0f2c', top: '#e0457b', topD: '#bb2f61', pants: '#5a2d68', pantsD: '#43204e', shoe: '#ffcf3f', hair: '#a63a26', hairL: '#c9583c' }
};

// ---- heads: drawn around (0,0), about 80 units tall
const HEAD = {
  nil: {
    back: c => `<path fill="${c.hair}" d="M-39-10C-47-62 47-62 39-10C43 16 56 44 46 84C24 100-24 100-46 84C-56 44-43 16-39-10Z"/>
      <path fill="${c.hairL}" d="M-40 30C-50 52-46 70-40 84C-34 78-36 50-32 30Z"/>`,
    front: c => `<path fill="${c.hair}" d="M2-42C-16-40-31-24-33 10C-43-6-42-50 0-52C42-50 43-6 33 10C31-20 18-38 2-42Z"/>
      <path fill="${c.hairL}" d="M2-46C-14-46-27-36-32-18C-28-32-14-41 2-42Z"/>`
  },
  ates: {
    back: c => `<path fill="${c.hair}" d="M-35 0C-42-52 42-52 35 0L31 8L-31 8Z"/>`,
    beard: c => `<g fill="${c.hair}" opacity=".88"><path d="M-32-4C-32 25-18 43 0 43C18 43 32 25 32-4C31 9 29 18 24.500 23C20.500 27.500 18 32 13 34.500C9 36.300 4 35.800 0 35.800C-4 35.800-9 36.300-13 34.500C-18 32-20.500 27.500-24.500 23C-29 18-31 9-32-4Z"/><path d="M0 18.800C-3 16.600-7.500 17.200-11 19.800C-13 21.200-15 21.300-16.800 19.800C-13 15-5.500 13.900 0 16.200C5.500 13.900 13 15 16.800 19.800C15 21.300 13 21.200 11 19.800C7.500 17.200 3 16.600 0 18.800Z"/></g>`,
    front: c => `<g fill="${c.hair}"><circle cx="-25" cy="-34" r="12"/><circle cx="-10" cy="-42" r="13"/><circle cx="8" cy="-43" r="13"/><circle cx="24" cy="-35" r="12"/><circle cx="0" cy="-34" r="13"/></g>
      <g fill="${c.hairL}"><circle cx="-13" cy="-45" r="5"/><circle cx="5" cy="-47" r="5"/><circle cx="21" cy="-39" r="4"/></g>
      <path fill="#fff" d="M-33.500-24C-14-31 14-31 33.500-24L33-13C14-20-14-20-33-13Z"/><path fill="#ffcf3f" d="M-33.300-20C-14-27 14-27 33.300-20L33.100-17C14-24-14-24-33.100-17Z"/>`
  },
  defne: {
    back: c => `<path fill="${c.hair}" d="M-41-8C-46-58 46-58 41-8L44 30C38 42 28 40 26 34L-26 34C-28 40-38 42-44 30Z"/>`,
    front: c => `<path fill="${c.hair}" d="M-37-4C-42-54 42-54 37-4C34-13 32-17 30-19C12-12-12-12-30-19C-32-17-34-13-37-4Z"/>
      <path fill="${c.hairL}" d="M-26-38C-14-47 14-47 24-39C12-42-12-42-26-38Z"/>`,
    extra: () => `<g fill="rgba(255,255,255,.16)" stroke="#ffcf3f" stroke-width="2.600"><circle cx="-14" cy="3" r="11.500"/><circle cx="14" cy="3" r="11.500"/><path fill="none" d="M-2.500 1.500Q0-.5 2.500 1.500M-25.500 1L-33-2M25.500 1L33-2"/></g>`
  },
  mujgan: {
    back: c => `<path fill="${c.hair}" d="M-36 2C-44-50 44-50 36 2L33 16L-33 16Z"/>`,
    front: c => {
      const roll = (x, y, r) => `<g transform="translate(${x} ${y}) rotate(${r})"><rect x="-12" y="-8" width="24" height="16" rx="7" fill="#ffd0dd"/><rect x="-9" y="-8" width="18" height="16" fill="${c.hair}"/><path stroke="${c.hairL}" stroke-width="2" d="M-6-4H6M-6 1H6M-6 5H6"/><ellipse cx="-12" cy="0" rx="3" ry="6.500" fill="#ff9db8"/><ellipse cx="12" cy="0" rx="3" ry="6.500" fill="#ff9db8"/></g>`;
      return `<path fill="${c.hair}" d="M-34 4C-42-48 42-48 34 4C32-12 24-24 0-25C-24-24-32-12-34 4Z"/>` + roll(-27, -28, -48) + roll(27, -28, 48) + roll(0, -52, 0) + roll(-17, -41, -20) + roll(17, -41, 20);
    },
    extra: () => `<g fill="none" stroke="#ffcf3f" stroke-width="3"><circle cx="-34" cy="24" r="7"/><circle cx="34" cy="24" r="7"/></g><circle cx="13" cy="17" r="1.500" fill="#6a2b22"/>`
  }
};

// One mouth for every sound. o: how far open, w: half width, r: rounding (oh, oo), s: smile. Drawn around (0,0).
// Returns the lips, the opening, the teeth and the tongue; all of them stay soft and round at any value.
const LIPS = { nil: [2.3, 3.2], ates: [1.1, 2], defne: [2.7, 3.6], mujgan: [2.6, 3.4] };          // upper and lower lip thickness
function mouthShape(id, o, w, r, s) {
  const [U, T] = LIPS[id], W = w * (1 - .4 * r), c = -s * 2.5 * (1 - r * .7), u = s * 1.15 * (1 - r) - r * o * 3.4 - o * 1.2, b = u + .3 + o * 10.6, k = W * .56, f = n => +n.toFixed(2);
  const low = (B, E) => `C${f(W + E)} ${f(c + (B - c) * .6)} ${f(W * .66 + E * .5)} ${f(B)} 0 ${f(B)}C${f(-W * .66 - E * .5)} ${f(B)} ${f(-W - E)} ${f(c + (B - c) * .6)} ${f(-W - E)} ${f(c)}Z`;
  const edge = `M${f(-W)} ${f(c)}C${f(-k)} ${f(u + (u - c) * .3)} ${f(k)} ${f(u + (u - c) * .3)} ${f(W)} ${f(c)}`;
  return { lips: `M${f(-W - 1)} ${f(c)}C${f(-W * .62)} ${f(u - U * 1.05)} ${f(-W * .26)} ${f(u - U * (1.55 - r * .5))} 0 ${f(u - U * .92)}C${f(W * .26)} ${f(u - U * (1.55 - r * .5))} ${f(W * .62)} ${f(u - U * 1.05)} ${f(W + 1)} ${f(c)}` + low(b + T, 1), gap: edge + low(b, 0), line: `M${f(-W - .6)} ${f(c - .2)}C${f(-k)} ${f(u + (u - c) * .3)} ${f(k)} ${f(u + (u - c) * .3)} ${f(W + .6)} ${f(c - .2)}`, teeth: [f(u - 5 - r * 2), f(5.4 + Math.min(3.1, o * 5) - Math.max(0, c - u))], tongue: [f(b + .8), f(W * .6), f(1 + o * 3.6)], shine: f(b + T * .55), W };
}
let headNo = 0;

class Head {
  constructor(id) {
    this.id = id; const c = LOOKS[id], H = HEAD[id], old = id === 'mujgan', lash = id !== 'ates';
    this.back = svg('g'); this.front = svg('g');
    this.back.innerHTML = H.back(c);
    const eye = s => `<g class="eye" transform="translate(${13.5 * s} 2)"><ellipse rx="6.400" ry="5.200" fill="#fff"/><circle class="iris" r="4.100" fill="${id === 'nil' ? '#2b6b63' : '#2a1a14'}"/><circle class="iris" cx="1.300" cy="-1.400" r="1.300" fill="#fff"/><path class="lid" fill="${id === 'mujgan' ? '#5bb5c9' : c.shade}" d="M-7.200 1C-6-7.500 6-7.500 7.200 1C4-3.600-4-3.600-7.200 1Z"/><path fill="none" stroke="#1d1310" stroke-width="${lash ? 1.9 : 1.4}" stroke-linecap="round" d="M-6.800 0C-4-5.600 4-5.600 6.800 0${lash ? `M${6.6 * s} -.5l${3 * s}-2.600` : ''}"/></g>
      <path class="shut" fill="none" stroke="#1d1310" stroke-width="2" stroke-linecap="round" opacity="0" d="M${13.5 * s - 6.5} 2q6.500 4.500 13 0"/>`;
    this.front.innerHTML = `<g fill="${c.shade}"><ellipse cx="-32.500" cy="5" rx="5" ry="8"/><ellipse cx="32.500" cy="5" rx="5" ry="8"/></g>
      <path fill="${c.skin}" d="M-32-8C-32-44 32-44 32-8C32 20 17 42 0 42C-17 42-32 20-32-8Z"/>
      ${H.beard ? H.beard(c) : ''}
      <g class="feat"><g class="cheeks" fill="${old ? '#ee7f7a' : c.lip}" opacity="${old ? .42 : .2}"><ellipse cx="-20" cy="15" rx="7" ry="4.500"/><ellipse cx="20" cy="15" rx="7" ry="4.500"/></g>
      ${eye(-1)}${eye(1)}
      <g class="brows" fill="none" stroke="${id === 'mujgan' ? '#7c2a1c' : c.hair}" stroke-width="${id === 'ates' ? 4 : 2.8}" stroke-linecap="round"><path class="bl" d="M-21-9Q-14-13.500-6.500-9.500"/><path class="br" d="M21-9Q14-13.500 6.500-9.500"/></g>
      <path fill="none" stroke="${c.shade}" stroke-width="2.600" stroke-linecap="round" stroke-linejoin="round" d="M1.500 3Q4.500 11 3 13.500Q.5 15.500-2.500 14"/>
      <g class="mouth" transform="translate(0 25.500)"><clipPath id="${this.mid = 'mo' + ++headNo}"><path class="cp"/></clipPath><path class="m" fill="${c.lip}"/><path class="mi" fill="#571a24"/><g clip-path="url(#${this.mid})"><ellipse class="tg" fill="#e0727a"/><rect class="dn" x="-16" width="32" rx="2.500" fill="#fffdf8"/></g><path class="ln" fill="none" stroke="${c.line}" stroke-width="1.500" stroke-linecap="round"/><path class="sh" fill="none" stroke="#fff" stroke-opacity="${id === 'ates' ? 0 : .3}" stroke-width="1.100" stroke-linecap="round"/></g></g>
      <g class="hf">${H.front(c)}</g>${H.extra ? `<g class="ex">${H.extra(c)}</g>` : ''}<g class="wear">${typeof WEAR !== 'undefined' ? wearArt(S.wear, id) : ''}</g>`;
    if (S.wear === 'shades' && id === 'defne') this.front.querySelector('.ex').style.display = 'none';
    const q = s => this.front.querySelector(s), qa = s => [...this.front.querySelectorAll(s)];
    this.el = { feat: q('.feat'), eyes: qa('.eye'), shut: qa('.shut'), iris: qa('.iris'), m: q('.m'), mi: q('.mi'), cp: q('.cp'), tg: q('.tg'), t: q('.dn'), ln: q('.ln'), sh: q('.sh'), mouth: q('.mouth'), bl: q('.bl'), br: q('.br'), ex: q('.ex'), hf: q('.hf'), wear: q('.wear') };
    this.s = { open: 0, smile: .8, w: 11, turn: 0, up: 0, look: 0, brow: 0, blink: 0, close: 0 };
    this.nextBlink = 1200; this.talk = 0; this.mood = typeof Bond !== 'undefined' ? Bond.of(id).warm * .35 : 0;       // a closer coach smiles a little more
  }
  // t: ms clock; talking: whether the voice is speaking; x: overrides from a face exercise
  draw(t, talking, x = {}) {
    if (t > this.nextBlink) { this.blinkAt = t; this.nextBlink = t + 2200 + Math.random() * 3200; }
    const b = this.blinkAt ? Math.max(0, 1 - Math.abs(t - this.blinkAt - 70) / 70) : 0;
    // while speaking the mouth follows the sounds of the words (Voice.shape); it never jumps, it glides
    const rest = (this.id === 'nil' ? .75 : this.id === 'defne' ? .6 : 1) + (this.mood || 0), say = talking && typeof Voice !== 'undefined' && Voice.shape ? Voice.shape() : null, M = this.mo || (this.mo = { o: 0, w: 10.5, r: 0, s: rest }), to = { o: x.open ?? (say ? say.o : 0), w: x.w ?? (say ? say.w : 10.5), r: x.r ?? (x.w && x.w < 8 ? .8 : say ? say.r : 0), s: x.smile ?? (say ? rest * .55 + say.s : rest) };
    this.talk += ((talking ? 1 : 0) - this.talk) * .25; const g = t - (this.lastT ?? t - 1000) > 400 ? 1 : .38; this.lastT = t; for (const n in to) M[n] += (to[n] - M[n]) * g;
    const e = this.el, turn = x.turn || 0, up = x.up || 0, close = Math.min(1, Math.max(b, x.close || 0));
    e.feat.setAttribute('transform', `translate(${turn * 9} ${-up * 6})`);
    if (e.ex) e.ex.setAttribute('transform', `translate(${this.id === 'mujgan' ? 0 : turn * 9} ${-up * 5})`);
    if (e.wear) e.wear.setAttribute('transform', `translate(${S.wear === 'shades' ? turn * 9 : turn * 3} ${-up * 5})`);
    for (const i of e.eyes) { i.style.opacity = close > .75 ? 0 : 1; i.style.transform = ''; i.lastScale = 1 - close * .85; }
    e.eyes.forEach((i, k) => i.setAttribute('transform', `translate(${k ? 13.5 : -13.5} 2) scale(1 ${(1 - close * .85) * (1 + (x.wide || 0) * .28)})`));
    for (const i of e.shut) i.setAttribute('opacity', close > .75 ? 1 : 0);
    for (const i of e.iris) i.setAttribute('transform', `translate(${(x.look ?? 0) * 2.4} ${-(x.lookUp || 0) * 2})`);
    const br = -(x.brow ?? (this.talk * (.12 + M.o * .5) + (this.id === 'ates' ? 0 : 0))) * 4;
    e.bl.setAttribute('transform', `translate(0 ${br})`); e.br.setAttribute('transform', `translate(0 ${br})`);
    const q = mouthShape(this.id, clamp(M.o, 0, 1.15), M.w, clamp(M.r), M.s), shut = M.o < .05;
    e.m.setAttribute('d', q.lips); e.mi.setAttribute('d', q.gap); e.cp.setAttribute('d', q.gap); e.mi.style.opacity = shut ? 0 : 1;
    e.t.setAttribute('y', q.teeth[0]); e.t.setAttribute('height', Math.max(0, q.teeth[1])); e.tg.setAttribute('cy', q.tongue[0]); e.tg.setAttribute('rx', q.tongue[1]); e.tg.setAttribute('ry', q.tongue[2]);
    e.ln.setAttribute('d', q.line); e.ln.style.opacity = clamp(1 - M.o * 7); e.sh.setAttribute('d', `M${-q.W * .28} ${q.shine}Q0 ${q.shine + .9} ${q.W * .28} ${q.shine}`);
  }
}

// ---- two-bone reach: where the elbow or knee goes for a hand or foot target
function reach(ax, ay, tx, ty, l1, l2, dir) {
  let dx = tx - ax, dy = ty - ay, d = Math.hypot(dx, dy) || 1; const max = l1 + l2 - .5;
  if (d > max) { tx = ax + dx / d * max; ty = ay + dy / d * max; dx = tx - ax; dy = ty - ay; d = max; }
  const min = Math.abs(l1 - l2) + 1; if (d < min) d = min;
  const a = (l1 * l1 - l2 * l2 + d * d) / (2 * d), hh = Math.sqrt(Math.max(0, l1 * l1 - a * a)), ux = dx / d, uy = dy / d;
  return [ax + ux * a - uy * hh * dir, ay + uy * a + ux * hh * dir, tx, ty];
}

// a pose: x,y pelvis shift · lean/tilt degrees · sh shoulder lift · turn -1..1 · l,r hands (from the chest) · fl,fr feet (from the ground)
// kl,kr knee positions when the leg points at the viewer · heel lifted heels · belly breath
const REST = { x: 0, y: 0, lean: 0, tilt: 0, sh: 0, shx: 0, turn: 0, up: 0, l: [-55, 116], r: [55, 116], el: 1, er: -1, fl: [-23, 0], fr: [23, 0], kl: null, kr: null, heel: 0, belly: 0, jump: 0, smile: .9, open: null, close: 0, look: 0 };
const mix = (a, b, k) => typeof a === 'number' && typeof b === 'number' ? a + (b - a) * k : Array.isArray(a) && Array.isArray(b) ? a.map((v, i) => v + (b[i] - v) * k) : (k < .5 ? a : b);
const mixPose = (a, b, k) => { const o = {}; for (const i in REST) o[i] = mix(a[i], b[i], k); return o; };
const ease = k => .5 - Math.cos(Math.PI * Math.min(1, Math.max(0, k))) / 2;

class Figure {
  constructor(coach, opt = {}) {
    this.coach = coach; const c = this.c = LOOKS[coach];
    const s = this.svg = svg('svg', { viewBox: opt.view || '0 0 300 520', class: 'figure', role: 'img', 'aria-label': opt.label || _t('Your coach showing the movement') });
    s.innerHTML = `<ellipse class="shadow" cx="150" cy="503" rx="70" ry="8" fill="#000" opacity=".18"/><g class="root" transform="translate(150 500)"><g class="chair"></g><g class="legs"></g><g class="body"></g><g class="legsF"></g></g>`;
    this.root = s.querySelector('.root'); this.legs = s.querySelector('.legs'); this.legsF = s.querySelector('.legsF'); this.body = s.querySelector('.body'); this.chair = s.querySelector('.chair'); this.shadow = s.querySelector('.shadow');
    this.head = new Head(coach);
    const limb = (parent, col, w, w2, col2) => { const u = svg('path', { fill: 'none', stroke: col, 'stroke-width': w, 'stroke-linecap': 'round' }), d = svg('path', { fill: 'none', stroke: col2 || col, 'stroke-width': w2, 'stroke-linecap': 'round' }); parent.append(d, u); return { u, d }; };
    const leg = (p, col) => { const g = svg('g'); p.append(g); const shoe = svg('path', { fill: c.shoe }), sole = svg('path', { fill: 'none', stroke: 'rgba(0,0,0,.18)', 'stroke-width': 3, 'stroke-linecap': 'round' }), skin = svg('path', { fill: 'none', stroke: c.skin, 'stroke-width': 13, 'stroke-linecap': 'round' }); g.append(skin); const L = limb(g, col, 33, 25); g.append(shoe, sole); return { ...L, shoe, sole, skin, g }; };
    this.L = leg(this.legs, c.pantsD); this.R = leg(this.legs, c.pants);
    this.body.append(this.head.back);
    this.neck = svg('path', { stroke: c.shade, 'stroke-width': 21, 'stroke-linecap': 'round' }); this.body.append(this.neck);
    this.torso = svg('path', { fill: c.top }); this.fold = svg('path', { fill: c.topD }); this.body.append(this.torso, this.fold);
    this.deco = svg('g'); this.body.append(this.deco);
    this.body.append(this.head.front);
    const arm = () => { const g = svg('g'); this.body.append(g); const a = limb(g, c.skin, 18, 15.5, c.skin), sl = svg('path', { fill: 'none', stroke: c.top, 'stroke-width': 23.5, 'stroke-linecap': 'round' }), h = svg('g'); h.innerHTML = `<ellipse rx="8.500" ry="10.500" cy="4" fill="${c.skin}"/><ellipse class="th" rx="3.400" ry="6.500" fill="${c.skin}"/>`; g.append(h); g.append(sl); return { ...a, sl, h, g, th: h.querySelector('.th') }; };
    this.al = arm(); this.ar = arm();
    this.pose = { ...REST }; this.move = null; this.clock = 0; this.moveT = 0; this.from = null; this.speed = 1; this.paused = false;
    if (opt.crop) s.setAttribute('viewBox', opt.crop);
    this.draw(0);
  }
  setMove(m) {
    this.from = { ...this.pose }; this.blend = 0; this.move = m; this.moveT = 0;
    this.chair.innerHTML = m && m.seat ? `<rect x="-46" y="-250" width="92" height="16" rx="8" fill="#e9b872"/><path stroke="#c98f4b" stroke-width="9" stroke-linecap="round" d="M-38-240V-4M38-240V-4M-44-108L-52-3M44-108L52-3"/><rect x="-52" y="-122" width="104" height="18" rx="9" fill="#e9b872"/>` : '';
    const front = m && m.legsFront; (front ? this.legsF : this.legs).append(this.L.g, this.R.g);
  }
  at(ms) {                                         // pose of the current movement at a time
    const m = this.move; if (!m) return { ...REST, belly: Math.sin(ms / 900) * 1.2, sh: Math.sin(ms / 900) * -1 };
    const base = { ...REST, ...(m.base || {}) }, K = m.keys, tot = K.reduce((a, k) => a + k.d, 0); let t = ms % tot, i = 0;
    while (t > K[i].d) { t -= K[i].d; i = (i + 1) % K.length; }
    const a = { ...base, ...K[i] }, b = { ...base, ...K[(i + 1) % K.length] };
    this.key = i; return mixPose(a, b, m.linear ? t / K[i].d : ease(t / K[i].d));
  }
  tick(dt, talking) {
    if (!this.paused) { this.clock += dt; this.moveT += dt * this.speed; }
    let p = this.at(this.moveT);
    if (this.from) { this.blend += dt / 450; if (this.blend >= 1) this.from = null; else p = mixPose(this.from, p, ease(this.blend)); }
    this.pose = p; this.draw(this.clock, talking);
  }
  draw(t, talking) {
    const p = this.pose, breathe = Math.sin(t / 1100), seat = this.move && this.move.seat;
    const px = p.x, py = -208 + p.y + p.jump - p.heel, H = 122;
    this.body.setAttribute('transform', `translate(${px} ${py}) rotate(${p.lean}) translate(0 ${-H})`);
    const rad = p.lean * Math.PI / 180, hip = s => [px + Math.cos(rad) * 21 * s, py + Math.sin(rad) * 21 * s];
    // legs
    for (const [L, s, f, k] of [[this.L, -1, p.fl, p.kl], [this.R, 1, p.fr, p.kr]]) {
      const [hx, hy] = hip(s), toeY = f[1] + p.jump, ax = f[0], ay = toeY - 16 - p.heel; let kx, ky, fx = ax, fy = ay;
      if (k) { kx = k[0]; ky = k[1] + p.jump; } else [kx, ky, fx, fy] = reach(hx, hy, ax, ay, 98, 95, s > 0 ? -1 : 1);
      L.u.setAttribute('d', `M${hx} ${hy}L${kx} ${ky}`); L.d.setAttribute('d', `M${kx} ${ky}L${fx + (kx - fx) * .12} ${fy + (ky - fy) * .12}`);
      L.skin.setAttribute('d', `M${kx} ${ky}L${fx} ${fy}`);
      const lift = p.heel, o = s * 5;
      L.shoe.setAttribute('d', `M${fx - 9} ${fy - 3}Q${fx} ${fy - 9} ${fx + 9} ${fy - 3}L${fx + 11 + o} ${fy + 9 + lift * .8}Q${fx + 13 + o} ${fy + 17 + lift} ${fx + 4 + o} ${fy + 17 + lift}L${fx - 4 + o} ${fy + 17 + lift}Q${fx - 13 + o} ${fy + 17 + lift} ${fx - 11 + o} ${fy + 9 + lift * .8}Z`);
      L.sole.setAttribute('d', `M${fx - 9 + o} ${fy + 16 + lift}H${fx + 9 + o}`);
    }
    // torso
    const sh = p.sh + breathe * -.6, w = 27 + p.belly * .9 + breathe * .4, tn = p.turn * 7, sL = -34 + tn * .5 + p.shx * .5, sR = 34 + tn * .5 - p.shx * .5;
    this.torso.setAttribute('d', `M-11 ${-9 + sh * .3}C-22 ${-7 + sh} ${sL - 6} ${-7 + sh} ${sL - 9} ${8 + sh}C${sL - 3} 30-29 42 ${-w} 64C${-w - 1} 86-34 98-34 124Q0 134 34 124C34 98 ${w + 1} 86 ${w} 64C29 42 ${sR + 3} 30 ${sR + 9} ${8 + sh}C${sR + 6} ${-7 + sh} 22 ${-7 + sh} 11 ${-9 + sh * .3}Q0 2-11 ${-9 + sh * .3}Z`);
    this.fold.setAttribute('d', `M34 124C34 98 ${w + 1} 86 ${w} 64C29 42 ${sR + 3} 30 ${sR + 9} ${8 + sh}C${sR - 6} 34 ${w - 11} 48 ${w - 11} 68C${w - 11} 92 18 104 18 128Q28 127 34 124Z`);
    this.neck.setAttribute('d', `M0-4L${Math.sin(p.tilt * Math.PI / 180) * 16} -24`);
    if (this.coach === 'mujgan') this.deco.innerHTML = `<path fill="#ffd0dd" d="M-11 ${-9 + sh * .3}L0 58L11 ${-9 + sh * .3}L18-6L2 78L-2 78L-18-6Z"/><path stroke="#ffcf3f" stroke-width="7" stroke-linecap="round" d="M${-w + 2} 70Q0 80 ${w - 2} 70"/>`;
    else if (this.coach === 'defne') this.deco.innerHTML = `<path fill="#3f74b5" d="M-6 40a6 6 0 0 1 12 0c0 5-6 9-6 9s-6-4-6-9Z"/>`;
    else if (this.coach === 'ates') this.deco.innerHTML = `<path fill="none" stroke="#ffcf3f" stroke-width="2.600" d="M-11-7Q0 26 11-7"/><circle cx="0" cy="13" r="5.500" fill="#ffcf3f"/>`;
    else this.deco.innerHTML = `<path fill="none" stroke="#bfeae2" stroke-width="3" stroke-linecap="round" d="M-15 34Q0 44 15 34"/>`;
    // head
    const hs = .92, tr = `translate(${Math.sin(p.tilt * Math.PI / 180) * 34} ${-51 + sh * .25 + (1 - Math.cos(p.tilt * Math.PI / 180)) * 18}) rotate(${p.tilt}) scale(${hs})`;
    this.head.back.setAttribute('transform', tr); this.head.front.setAttribute('transform', tr);
    this.head.draw(t, talking, { turn: p.turn, up: p.up, smile: p.smile, open: p.open ?? undefined, close: p.close, look: p.look, brow: p.up > .3 ? .6 : undefined });
    // arms
    for (const [A, ax, tg, dir, s] of [[this.al, sL, p.l, p.el, -1], [this.ar, sR, p.r, p.er, 1]]) {
      const ay = 7 + sh, [ex, ey, hx, hy] = reach(ax, ay, tg[0], tg[1], 64, 60, dir);
      A.u.setAttribute('d', `M${ax} ${ay}L${ex} ${ey}`); A.d.setAttribute('d', `M${ex} ${ey}L${hx} ${hy}`);
      A.sl.setAttribute('d', `M${ax} ${ay}L${ax + (ex - ax) * .5} ${ay + (ey - ay) * .5}`);
      const an = Math.atan2(hy - ey, hx - ex) * 180 / Math.PI - 90; A.h.setAttribute('transform', `translate(${hx} ${hy}) rotate(${an})`);
      A.th.setAttribute('transform', `translate(${s * -7.500} 1) rotate(${s * 28})`);
    }
    const lift = Math.max(0, -p.jump); this.shadow.setAttribute('rx', (seat ? 78 : 66) - lift); this.shadow.setAttribute('cx', 150 + px * .6); this.shadow.setAttribute('opacity', .2 - lift * .004);
  }
}

// ---- close-up of a coach for talking and for face exercises
class Bust {
  constructor(coach, opt = {}) {
    const c = LOOKS[coach]; this.head = new Head(coach); this.t = 0; this.x = {}; this.cur = {};
    const s = this.svg = svg('svg', { viewBox: opt.view || '-80 -74 160 164', class: 'bust', role: 'img', 'aria-label': COACH[coach].name });
    const sh = svg('g'); sh.innerHTML = `<path fill="${c.shade}" d="M-13 26H13V58Q0 70-13 58Z"/><path fill="${c.top}" d="M-15 50C-40 55-66 60-72 92H72C66 60 40 55 15 50Q0 66-15 50Z"/><path fill="${c.topD}" d="M72 92C66 60 40 55 15 50Q42 64 44 92Z"/>${coach === 'mujgan' ? '<path fill="#ffd0dd" d="M-15 50L-2 92H2L15 50L24 53L10 92H-10L-24 53Z"/>' : coach === 'ates' ? '<path fill="none" stroke="#ffcf3f" stroke-width="3" d="M-14 52Q0 90 14 52"/>' : ''}`;
    this.g = svg('g'); this.g.append(this.head.back, sh, this.head.front); s.append(this.g);
    this.head.draw(0, false);
  }
  set(x) { this.x = x || {}; }
  tick(dt, talking) {
    this.t += dt; const nod = Math.sin(this.t / 1300);
    for (const k of new Set([...Object.keys(this.x), ...Object.keys(this.cur)])) { const to = this.x[k], from = this.cur[k] ?? (k === 'smile' ? .8 : k === 'w' ? 11 : 0); if (to === undefined) { delete this.cur[k]; continue; } this.cur[k] = from + (to - from) * Math.min(1, dt / 160); }
    this.head.draw(this.t, talking, this.cur);
    const tr = `rotate(${nod * 1.4 + (this.cur.roll || 0)} 0 50) translate(0 ${nod * .7 + (talking ? Math.sin(this.t / 170) * .8 : 0)})`;
    this.head.front.setAttribute('transform', tr); this.head.back.setAttribute('transform', tr);
  }
}

// ---- the movements themselves
const flip = p => { const o = { ...p }, m = a => a && [-a[0], a[1]]; if (p.l || p.r) { o.l = m(p.r) || [-REST.r[0], REST.r[1]]; o.r = m(p.l) || [-REST.l[0], REST.l[1]]; } if (p.fl || p.fr) { o.fl = m(p.fr) || REST.fl; o.fr = m(p.fl) || REST.fr; } if (p.kl || p.kr) { o.kl = m(p.kr) || null; o.kr = m(p.kl) || null; } for (const k of ['lean', 'tilt', 'turn', 'x', 'look']) if (p[k]) o[k] = -p[k]; if (p.el || p.er) { o.el = p.er ? -p.er : REST.el; o.er = p.el ? -p.el : REST.er; } return o; };
const SEAT = { y: 90, fl: [-26, 0], fr: [26, 0], kl: [-28, -104], kr: [28, -104], l: [-33, 114], r: [33, 114] };
const MOVES = {
  kopru: { base: { l: [14, 8], r: [-14, 8], el: 1, er: -1 }, keys: [{ d: 420 }, { d: 420, l: [15, 15], r: [-15, 15], sh: -1 }] },
  kol: { base: { smile: 1 }, keys: [{ d: 700, l: [-30, -112], r: [30, -112], el: -1, er: 1, up: .4 }, { d: 180, l: [-30, -112], r: [30, -112], el: -1, er: 1, up: .4 }, { d: 700, l: [-60, 26], r: [60, 26], el: 1, er: -1 }] },
  omuz: { keys: [{ d: 420, sh: 0, shx: 0 }, { d: 420, sh: -13, shx: 4 }, { d: 420, sh: -8, shx: -8 }, { d: 420, sh: 5, shx: -5 }] },
  capraz: { legsFront: true, keys: [{ d: 520, l: [-52, 20], r: [52, 20] }, (() => { const a = { d: 520, y: -2, lean: 5, turn: .5, kl: [-10, -226], fl: [-16, -112], l: [-64, 30], el: 1, r: [-8, 78], er: -1 }; return a; })(), { d: 520, l: [-52, 20], r: [52, 20] }, flip({ d: 520, y: -2, lean: 5, turn: .5, kl: [-10, -226], fl: [-16, -112], l: [-64, 30], el: 1, r: [-8, 78], er: -1 })] },
  parmak: { base: { l: [-40, 78], r: [40, 78], el: 1, er: -1 }, keys: [{ d: 800, heel: 0 }, { d: 350, heel: 17, up: .3 }, { d: 700, heel: 17, up: .3 }] },
  sicra: { base: { l: [-52, 92], r: [52, 92] }, keys: [{ d: 190, y: 12, jump: 0 }, { d: 190, y: 0, jump: -12, heel: 6, l: [-58, 80], r: [58, 80] }] },
  salla: { base: { fl: [-32, 0], fr: [32, 0] }, keys: [{ d: 800, turn: -.9, x: -9, l: [-88, 62], r: [-14, 66], er: 1, lean: -3 }, { d: 800, turn: .9, x: 9, l: [14, 66], el: -1, r: [88, 62], lean: 3 }] },
  yana: { base: { fl: [-34, 0], fr: [34, 0] }, keys: [{ d: 1100, l: [-50, 100], r: [50, 100] }, { d: 900, lean: 17, tilt: 8, x: -10, l: [2, -88], el: -1, r: [44, 92], close: .2 }, { d: 1100, l: [-50, 100], r: [50, 100] }, flip({ d: 900, lean: 17, tilt: 8, x: -10, l: [2, -88], el: -1, r: [44, 92], close: .2 })] },
  karin: { base: { l: [-10, 84], r: [10, 84], el: 1, er: -1, close: 1, smile: .5 }, keys: [{ d: 4000, belly: 0, sh: 1 }, { d: 5500, belly: 13, sh: -2 }] },
  // desk
  boyun: { seat: true, legsFront: true, base: { ...SEAT, close: 1 }, keys: [{ d: 1500 }, { d: 3600, tilt: 26, r: [22, -76], er: 1 }, { d: 1500 }, flip({ d: 3600, tilt: 26, r: [22, -76], er: 1 })].map(k => ({ l: SEAT.l, r: SEAT.r, ...k })) },
  kurek: { seat: true, legsFront: true, base: { ...SEAT }, keys: [{ d: 1100, l: [-26, -14], r: [26, -14], el: 1, er: -1 }, { d: 1100, l: [-76, -34], r: [76, -34], el: -1, er: 1, shx: -7, sh: 2, up: .4 }, { d: 900, l: [-76, -34], r: [76, -34], el: -1, er: 1, shx: -7, sh: 2, up: .4 }].map(k => ({ ...k, el: -1, er: 1 })) },
  donus: { seat: true, legsFront: true, base: { ...SEAT }, keys: [{ d: 1200 }, { d: 2600, turn: 1, look: 1, l: [38, 74], el: -1, r: [56, 86], shx: 6 }, { d: 1200 }, { d: 2600, turn: -1, look: -1, r: [-38, 74], er: 1, l: [-56, 86], shx: 6 }] },
  bilek: { seat: true, legsFront: true, base: { ...SEAT }, keys: [{ d: 260, l: [-46, 66], r: [46, 66] }, { d: 260, l: [-37, 57], r: [37, 57] }, { d: 260, l: [-28, 66], r: [28, 66] }, { d: 260, l: [-37, 75], r: [37, 75] }] },
  kalk: { legsFront: true, base: {}, keys: [{ d: 1000, l: [-20, 34], r: [20, 34] }, { d: 500, y: 78, lean: 0, l: [-14, 26], r: [14, 26], kl: [-34, -104], kr: [34, -104] }, { d: 1000, y: 82, l: [-14, 26], r: [14, 26], kl: [-34, -102], kr: [34, -102] }].map(k => ({ kl: [-24, -112], kr: [24, -112], ...k })) },
  uzan: { base: {}, keys: [{ d: 1300, l: [-46, 90], r: [46, 90] }, { d: 1500, l: [-24, -106], r: [24, -106], el: -1, er: 1, heel: 9, up: .6, sh: -5 }, { d: 1200, l: [-24, -106], r: [24, -106], el: -1, er: 1, heel: 9, up: .6, sh: -5 }] },
  goz: { seat: true, legsFront: true, base: { ...SEAT }, keys: [{ d: 1800, look: 0 }, { d: 2600, turn: .7, look: 1 }, { d: 2600, turn: -.7, look: -1 }, { d: 2200, close: 1 }, { d: 600, close: 1 }] },
  // cream
  kremKol: { base: {}, keys: [{ d: 900, l: [-58, 108], r: [-54, 84], er: -1 }, { d: 450, l: [-58, 108], r: [-38, 12], er: -1 }, { d: 900, l: [-58, 108], r: [-54, 84], er: -1 }, { d: 700, l: [-58, 108], r: [-38, 12], er: -1 }, { d: 900, l: [54, 84], el: 1, r: [58, 108] }, { d: 450, l: [38, 12], el: 1, r: [58, 108] }, { d: 900, l: [54, 84], el: 1, r: [58, 108] }, { d: 700, l: [38, 12], el: 1, r: [58, 108] }] },
  kremKarin: { keys: [{ d: 450, l: [-44, 100], r: [16, 76] }, { d: 450, l: [-44, 100], r: [4, 64] }, { d: 450, l: [-44, 100], r: [-10, 76] }, { d: 450, l: [-44, 100], r: [4, 90] }] },
  kremBacak: { seat: true, legsFront: true, base: { ...SEAT, lean: -4, up: -.6, kl: [-62, -108], fl: [14, -100], l: [-34, 92] }, keys: [{ d: 1100, r: [10, 84] }, { d: 500, r: [-38, 80] }] },
  selam: { keys: [{ d: 380, r: [62, -58], er: 1, tilt: 4, smile: 1 }, { d: 380, r: [88, -44], er: 1, tilt: 4, smile: 1 }] },
  dur: null
};
