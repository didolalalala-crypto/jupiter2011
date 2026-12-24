'use strict';
// The coaches' faces and shoulders, all in SVG. Their bodies are in body.js, what they do in moves.js.

const LOOKS = {
  nil: { skin: '#f0c3a0', shade: '#dca37d', lip: '#d9776f', line: '#9c4742', top: '#2f9a94', topD: '#247c78', pants: '#17505c', pantsD: '#0f3b45', shoe: '#f0c3a0', hair: '#2a1c1a', hairL: '#4a302b', iris: '#2b6b63', mat: '#7fc4bd' },
  ates: { skin: '#cd9064', shade: '#b3764c', lip: '#b0665a', line: '#6b332b', top: '#ff6b47', topD: '#dc5030', pants: '#22384a', pantsD: '#172938', shoe: '#ffffff', hair: '#1d1512', hairL: '#3a2a22', iris: '#4a2a18', mat: '#ffc2a8' },
  defne: { skin: '#94603f', shade: '#784a2e', lip: '#a8514f', line: '#5d2325', top: '#f6f7f4', topD: '#d5dcda', pants: '#3f74b5', pantsD: '#2f5b92', shoe: '#ffcf3f', hair: '#1a1416', hairL: '#3b2b2e', iris: '#3a2014', mat: '#a9c6ea' },
  mujgan: { skin: '#f4cfb2', shade: '#e0ad8b', lip: '#d8234a', line: '#8c0f2c', top: '#e0457b', topD: '#bb2f61', pants: '#e0457b', pantsD: '#bb2f61', shoe: '#ffd0dd', hair: '#a63a26', hairL: '#c9583c', iris: '#3d6b46', mat: '#ffc4d6' },
  chad: { skin: '#e3ab80', shade: '#c78b60', lip: '#c47a68', line: '#7d4236', top: '#3f9b57', topD: '#2f7a43', pants: '#262c33', pantsD: '#181c21', shoe: '#ffffff', hair: '#7d5230', hairL: '#a8763f', iris: '#2f6fb0', mat: '#a9dcb6' },
  bestie: { skin: '#cb8d66', shade: '#ae714d', lip: '#d4557a', line: '#7d2340', top: '#a47be0', topD: '#8659c6', pants: '#a47be0', pantsD: '#8659c6', shoe: '#ffffff', hair: '#43261d', hairL: '#8a5236', iris: '#6b4a1e', mat: '#d9c8f5' }
};

// ---- heads: drawn around (0,0), about 80 units tall
const HEAD = {
  nil: {
    // loose, and tied up for moves seen from the side, where it would hang on the mat (see Figure.place)
    back: c => `<g class="loose"><path fill="${c.hair}" d="M-39-10C-47-62 47-62 39-10C43 16 56 44 46 84C24 100-24 100-46 84C-56 44-43 16-39-10Z"/>
      <path fill="${c.hairL}" d="M-40 30C-50 52-46 70-40 84C-34 78-36 50-32 30Z"/></g>
      <g class="tied" style="display:none"><path fill="${c.hair}" d="M-37-4C-46-58 45-58 37-4C36 8 33 16 30 20L-31 22C-35 14-37 6-37-4Z"/><circle cx="-37" cy="-37" r="18" fill="${c.hair}"/><path fill="none" stroke="${c.hairL}" stroke-width="3" stroke-linecap="round" d="M-49-42C-46-51-34-53-27-46M-48-33C-42-41-32-41-26-34"/><path fill="none" stroke="#7fc4bd" stroke-width="5" stroke-linecap="round" d="M-33-20C-28-22-23-26-21-31"/></g>`,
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
  },
  chad: {
    face: 'M-33-8C-33-45 33-45 33-8C33 9 29 28 18 37C10 43.500-10 43.500-18 37C-29 28-33 9-33-8Z',
    back: c => `<path fill="${c.topD}" d="M-34-6C-46 6-40 26-22 26H22C40 26 46 6 34-6Z"/><path fill="${c.hair}" d="M-35 2C-41-46 41-46 35 2L31 14L-31 14Z"/>`,
    beard: c => `<path fill="${c.hair}" opacity=".3" d="M-33 0C-32 20-26 32-18 37C-10 43.500 10 43.500 18 37C26 32 32 20 33 0C30 12 24 18 17 18C9 14-9 14-17 18C-24 18-30 12-33 0Z"/>`,
    front: c => `<path fill="${c.hair}" d="M-35-4C-37-16-35-24-32-28L-29-10ZM35-4C37-16 35-24 32-28L29-10Z"/>
      <path fill="${c.top}" d="M-37-17C-38-68 38-68 37-17C18-26-18-26-37-17Z"/><path fill="${c.topD}" d="M10-54.500C34-50 38-30 37-17C31-20 25-21.700 18-22.700C22-36 20-48 10-54.500Z"/>
      <path fill="${c.hair}" d="M-15-23.500C-13-39 13-39 15-23.500C6-25-6-25-15-23.500Z"/><path fill="${c.hairL}" d="M-9-25C-8-33 0-35 4-34C0-31-3-28-3-25.200Z"/><path fill="none" stroke="#fff" stroke-width="3" stroke-linecap="round" d="M-15.500-21.500C-6-24 6-24 15.500-21.500"/><circle cy="-55" r="3" fill="${c.topD}"/>`
  },
  bestie: {
    back: c => `<g class="tail"><path fill="${c.hair}" d="M2-46C18-84 70-74 66-24C64 8 50 30 58 62C38 52 32 22 35-4C36-28 22-38 2-46Z"/><path fill="${c.hairL}" d="M24-60C52-64 60-36 54-10C50 10 46 26 50 46C40 34 40 14 43-6C46-30 42-48 24-60Z"/></g><path fill="${c.hair}" d="M-36 2C-43-52 43-52 36 2L32 12L-32 12Z"/>`,
    front: c => `<path fill="${c.hair}" d="M-35 3C-42-52 42-52 35 3C34-13 26-29 4-33C-16-30-32-16-35 3Z"/><path fill="none" stroke="${c.hairL}" stroke-width="2.200" stroke-linecap="round" d="M-29-14C-24-30-10-42 4-45M-20-26C-14-35-4-41 6-44M28-14C25-28 17-38 9-44"/>
      <ellipse cx="9" cy="-49" rx="13" ry="8.500" fill="#ffd0f0"/><path fill="none" stroke="#e79fd0" stroke-width="2" stroke-linecap="round" d="M1-52Q3-47 1-44M9-56V-42M17-53Q15-48 18-45"/>`,
    extra: () => `<g fill="none" stroke="#ffcf3f" stroke-width="2.600"><circle cx="-34" cy="20" r="6"/><circle cx="34" cy="20" r="6"/></g><g fill="#8a4c30" opacity=".5"><circle cx="-17" cy="11" r="1"/><circle cx="-22" cy="13.500" r="1"/><circle cx="-13" cy="14.500" r="1"/><circle cx="17" cy="11" r="1"/><circle cx="22" cy="13.500" r="1"/><circle cx="13" cy="14.500" r="1"/></g>`
  }
};

// One mouth for every sound. o: how far open, w: half width, r: rounding (oh, oo), s: smile. Drawn around (0,0).
// Returns the lips, the opening, the teeth and the tongue; all of them stay soft and round at any value.
const LIPS = { nil: [2.3, 3.2], ates: [1.1, 2], defne: [2.7, 3.6], mujgan: [2.6, 3.4], chad: [1.3, 2.3], bestie: [2.8, 3.8] };          // upper and lower lip thickness
function mouthShape(id, o, w, r, s) {
  const [U, T] = LIPS[id], W = w * (1 - .4 * r), c = -s * 2.5 * (1 - r * .7), u = s * 1.15 * (1 - r) - r * o * 3.4 - o * 1.2, b = u + .3 + o * 10.6, k = W * .56, f = n => +n.toFixed(2);
  const low = (B, E) => `C${f(W + E)} ${f(c + (B - c) * .6)} ${f(W * .66 + E * .5)} ${f(B)} 0 ${f(B)}C${f(-W * .66 - E * .5)} ${f(B)} ${f(-W - E)} ${f(c + (B - c) * .6)} ${f(-W - E)} ${f(c)}Z`;
  const edge = `M${f(-W)} ${f(c)}C${f(-k)} ${f(u + (u - c) * .3)} ${f(k)} ${f(u + (u - c) * .3)} ${f(W)} ${f(c)}`;
  return { lips: `M${f(-W - 1)} ${f(c)}C${f(-W * .62)} ${f(u - U * 1.05)} ${f(-W * .26)} ${f(u - U * (1.55 - r * .5))} 0 ${f(u - U * .92)}C${f(W * .26)} ${f(u - U * (1.55 - r * .5))} ${f(W * .62)} ${f(u - U * 1.05)} ${f(W + 1)} ${f(c)}` + low(b + T, 1), gap: edge + low(b, 0), line: `M${f(-W - .6)} ${f(c - .2)}C${f(-k)} ${f(u + (u - c) * .3)} ${f(k)} ${f(u + (u - c) * .3)} ${f(W + .6)} ${f(c - .2)}`, teeth: [f(u - 5 - r * 2), f(5.4 + Math.min(3.1, o * 5) - Math.max(0, c - u))], tongue: [f(b + .8), f(W * .6), f(1 + o * 3.6)], shine: f(b + T * .55), W };
}
let headNo = 0;

class Head {
  constructor(id) {
    this.id = id; const c = LOOKS[id], H = HEAD[id], old = id === 'mujgan', lash = !['ates', 'chad'].includes(id), brow = lash ? 2.8 : 4;
    this.back = svg('g'); this.front = svg('g');
    this.back.innerHTML = H.back(c);
    const eye = s => `<g class="eye" transform="translate(${13.5 * s} 2)"><ellipse rx="6.400" ry="5.200" fill="#fff"/><g class="iris"><circle r="4.300" fill="${c.iris}"/><circle r="2.500" fill="#130d0b"/><circle cx="1.500" cy="-1.600" r="1.500" fill="#fff"/><circle cx="-1.600" cy="1.600" r=".8" fill="#fff" opacity=".7"/></g><path class="lid" fill="${id === 'mujgan' ? '#5bb5c9' : c.shade}" d="M-7.200 1C-6-7.500 6-7.500 7.200 1C4-3.600-4-3.600-7.200 1Z"/><path fill="none" stroke="#1d1310" stroke-width="${lash ? 1.9 : 1.4}" stroke-linecap="round" d="M-6.800 0C-4-5.600 4-5.600 6.800 0${lash ? `M${6.6 * s} -.5l${3 * s}-2.600` : ''}"/></g>
      <path class="shut" fill="none" stroke="#1d1310" stroke-width="2" stroke-linecap="round" opacity="0" d="M${13.5 * s - 6.5} 2q6.500 4.500 13 0"/>`;
    this.front.innerHTML = `<g fill="${c.shade}"><ellipse cx="-32.500" cy="5" rx="5" ry="8"/><ellipse cx="32.500" cy="5" rx="5" ry="8"/></g>
      <path fill="${c.skin}" d="${H.face || 'M-32-8C-32-44 32-44 32-8C32 20 17 42 0 42C-17 42-32 20-32-8Z'}"/>
      <path fill="${c.shade}" opacity=".42" d="M20-33C36-22 36 12 19 32C12 40 6 42 0 42C17 34 25 14 25-6C25-17 23-26 20-33Z"/><path fill="${c.shade}" opacity=".38" d="M-31-14C-28-34 28-34 31-14C20-25-20-25-31-14Z"/>
      ${H.beard ? H.beard(c) : ''}
      <g class="feat"><g class="cheeks" fill="${old ? '#ee7f7a' : c.lip}" opacity="${old ? .42 : .2}"><ellipse cx="-20" cy="15" rx="7" ry="4.500"/><ellipse cx="20" cy="15" rx="7" ry="4.500"/></g>
      ${eye(-1)}${eye(1)}
      <g class="brows" fill="none" stroke="${id === 'mujgan' ? '#7c2a1c' : c.hair}" stroke-width="${brow}" stroke-linecap="round"><path class="bl" d="M-21-9Q-14-13.500-6.500-9.500"/><path class="br" d="M21-9Q14-13.500 6.500-9.500"/></g>
      <path fill="none" stroke="${c.shade}" stroke-width="2.600" stroke-linecap="round" stroke-linejoin="round" d="M1.500 3Q4.500 11 3 13.500Q.5 15.500-2.500 14"/>
      <g class="mouth" transform="translate(0 25.500)"><clipPath id="${this.mid = 'mo' + ++headNo}"><path class="cp"/></clipPath><path class="m" fill="${c.lip}"/><path class="mi" fill="#571a24"/><g clip-path="url(#${this.mid})"><ellipse class="tg" fill="#e0727a"/><rect class="dn" x="-16" width="32" rx="2.500" fill="#fffdf8"/></g><path class="ln" fill="none" stroke="${c.line}" stroke-width="1.500" stroke-linecap="round"/><path class="sh" fill="none" stroke="#fff" stroke-opacity="${lash ? .3 : 0}" stroke-width="1.100" stroke-linecap="round"/></g></g>
      <g class="hf">${H.front(c)}</g>${H.extra ? `<g class="ex">${H.extra(c)}</g>` : ''}<g class="wear">${typeof WEAR !== 'undefined' ? wearArt(S.wear, id) : ''}</g>`;
    if (S.wear === 'shades' && id === 'defne') this.front.querySelector('.ex').style.display = 'none';
    const q = s => this.front.querySelector(s), qa = s => [...this.front.querySelectorAll(s)];
    this.el = { feat: q('.feat'), eyes: qa('.eye'), shut: qa('.shut'), iris: qa('.iris'), m: q('.m'), mi: q('.mi'), cp: q('.cp'), tg: q('.tg'), t: q('.dn'), ln: q('.ln'), sh: q('.sh'), tail: this.back.querySelector('.tail'), mouth: q('.mouth'), bl: q('.bl'), br: q('.br'), ex: q('.ex'), hf: q('.hf'), wear: q('.wear') };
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
    if (e.tail) e.tail.setAttribute('transform', `rotate(${(x.sway || 0) + Math.sin(t / 900) * 1.6} 9 -48)`);
    for (const i of e.iris) i.setAttribute('transform', `translate(${(x.look ?? 0) * 2.4} ${-(x.lookUp || 0) * 2})`);
    const br = -(x.brow ?? (this.talk * (.12 + M.o * .5) + (this.id === 'ates' ? 0 : 0))) * 4;
    e.bl.setAttribute('transform', `translate(0 ${br})`); e.br.setAttribute('transform', `translate(0 ${br})`);
    const q = mouthShape(this.id, clamp(M.o, 0, 1.15), M.w, clamp(M.r), M.s), shut = M.o < .05;
    e.m.setAttribute('d', q.lips); e.mi.setAttribute('d', q.gap); e.cp.setAttribute('d', q.gap); e.mi.style.opacity = shut ? 0 : 1;
    e.t.setAttribute('y', q.teeth[0]); e.t.setAttribute('height', Math.max(0, q.teeth[1])); e.tg.setAttribute('cy', q.tongue[0]); e.tg.setAttribute('rx', q.tongue[1]); e.tg.setAttribute('ry', q.tongue[2]);
    e.ln.setAttribute('d', q.line); e.ln.style.opacity = clamp(1 - M.o * 7); e.sh.setAttribute('d', `M${-q.W * .28} ${q.shine}Q0 ${q.shine + .9} ${q.W * .28} ${q.shine}`);
  }
}

// ---- close-up of a coach for talking and for face exercises
// neck, shoulders and what they wear; the lower edge is cut by the frame
function chest(id) {
  const c = LOOKS[id], W = { nil: 66, ates: 76, defne: 70, mujgan: 75, chad: 92, bestie: 67 }[id], n = { nil: 11.5, ates: 14.5, defne: 12, mujgan: 12.5, chad: 20, bestie: 11.5 }[id], y = id === 'chad' ? 47 : 53;
  const body = (g = 0) => `M${-n} 30L${-n - 1} ${y - 8}C${-n - 4} ${y}${-W * .55} ${y + 1}${-W * .78} ${y + 8 - g}C${-W} ${y + 14}${-W - 2} 76${-W - 3} 92H${W + 3}C${W + 2} 76 ${W} ${y + 14} ${W * .78} ${y + 8 - g}C${W * .55} ${y + 1} ${n + 4} ${y} ${n + 1} ${y - 8}L${n} 30Z`;
  const skin = `<path fill="${c.skin}" d="${body()}"/><path fill="${c.shade}" opacity=".5" d="M${W * .5} ${y + 3}C${W} ${y + 14} ${W + 2} 76 ${W + 3} 92H${W * .62}C${W * .66} 74 ${W * .62} ${y + 14} ${W * .5} ${y + 3}Z"/><path fill="${c.shade}" d="M${-n} 30Q0 58 ${n} 30L${n + 1} ${y - 10}Q0 ${y + 14}${-n - 1} ${y - 10}Z"/>`, dark = `<path fill="${c.topD}" d="M${W + 3} 92C${W + 2} 76 ${W} ${y + 14} ${W * .78} ${y + 8}L${W * .5} ${y + 2.500}C${W * .62} ${y + 14} ${W * .66} 78 ${W * .64} 92Z"/>`;
  const neckline = (w, d) => `M${-w} ${y + 1}Q0 ${y + d}${w} ${y + 1}`;
  if (id === 'ates' || id === 'defne') { const w = n + 6; return skin + `<path fill="${c.top}" d="M${-w} ${y - 1}Q0 ${y + 20} ${w} ${y - 1}C${W * .55} ${y} ${W * .6} ${y + 2} ${W * .78} ${y + 7}C${W} ${y + 14} ${W + 2} 76 ${W + 3} 92H${-W - 3}C${-W - 2} 76${-W} ${y + 14}${-W * .78} ${y + 7}C${-W * .6} ${y + 2}${-W * .55} ${y}${-w} ${y - 1}Z"/>` + dark + `<path fill="none" stroke="${c.topD}" stroke-width="3.500" d="M${-w + 1} ${y}Q0 ${y + 22} ${w - 1} ${y}"/>` + (id === 'ates' ? `<path fill="none" stroke="#ffcf3f" stroke-width="3" d="M${-w + 3} ${y + 2}Q0 97 ${w - 3} ${y + 2}"/>` : ''); }
  if (id === 'mujgan') return skin + `<path fill="#fff6ef" d="M-20 ${y - 2}Q0 ${y + 12} 20 ${y - 2}L18 92H-18Z"/><path fill="${c.top}" d="M-19 ${y - 6}C-24 ${y + 8}-14 76-9 92H${-W - 3}C${-W - 2} 76${-W} ${y + 14}${-W * .78} ${y + 7}C${-W * .6} ${y + 2}-26 ${y - 1}-19 ${y - 6}ZM19 ${y - 6}C24 ${y + 8} 14 76 9 92H${W + 3}C${W + 2} 76 ${W} ${y + 14} ${W * .78} ${y + 7}C${W * .6} ${y + 2} 26 ${y - 1} 19 ${y - 6}Z"/>` + dark + `<path fill="none" stroke="#fff" stroke-width="4" d="M${-W * .8} ${y + 7}C${-W * .72} ${y + 20}${-W * .74} 82${-W * .76} 92M${W * .8} ${y + 7}C${W * .72} ${y + 20} ${W * .74} 82 ${W * .76} 92"/><path fill="${c.topD}" d="M-19 ${y - 6}C-24 ${y + 8}-14 76-9 92L-3 92C-8 76-13 ${y + 10}-13 ${y - 1}ZM19 ${y - 6}C24 ${y + 8} 14 76 9 92L3 92C8 76 13 ${y + 10} 13 ${y - 1}Z"/>`;
  // straps and a low neckline
  const s0 = W * (id === 'chad' ? .4 : .5), s1 = W * (id === 'chad' ? .56 : .66), low = id === 'chad' ? 92 : id === 'nil' ? 78 : 80;
  return skin + `<path fill="none" stroke="${c.shade}" stroke-width="2.400" stroke-linecap="round" opacity=".8" d="M-9 ${y + 13}Q-22 ${y + 8}-34 ${y + 9}M9 ${y + 13}Q22 ${y + 8} 34 ${y + 9}"/><path fill="${c.top}" d="M${-s1} ${y + 3}C${-s1 + 5} ${y + 24}${-W * .8} 84${-W * .84} 92H${W * .84}C${W * .8} 84 ${s1 - 5} ${y + 24} ${s1} ${y + 3}L${s0} ${y + .5}C${s0 - 3} ${low - 6} 14 ${low} 0 ${low}C-14 ${low}${-s0 + 3} ${low - 6}${-s0} ${y + .5}Z"/><path fill="${c.topD}" d="M${W * .84} 92C${W * .8} 84 ${s1 - 5} ${y + 24} ${s1} ${y + 3}L${s1 - 6} ${y + 2}C${s1 - 14} ${y + 26} ${W * .58} 84 ${W * .56} 92Z"/>`;
}
class FlatBust {
  constructor(coach, opt = {}) {
    const c = LOOKS[coach]; this.head = new Head(coach); this.t = 0; this.x = {}; this.cur = {};
    const s = this.svg = svg('svg', { viewBox: opt.view || '-80 -74 160 164', class: 'bust', role: 'img', 'aria-label': COACH[coach].name });
    const sh = svg('g'); sh.innerHTML = chest(coach);
    this.g = svg('g'); this.g.append(this.head.back, sh, this.head.front); s.append(this.g);
    const up = this.head.back.querySelector('.tied'); if (up) { up.style.display = ''; up.previousElementSibling.style.display = 'none'; }          // River wears a bun, as in three dimensions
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
