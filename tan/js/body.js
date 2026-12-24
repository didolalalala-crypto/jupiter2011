'use strict';
// The coaches' bodies: six builds, seen from the front or from the side, on their feet, on a chair or on the mat.
// Hands and feet are given as places; elbows and knees follow by two-bone reach, so a planted foot never slides.
// Every limb is a tapered shape with a swell for its muscle and a darker side away from the light.

// widths in drawing units. sh shoulders, ch chest, wa waist, hi hips (half widths, from the front); nk neck
// up/lo upper and lower arm, th/ca thigh and calf: radius at both ends and how far the muscle swells
// F/B thickness in front of and behind the spine, seen from the side, at the heights KNOT (0 hip, 1 shoulder)
const KNOT = [-.14, 0, .14, .32, .5, .7, .86, 1];
const BODY = {
  nil: { sh: 32, ch: 27, wa: 20.5, hi: 27, nk: 8.2, up: [8.8, 6.8, 1], lo: [7, 4.8, 1], th: [16, 10.8, 2], ca: [10.6, 5.8, 2.5], F: [5, 11, 12, 11, 11, 16, 13, 7], B: [11, 17, 15, 9.5, 10, 12.500, 12, 8] },
  ates: { sh: 40, ch: 34, wa: 27, hi: 27, nk: 11, up: [12.500, 9, 2.500], lo: [9.6, 6.2, 1.500], th: [17, 12, 2.500], ca: [12, 6.8, 3], F: [6, 12, 13, 13, 14, 18, 15, 9], B: [11, 15, 14, 11, 12, 15, 15, 10] },
  defne: { sh: 35, ch: 30, wa: 26, hi: 31, nk: 9, up: [10.2, 8, 1], lo: [8.2, 5.4, 1], th: [18.500, 12, 2], ca: [11.800, 6.4, 2.500], F: [6, 13, 14, 13, 13, 18, 14, 8], B: [13, 19, 17, 11, 11, 13.500, 13, 8.500] },
  mujgan: { sh: 37, ch: 35, wa: 35, hi: 38, nk: 9.5, up: [12.500, 10.500, 1], lo: [10.500, 7, 1], th: [21, 15, 2], ca: [14, 8, 2], F: [9, 17, 20, 21, 21, 23, 16, 9], B: [15, 22, 20, 14, 14, 16, 15, 10] },
  chad: { sh: 50, ch: 44, wa: 29, hi: 28, nk: 15, up: [17, 12, 6], lo: [13, 7.4, 4.500], th: [21, 13.500, 5], ca: [13.500, 7.2, 5], F: [6, 13, 14, 14, 17, 26, 20, 12], B: [12, 17, 15, 12, 15, 21, 20, 13] },
  bestie: { sh: 33.500, ch: 28, wa: 21, hi: 34, nk: 8.4, up: [9.4, 7.2, 1.500], lo: [7.4, 5, 1], th: [21, 11.800, 3], ca: [12, 6, 3], F: [5, 11.500, 11.500, 10.500, 11, 17, 13, 7.500], B: [16, 24, 19, 10, 9.500, 12.500, 12, 8] }
};
// clothes: arm and leg bare, short, long or tight · the top's reach and the waistband's height along the spine
const FIT = {
  nil: { top: 'tank', arm: 'bare', leg: 'tight', foot: 'bare', from: .12, to: .93, band: .22 }, ates: { top: 'tee', arm: 'short', leg: 'short', foot: 'shoe', from: -.03, to: 1, band: .1 },
  defne: { top: 'tee', arm: 'short', leg: 'long', foot: 'shoe', from: -.03, to: 1, band: .1 }, mujgan: { top: 'jacket', arm: 'long', leg: 'long', foot: 'slip', from: .02, to: 1.02, band: .1 },
  chad: { top: 'stringer', arm: 'bare', leg: 'short', foot: 'shoe', from: .05, to: .9, band: .14 }, bestie: { top: 'crop', arm: 'bare', leg: 'tight', foot: 'shoe', from: .58, to: .92, band: .4 }
};
const n1 = v => Math.round(v * 10) / 10, pt = p => n1(p[0]) + ' ' + n1(p[1]), between = (a, b, k) => [a[0] + (b[0] - a[0]) * k, a[1] + (b[1] - a[1]) * k];

// ---- two-bone reach: where the elbow or knee goes for a hand or foot target
function reach(ax, ay, tx, ty, l1, l2, dir) {
  let dx = tx - ax, dy = ty - ay, d = Math.hypot(dx, dy) || 1; const max = l1 + l2 - .5;
  if (d > max) { tx = ax + dx / d * max; ty = ay + dy / d * max; dx = tx - ax; dy = ty - ay; d = max; }
  const min = Math.abs(l1 - l2) + 1; if (d < min) d = min;
  const a = (l1 * l1 - l2 * l2 + d * d) / (2 * d), hh = Math.sqrt(Math.max(0, l1 * l1 - a * a)), ux = dx / d, uy = dy / d;
  return [ax + ux * a - uy * hh * dir, ay + uy * a + ux * hh * dir, tx, ty];
}
// a tapered limb from a to b; sl and sr swell its left and right side (left when looking from a to b)
function limb(a, b, ra, rb, sl = 0, sr = 0) {
  const dx = b[0] - a[0], dy = b[1] - a[1], L = Math.hypot(dx, dy) || 1, nx = dy / L, ny = -dx / L, p = (q, r) => [q[0] + nx * r, q[1] + ny * r], c = between(a, b, .4), m = ra * .55 + rb * .45;
  return `M${pt(p(a, ra))}Q${pt(p(c, m + sl * 1.6))} ${pt(p(b, rb))}A${n1(rb)} ${n1(rb)} 0 0 1 ${pt(p(b, -rb))}Q${pt(p(c, -m - sr * 1.6))} ${pt(p(a, -ra))}A${n1(ra)} ${n1(ra)} 0 0 1 ${pt(p(a, ra))}Z`;
}
// its darker side: the one that looks right and down
function limbShade(a, b, ra, rb, sl = 0, sr = 0) {
  const dx = b[0] - a[0], dy = b[1] - a[1], L = Math.hypot(dx, dy) || 1, nx = dy / L, ny = -dx / L, s = nx + ny * .55 > 0 ? 1 : -1, w = s > 0 ? sl : sr, p = (q, r) => [q[0] + nx * r * s, q[1] + ny * r * s], c = between(a, b, .4), m = ra * .55 + rb * .45, a1 = between(a, b, .04);
  return `M${pt(p(a1, ra * .42))}Q${pt(p(c, m * .36))} ${pt(p(b, rb * .2))}L${pt(p(b, rb))}Q${pt(p(c, m + w * 1.6))} ${pt(p(a1, ra))}Z`;
}
// a smooth closed line through points
function smooth(P) { const n = P.length; let d = 'M' + pt(P[0]); for (let i = 0; i < n; i++) { const a = P[(i + n - 1) % n], b = P[i], c = P[(i + 1) % n], e = P[(i + 2) % n]; d += `C${pt([b[0] + (c[0] - a[0]) / 6, b[1] + (c[1] - a[1]) / 6])} ${pt([c[0] - (e[0] - b[0]) / 6, c[1] - (e[1] - b[1]) / 6])} ${pt(c)}`; } return d + 'Z'; }
const along = (A, t) => { t = Math.max(KNOT[0], Math.min(1.04, t)); let i = 0; while (i < KNOT.length - 2 && t > KNOT[i + 1]) i++; const k = (t - KNOT[i]) / (KNOT[i + 1] - KNOT[i]); return A[i] + (A[i + 1] - A[i]) * k; };
const aim = d => [Math.sin(d * Math.PI / 180), -Math.cos(d * Math.PI / 180)];                    // degrees from straight up, forward is positive

// Front poses: x,y pelvis shift · lean/tilt degrees · sh shoulder lift · turn -1..1 · l,r hands (from the chest) · fl,fr feet (from the ground)
// kl,kr knee positions when the leg points at the viewer · heel lifted heels · belly breath · fist closed hands
const REST = { x: 0, y: 0, lean: 0, tilt: 0, sh: 0, shx: 0, turn: 0, up: 0, l: [-45, 126], r: [45, 126], el: 1, er: -1, fl: [-23, 0], fr: [23, 0], kl: null, kr: null, heel: 0, belly: 0, jump: 0, smile: .9, open: null, close: 0, look: 0, fist: 0 };
// Side poses, facing right with the ground at 0: H hip · a the trunk's angle · cv its curve · nk the neck's angle, hd the face's tilt
// n is the near side and f the far one: hn,hf hands · en,ef elbows' bend · fn,ff ankles · kn,kf knees' bend · tn,tf feet, degrees from flat
const SIDE = { H: [0, -196], a: 0, cv: 0, nk: 6, hd: 0, hn: [6, -200], hf: [12, -202], en: 1, ef: 1, fn: [3, -13], ff: [-7, -13], kn: -1, kf: -1, tn: 0, tf: 0, smile: .9, open: null, close: 0, look: .5, up: 0, jump: 0, palm: 0 };
const mix = (a, b, k) => typeof a === 'number' && typeof b === 'number' ? a + (b - a) * k : Array.isArray(a) && Array.isArray(b) ? a.map((v, i) => v + (b[i] - v) * k) : (k < .5 ? a : b);
const mixPose = (a, b, k) => { const o = {}; for (const i in b) o[i] = i in a ? mix(a[i], b[i], k) : b[i]; return o; };
const ease = k => .5 - Math.cos(Math.PI * Math.min(1, Math.max(0, k))) / 2;

class FlatFigure {
  constructor(coach, opt = {}) {
    this.coach = coach; this.c = LOOKS[coach]; this.b = BODY[coach]; this.fit = FIT[coach]; this.opt = opt; this.el = {}; this.sway = 0; this.swayV = 0; this.lastX = 0;
    const s = this.svg = svg('svg', { class: 'figure', role: 'img', preserveAspectRatio: 'xMidYMax meet', 'aria-label': opt.label || _t('Your coach showing the movement') });
    s.innerHTML = '<g class="floor"></g><g class="front"><g class="chair"></g><g class="legs"></g><g class="body"></g><g class="legsF"></g></g><g class="side" style="display:none"><g class="farArm"></g><g class="farLeg"></g><g class="trunk"></g><g class="nearLeg"></g><g class="face"></g><g class="nearArm"></g></g>';
    this.g = {}; for (const k of ['floor', 'front', 'chair', 'legs', 'body', 'legsF', 'side', 'farArm', 'farLeg', 'trunk', 'nearLeg', 'face', 'nearArm']) this.g[k] = s.querySelector('.' + k);
    this.head = new Head(coach); this.pose = { ...REST }; this.move = null; this.clock = 0; this.moveT = 0; this.from = null; this.blend = 1; this.speed = 1; this.paused = false; this.fade = 1; this.place(); this.draw(0);
  }
  // one path, made the first time it is asked for
  path(id, g, d, fill, x) { let e = this.el[id]; if (!e) { e = this.el[id] = svg('path', { fill, ...x }); this.g[g].append(e); } e.setAttribute('d', d); return e; }
  setMove(m) {
    const was = this.move && this.move.view, now = m && m.view; this.from = was === now ? { ...this.pose } : null; this.blend = 0; this.move = m; this.moveT = 0; if (was !== now) this.fade = 0; this.place();
  }
  // which side we see, how much of the room, and what stands on the floor
  place() {
    const m = this.move, side = !!m && m.view === 'side', c = this.c; this.side = side; this.g.front.style.display = side ? 'none' : ''; this.g.side.style.display = side ? '' : 'none';
    this.svg.classList.toggle('low', !!(m && m.floor)); const tied = this.head.back.querySelector('.tied'); if (tied) { tied.style.display = this.side ? '' : 'none'; tied.previousElementSibling.style.display = this.side ? 'none' : ''; } this.svg.setAttribute('viewBox', this.opt.view || (m && m.box) || (side ? m.floor ? '-232 -262 464 286' : '-150 -496 300 518' : '-150 -500 300 522'));
    const mat = m && m.floor ? `<path fill="${c.mat}" d="M-214 3L-196-10H192L212 3Q216 13 204 13H-206Q-218 13-214 3Z"/><path fill="#000" opacity=".13" d="M-216 5Q-214 13-206 13H204Q214 13 212 5Z"/>` : '';
    const seat = m && m.prop === 'bench' ? '<g><path stroke="#c98f4b" stroke-width="9" stroke-linecap="round" d="M-150-104L-158-3M-78-104L-72-3"/><rect x="-164" y="-116" width="98" height="16" rx="8" fill="#e9b872"/><rect x="-168" y="-236" width="14" height="128" rx="7" fill="#dca45c"/></g>' : '';
    this.g.floor.innerHTML = mat + '<ellipse class="shadow" cx="0" cy="3" rx="70" ry="8" fill="#000" opacity=".18"/>' + seat; this.shadow = this.g.floor.querySelector('.shadow');
    this.g.chair.innerHTML = m && m.seat ? '<rect x="-46" y="-250" width="92" height="16" rx="8" fill="#e9b872"/><path stroke="#c98f4b" stroke-width="9" stroke-linecap="round" d="M-38-240V-4M38-240V-4M-44-108L-52-3M44-108L52-3"/><rect x="-52" y="-122" width="104" height="18" rx="9" fill="#e9b872"/>' : '';
    const into = m && m.legsFront ? this.g.legsF : this.g.legs; for (const k in this.el) if (/^[LR]-/.test(k)) into.append(this.el[k]);
  }
  at(ms) {                                         // pose of the current movement at a time
    const m = this.move, R = this.side ? SIDE : REST; if (!m) return { ...REST, belly: Math.sin(ms / 900) * 1.2, sh: Math.sin(ms / 900) * -1, x: Math.sin(ms / 2600) * 2, tilt: Math.sin(ms / 3100) * 1.5 };
    const base = { ...R, ...(m.base || {}) }, K = m.keys, tot = K.reduce((a, k) => a + k.d, 0); let t = ms % tot, i = 0;
    while (t > K[i].d) { t -= K[i].d; i = (i + 1) % K.length; }
    const a = { ...base, ...K[i] }, b = { ...base, ...K[(i + 1) % K.length] }, k = t / K[i].d; this.key = i; return mixPose(a, b, K[i].snap ? 1 - Math.pow(1 - k, 3) : m.linear ? k : ease(k));
  }
  tick(dt, talking) {
    if (!this.paused) { this.clock += dt; this.moveT += dt * this.speed; }
    let p = this.at(this.moveT); if (this.from) { this.blend += dt / 450; if (this.blend >= 1) this.from = null; else p = mixPose(this.from, p, ease(this.blend)); }
    if (this.fade < 1) { this.fade = Math.min(1, this.fade + dt / 260); this.svg.style.opacity = this.fade; }
    // what hangs loose follows a little late
    const x = this.side ? p.H[0] + p.a * 1.2 : p.x * 2 + p.lean * 2 + (p.jump || 0) * .8; this.swayV += ((this.lastX - x) * 1.1 - this.sway * .05 - this.swayV * .16) * Math.min(2, dt / 16); this.sway = Math.max(-26, Math.min(26, this.sway + this.swayV * Math.min(2, dt / 16) * .3)); this.lastX = x;
    this.pose = p; this.draw(this.clock, talking);
  }
  draw(t, talking) { this.side ? this.drawSide(t, talking) : this.drawFront(t, talking); }

  // ---- limbs, the same for both views. far: the side away from the viewer is darker
  leg(id, g, hip, knee, ankle, foot, far, swell) {
    const c = this.c, b = this.b, f = this.fit, skin = far ? c.shade : c.skin, dark = far ? mixHex(c.shade, '#1a0e0a', .16) : c.shade, cloth = far ? c.pantsD : c.pants, clothD = far ? mixHex(c.pantsD, '#05080c', .22) : c.pantsD, [r0, r1, rs] = b.th, [q0, q1, qs] = b.ca, near = foot.near || 0, k1 = r1 + near * 3, [tl, tr, cl, cr] = swell(rs, qs);
    const L = (n, a, z, ra, rz, sl, sr, col, sh) => { this.path(id + n, g, limb(a, z, ra, rz, sl, sr), col); if (sh) this.path(id + n + 's', g, limbShade(a, z, ra, rz, sl, sr), sh); };
    if (f.leg === 'short') { L('-calf', knee, ankle, q0 + near * 2, q1, cl, cr, skin, dark); this.foot(id, g, ankle, foot, far); L('-thigh', hip, knee, r0, k1, tl, tr, skin, dark); L('-short', hip, between(hip, knee, .66), r0 + 2.5, r1 + 6 + near * 3, tl, tr, cloth, clothD); }
    else if (f.leg === 'tight') { this.path(id + '-ank', g, limb(between(knee, ankle, .6), ankle, q1 + 1, q1), skin); this.foot(id, g, ankle, foot, far); L('-calf', knee, between(knee, ankle, .86), q0 + near * 2, q1 + .8, cl, cr, cloth, clothD); L('-thigh', hip, knee, r0, k1, tl, tr, cloth, clothD); }
    else { this.path(id + '-ank', g, limb(between(knee, ankle, .7), ankle, q1, q1), skin); this.foot(id, g, ankle, foot, far); L('-calf', knee, between(knee, ankle, .9), q0 + 2.5 + near * 2, q1 + 4.5, cl * .6, cr * .6, cloth, clothD); L('-thigh', hip, knee, r0 + 2, k1 + 2.5, tl, tr, cloth, clothD); if (this.coach === 'mujgan') { const s = near ? 0 : 1; this.path(id + '-str', g, `M${pt(between(hip, knee, .1))}L${pt(knee)}L${pt(between(knee, ankle, .88))}`, 'none', { stroke: '#fff', 'stroke-width': 3.5, 'stroke-linejoin': 'round' }).style.opacity = s * (far ? .55 : .95); } }
  }
  foot(id, g, a, f, far) {
    const c = this.c, kind = this.fit.foot, col = kind === 'bare' ? (far ? c.shade : c.skin) : far ? mixHex(c.shoe, '#5d6f78', .28) : c.shoe, tr = { transform: `translate(${pt(a)}) rotate(${n1(f.turn || 0)})` };
    if (f.side) {
      const d = kind === 'bare' ? 'M-6-7C-8 0-12 6-11 11Q-10 14-6 14H20Q28 14 26 9C22 4 12 3 6-7Z' : 'M-8-6C-9 1-13 5-13 10V13H27Q29 6 21 3C15 1 10-1 8-7Z';
      this.path(id + '-ft', g, d, col).setAttribute('transform', tr.transform); if (kind !== 'bare') { this.path(id + '-so', g, 'M-13 11.500H27.500Q28.500 17 23 17H-9Q-14 17-13 11.500Z', kind === 'slip' ? '#ff9db8' : far ? '#8fa3ab' : '#cfd9dc').setAttribute('transform', tr.transform); if (kind === 'slip') this.path(id + '-po', g, 'M14 0a7 7 0 1 0 .1 0Z', far ? '#e8c6d0' : '#fff').setAttribute('transform', tr.transform); else this.path(id + '-lc', g, 'M4-1L10 2M2.500 3L9 5.500', 'none', { stroke: far ? '#75878f' : c.shoe === '#ffffff' ? '#aab8bd' : '#d9a516', 'stroke-width': 1.8, 'stroke-linecap': 'round' }).setAttribute('transform', tr.transform); }
      return;
    }
    const o = f.out * 5, l = f.lift || 0, up = `translate(${pt(a)})`; this.path(id + '-ft', g, `M-7-6Q0-10 7-6L${10 + o} ${7 + l * .8}Q${13 + o} ${15 + l} ${5 + o} ${15 + l}H${-5 + o}Q${-13 + o} ${15 + l} ${-10 + o} ${7 + l * .8}Z`, col).setAttribute('transform', up);
    if (kind !== 'bare') { this.path(id + '-so', g, `M${-11 + o} ${10 + l}Q${o} ${14 + l} ${11 + o} ${10 + l}Q${13 + o} ${17 + l} ${5 + o} ${17 + l}H${-5 + o}Q${-13 + o} ${17 + l} ${-11 + o} ${10 + l}Z`, kind === 'slip' ? '#ff9db8' : '#cfd9dc').setAttribute('transform', up); if (kind === 'slip') this.path(id + '-po', g, `M${o} ${-3 + l}a6.500 6.500 0 1 0 .1 0Z`, '#fff').setAttribute('transform', up); }
  }
  arm(id, g, sh, el, wr, hand, far, dir) {
    const c = this.c, b = this.b, f = this.fit, skin = far ? c.shade : c.skin, dark = far ? mixHex(c.shade, '#1a0e0a', .16) : c.shade, cloth = far ? c.topD : c.top, clothD = far ? mixHex(c.topD, '#05080c', .2) : c.topD, [u0, u1, us] = b.up, [l0, l1, ls] = b.lo, bi = dir > 0 ? [us, us * .3] : [us * .3, us], fo = dir > 0 ? [ls * .4, ls] : [ls, ls * .4];
    const L = (n, a, z, ra, rz, sl, sr, col, sd) => { this.path(id + n, g, limb(a, z, ra, rz, sl, sr), col); this.path(id + n + 's', g, limbShade(a, z, ra, rz, sl, sr), sd); };
    const an = Math.atan2(wr[1] - el[1], wr[0] - el[0]) * 180 / Math.PI - 90, H = this.path(id + '-hand', g, hand.flat ? 'M-7-3C-9 3-7 8-4 8H15Q20 8 18 4C12 2 9-1 6-5Z' : hand.fist ? 'M-8-3C-10 5-9 14-3 16H4C10 14 10 4 8-3Z' : 'M-5.500-3C-8 4-7.500 10-6 15Q-3 20 0 20Q4 20 6 14C7.500 9 7 3 5.500-3Z', skin), tr = `translate(${pt(wr)}) rotate(${n1(hand.flat ? hand.flat === true ? 0 : hand.flat : an)}) scale(${n1((l1 / 5.6) * .5 + .55)})`; H.setAttribute('transform', tr);
    this.path(id + '-th', g, hand.flat ? 'M0 0' : hand.fist ? 'M-7 7Q0 4 7 7' : `M${-4 * hand.s} 2Q${-11 * hand.s} 5 ${-9.5 * hand.s} 12`, 'none', { stroke: hand.fist ? dark : skin, 'stroke-width': hand.fist ? 2 : 4.6, 'stroke-linecap': 'round' }).setAttribute('transform', tr); this.el[id + '-th'].setAttribute('stroke', hand.fist ? dark : skin); this.el[id + '-th'].setAttribute('stroke-width', hand.fist ? 2 : 4.6);
    L('-low', el, wr, l0, l1, ...fo, skin, dark); L('-up', sh, el, u0, u1, ...bi, skin, dark);
    if (f.arm === 'short') L('-sl', sh, between(sh, el, .56), u0 + 2.5, u1 + 5, 0, 0, cloth, clothD);
    if (f.arm === 'long') { L('-sl2', el, between(el, wr, .9), l0 + 2.5, l1 + 3.5, 0, 0, cloth, clothD); L('-sl', sh, el, u0 + 2, u1 + 2.5, 0, 0, cloth, clothD); this.path(id + '-str', g, `M${pt(between(sh, el, .02))}L${pt(el)}L${pt(between(el, wr, .86))}`, 'none', { stroke: '#fff', 'stroke-width': 3.5, 'stroke-linejoin': 'round', opacity: far ? .5 : .95 }); }
    if (this.move && this.move.hold && !far | 1) { const on = this.move && this.move.hold; const B = this.path(id + '-bot', g, 'M-17 4Q-20 4-20 8V14Q-20 18-17 18H13V4ZM14 6H19V16H14Z', '#7cc8ea', { opacity: .95 }); B.setAttribute('transform', tr); B.style.display = on ? '' : 'none'; if (on) g && this.g[g].append(B); } else if (this.el[id + '-bot']) this.el[id + '-bot'].style.display = 'none';
  }

  drawFront(t, talking) {
    const p = this.pose, c = this.c, b = this.b, f = this.fit, breathe = Math.sin(t / 1100), seat = this.move && this.move.seat, px = p.x, py = -208 + p.y + p.jump - p.heel, H = 122, rad = p.lean * Math.PI / 180, hw = b.hi * .62;
    this.g.body.setAttribute('transform', `translate(${n1(px)} ${n1(py)}) rotate(${n1(p.lean)}) translate(0 ${-H})`); const into = this.move && this.move.legsFront ? 'legsF' : 'legs';
    for (const [id, s, ft, k] of [['L', -1, p.fl, p.kl], ['R', 1, p.fr, p.kr]]) {
      const hx = px + Math.cos(rad) * hw * s, hy = py + Math.sin(rad) * hw * s, ay = ft[1] + p.jump - 15 - p.heel; let knee, ankle;
      if (k) { knee = [k[0], k[1] + p.jump]; ankle = [ft[0], ay]; } else { const q = reach(hx, hy, ft[0], ay, 98, 95, s > 0 ? -1 : 1); knee = [q[0], q[1]]; ankle = [q[2], q[3]]; }
      this.leg(id, into, [hx, hy], knee, ankle, { out: s, lift: p.heel, near: k ? 1 : 0 }, false, (th, ca) => s < 0 ? [th * .5, th, ca * .5, ca] : [th, th * .5, ca, ca * .5]);
    }
    // the trunk
    const G = 'body', sh = p.sh + breathe * -.6, wa = b.wa + p.belly * .9 + breathe * .3, ch = b.ch + breathe * .5, tn = p.turn * 7, sx = b.sh + p.shx * .5, hi = b.hi, nk = b.nk, y0 = sh;
    if (!this.el.back) { this.el.back = this.head.back; this.g.body.append(this.head.back); }
    this.path('neck', G, `M${-nk} -2L${n1(-nk * .92 + Math.sin(p.tilt * Math.PI / 180) * 16)} -34H${n1(nk * .92 + Math.sin(p.tilt * Math.PI / 180) * 16)}L${nk} -2Q0 12${-nk} -2Z`, c.shade);
    const R = (x, s) => n1(x * s + tn * .5), half = s => `C${R(sx * .62, s)} ${n1(-3 + y0)} ${R(sx * .8, s)} ${n1(-3 + y0)} ${R(sx, s)} ${n1(2 + y0)}C${R(sx + 3, s)} ${n1(8 + y0)} ${R(ch + 5, s)} 22 ${R(ch, s)} 38C${R(ch - 1, s)} 50 ${R(wa, s)} 56 ${R(wa, s)} 70`;
    const skin = `M${R(nk, -1)} ${n1(-12 + y0 * .5)}${half(-1)}C${R(wa, -1)} 86 ${R(hi, -1)} 94 ${R(hi, -1)} 122H${R(hi, 1)}C${R(hi, 1)} 94 ${R(wa, 1)} 86 ${R(wa, 1)} 70`;
    const back2 = s => `C${R(wa, s)} 56 ${R(ch - 1, s)} 50 ${R(ch, s)} 38C${R(ch + 5, s)} 22 ${R(sx + 3, s)} ${n1(8 + y0)} ${R(sx, s)} ${n1(2 + y0)}C${R(sx * .8, s)} ${n1(-3 + y0)} ${R(sx * .62, s)} ${n1(-3 + y0)} ${R(nk, s)} ${n1(-12 + y0 * .5)}Z`;
    this.path('tskin', G, skin + back2(1), c.skin);
    this.path('tskinS', G, `M${R(sx * .5, 1)} ${n1(-4 + y0)}C${R(sx * .8, 1)} ${n1(-3 + y0)} ${R(sx, 1)} 0 ${R(sx, 1)} ${n1(2 + y0)}C${R(sx + 3, 1)} ${n1(8 + y0)} ${R(ch + 5, 1)} 22 ${R(ch, 1)} 38C${R(ch - 1, 1)} 50 ${R(wa, 1)} 56 ${R(wa, 1)} 70C${R(wa, 1)} 86 ${R(hi, 1)} 94 ${R(hi, 1)} 122H${R(hi * .5, 1)}C${R(hi * .5, 1)} 96 ${R(wa * .5, 1)} 80 ${R(wa * .55, 1)} 62C${R(ch * .6, 1)} 40 ${R(sx * .66, 1)} 20 ${R(sx * .5, 1)} ${n1(-4 + y0)}Z`, c.shade, { opacity: .5 });
    if (f.top === 'crop' || f.top === 'stringer' || f.top === 'tank') this.path('collar', G, `M${R(nk * .5, -1)} ${n1(5 + y0)}Q${R(sx * .3, -1)} ${n1(1 + y0)} ${R(sx * .6, -1)} ${n1(4 + y0)}M${R(nk * .5, 1)} ${n1(5 + y0)}Q${R(sx * .3, 1)} ${n1(1 + y0)} ${R(sx * .6, 1)} ${n1(4 + y0)}`, 'none', { stroke: c.shade, 'stroke-width': 2, 'stroke-linecap': 'round', opacity: .8 });
    if (f.top === 'crop') this.path('navel', G, 'M0 62V70M-9 58Q-7 64-9 70M9 58Q7 64 9 70', 'none', { stroke: c.shade, 'stroke-width': 1.8, 'stroke-linecap': 'round', opacity: .75 });
    // trousers up to the waistband
    const wy = f.band > .3 ? 74 : f.band > .2 ? 92 : 98, ww = wy < 80 ? wa + .5 : wa + (hi - wa) * ((wy - 72) / 40) * .8 + 1, hh = hi + 1.5;
    this.path('pel', G, `M${R(ww, -1)} ${wy}C${R(hh, -1)} ${wy + 10} ${R(hh, -1)} 108 ${R(hh, -1)} 123Q${R(hw + 8, -1)} 134 ${R(3, -1)} 133H${R(3, 1)}Q${R(hw + 8, 1)} 134 ${R(hh, 1)} 123C${R(hh, 1)} 108 ${R(hh, 1)} ${wy + 10} ${R(ww, 1)} ${wy}Z`, c.pants);
    this.path('pelS', G, `M${R(ww, 1)} ${wy}C${R(hh, 1)} ${wy + 10} ${R(hh, 1)} 108 ${R(hh, 1)} 123Q${R(hw + 8, 1)} 132 ${R(hw, 1)} 133C${R(hw, 1)} 112 ${R(ww * .56, 1)} ${wy + 18} ${R(ww * .55, 1)} ${wy}Z`, c.pantsD);
    this.path('band', G, `M${R(ww, -1)} ${wy + 1}Q0 ${wy + 5} ${R(ww, 1)} ${wy + 1}`, 'none', { stroke: c.pantsD, 'stroke-width': 4.500 });
    // the top
    const full = f.top === 'tee' || f.top === 'jacket', end = f.top === 'tee' ? 119 : f.top === 'jacket' ? 112 : f.top === 'crop' ? 53 : f.top === 'stringer' ? 112 : 104, ew = end > 80 ? hi + (f.top === 'stringer' ? 0 : 2.5) : ch - 2, out = f.top === 'jacket' ? 3 : 1.2, cx = ch + out, wx = wa + out + (f.top === 'tee' ? 1.5 : 0), sleeve = full ? sx + 1.5 : 0;
    const strapO = sx * (f.top === 'stringer' ? .5 : .62), strapI = sx * (f.top === 'stringer' ? .36 : .45), hole = f.top === 'stringer' ? 46 : 34, neckY = f.top === 'stringer' ? 34 : f.top === 'crop' ? 21 : 24;
    const flank = s => end > 80 ? `C${R(cx - 1, s)} 50 ${R(wx, s)} 56 ${R(wx, s)} 70C${R(wx, s)} 86 ${R(ew, s)} 94 ${R(ew, s)} ${end}` : `L${R(ew, s)} ${end}`, flankUp = s => end > 80 ? `C${R(ew, s)} 94 ${R(wx, s)} 86 ${R(wx, s)} 70C${R(wx, s)} 56 ${R(cx - 1, s)} 50 ${R(cx, s)} ${full ? 38 : hole}` : `L${R(cx, s)} ${hole}`;
    const shirt = full ? `M${R(nk + 5, -1)} ${n1(-7 + y0)}C${R(sx * .66, -1)} ${n1(-5 + y0)} ${R(sx * .84, -1)} ${n1(-5 + y0)} ${R(sleeve, -1)} ${n1(2 + y0)}C${R(sx + 4, -1)} ${n1(8 + y0)} ${R(cx + 5, -1)} 22 ${R(cx, -1)} 38${flank(-1)}Q0 ${end + 6} ${R(ew, 1)} ${end}${flankUp(1)}C${R(cx + 5, 1)} 22 ${R(sx + 4, 1)} ${n1(8 + y0)} ${R(sleeve, 1)} ${n1(2 + y0)}C${R(sx * .84, 1)} ${n1(-5 + y0)} ${R(sx * .66, 1)} ${n1(-5 + y0)} ${R(nk + 5, 1)} ${n1(-7 + y0)}Q0 ${n1(12 + y0)} ${R(nk + 5, -1)} ${n1(-7 + y0)}Z`
      : `M${R(strapO, -1)} ${n1(-4 + y0)}C${R(strapO - 1, -1)} 16 ${R(cx - 4, -1)} 26 ${R(cx, -1)} ${hole}${flank(-1)}Q0 ${end + (end > 80 ? 5 : 3)} ${R(ew, 1)} ${end}${flankUp(1)}C${R(cx - 4, 1)} 26 ${R(strapO - 1, 1)} 16 ${R(strapO, 1)} ${n1(-4 + y0)}L${R(strapI, 1)} ${n1(-5 + y0)}C${R(strapI - 1, 1)} ${neckY - 8} ${R(strapI * .6, 1)} ${neckY} 0 ${neckY}C${R(strapI * .6, -1)} ${neckY} ${R(strapI - 1, -1)} ${neckY - 8} ${R(strapI, -1)} ${n1(-5 + y0)}Z`;
    this.path('top', G, shirt, c.top);
    this.path('topS', G, full ? `M${R(sleeve, 1)} ${n1(2 + y0)}C${R(sx + 4, 1)} ${n1(8 + y0)} ${R(cx + 5, 1)} 22 ${R(cx, 1)} 38${flank(1)}L${R(ew * .5, 1)} ${end + 3}C${R(ew * .5, 1)} 98 ${R(wx * .5, 1)} 84 ${R(wx * .52, 1)} 66C${R(cx * .55, 1)} 44 ${R(sx * .7, 1)} 26 ${R(sleeve, 1)} ${n1(2 + y0)}Z` : `M${R(cx, 1)} ${hole}${flank(1)}L${R(ew * .5, 1)} ${end + 2}C${R(ew * .5, 1)} ${end - 12} ${R(cx * .5, 1)} ${end - 20 > hole ? end - 30 : hole + 6} ${R(cx * .62, 1)} ${hole - 8}C${R(cx * .8, 1)} ${hole - 8} ${R(cx * .94, 1)} ${hole - 6} ${R(cx, 1)} ${hole}Z`, c.topD);
    this.deco(G, y0, R, { sx, cx, wx, end, nk, ew });
    // head, a little ahead of the turn
    const hs = .9, ti = p.tilt * Math.PI / 180, tr = `translate(${n1(Math.sin(ti) * 34 + tn * .3)} ${n1(-50 + sh * .25 + (1 - Math.cos(ti)) * 18)}) rotate(${n1(p.tilt)}) scale(${hs})`; this.head.back.setAttribute('transform', tr); this.head.front.setAttribute('transform', tr); if (this.head.front.parentNode !== this.g.body) { this.g.body.append(this.head.back); this.g.body.insertBefore(this.head.back, this.g.body.firstChild); this.el.armMark = null; }
    this.g.body.append(this.head.front); this.head.draw(t, talking, { turn: p.turn, up: p.up, smile: p.smile, open: p.open ?? undefined, close: p.close, look: p.look, brow: p.up > .3 ? .6 : undefined, sway: this.sway });
    // arms over everything
    for (const [id, s, tg, dir] of [['al', -1, p.l, p.el], ['ar', 1, p.r, p.er]]) { const ax = (sx - b.up[0] * .42) * s + tn * .5, ay = 8 + sh + b.up[0] * .12, out = tg[0] * s > 0 ? (Math.abs(ax) - 31) * Math.max(0, Math.min(1, (Math.abs(tg[0]) - 14) / 22)) * s : 0, [ex, ey, hx, hy] = reach(ax, ay, tg[0] + out, tg[1], 63, 59, dir); this.arm(id, G, [ax, ay], [ex, ey], [hx, hy], { s, fist: p.fist > .5 || (this.move && this.move.hold) }, false, dir * -1); for (const k in this.el) if (k.startsWith(id + '-')) this.g.body.append(this.el[k]); }
    const lift = Math.max(0, -p.jump); this.shadow.setAttribute('rx', n1((seat ? 78 : 40 + b.hi) - lift)); this.shadow.setAttribute('cx', n1(px * .6)); this.shadow.setAttribute('opacity', n1((.2 - lift * .004) * 100) / 100);
  }
  // what makes each outfit theirs
  deco(G, y, R, k) {
    const id = this.coach, c = this.c;
    if (id === 'ates') { this.path('d1', G, `M${R(k.nk + 4, -1)} ${n1(-6 + y)}Q0 ${n1(13 + y)} ${R(k.nk + 4, 1)} ${n1(-6 + y)}`, 'none', { stroke: c.topD, 'stroke-width': 3 }); this.path('d2', G, `M${R(k.nk + 1, -1)} ${n1(-6 + y)}Q0 31 ${R(k.nk + 1, 1)} ${n1(-6 + y)}`, 'none', { stroke: '#ffcf3f', 'stroke-width': 2.4 }); this.path('d3', G, 'M-9 44L2 32L0 42H9L-3 56L0 45Z', '#ffcf3f'); }
    if (id === 'defne') { this.path('d1', G, `M${R(k.nk + 4, -1)} ${n1(-6 + y)}Q0 ${n1(13 + y)} ${R(k.nk + 4, 1)} ${n1(-6 + y)}`, 'none', { stroke: '#3f74b5', 'stroke-width': 3 }); this.path('d2', G, 'M-16 30a5 5 0 0 1 10 0c0 4-5 7.500-5 7.500s-5-3.500-5-7.500Z', '#3f74b5'); }
    if (id === 'mujgan') { this.path('d0', G, `M${R(k.nk + 5, -1)} ${n1(-7 + y)}Q0 ${n1(6 + y)} ${R(k.nk + 5, 1)} ${n1(-7 + y)}L4 40H-4Z`, '#fff6ef'); this.path('d1', G, `M${R(k.nk + 6, -1)} ${n1(-9 + y)}L${R(k.nk - 1, -1)} ${n1(-9 + y)}L-3 42L-1 ${k.end}M${R(k.nk + 6, 1)} ${n1(-9 + y)}L${R(k.nk - 1, 1)} ${n1(-9 + y)}L3 42`, 'none', { stroke: c.topD, 'stroke-width': 6, 'stroke-linejoin': 'round' }); this.path('d2', G, `M0 42V${k.end}`, 'none', { stroke: '#ffcf3f', 'stroke-width': 2.4 }); this.path('d3', G, `M${R(k.ew, -1)} ${k.end - 4}Q0 ${k.end + 2} ${R(k.ew, 1)} ${k.end - 4}`, 'none', { stroke: c.topD, 'stroke-width': 7 }); }
    if (id === 'chad') { this.path('d1', G, 'M-24 40Q-12 48-2 41M24 40Q12 48 2 41', 'none', { stroke: c.topD, 'stroke-width': 2.4, 'stroke-linecap': 'round' }); this.path('d2', G, 'M-15 58h4v14h-4zM11 58h4v14h-4zM-20 61h4v8h-4zM16 61h4v8h-4zM-11 63h22v4h-22z', '#fff', { opacity: .92 }); }
    if (id === 'nil') this.path('d1', G, 'M0 44c-5-3-6-8 0-13c6 5 5 10 0 13ZM-2 44c-6 1-10-2-11-8c6 0 10 3 11 8ZM2 44c6 1 10-2 11-8c-6 0-10 3-11 8Z', '#bfeae2');
    if (id === 'bestie') { this.path('d1', G, 'M-27 50Q0 55 27 50', 'none', { stroke: c.topD, 'stroke-width': 5 }); this.path('d2', G, 'M0 45c-8-5-8-11-4-11c2 0 4 2 4 3c0-1 2-3 4-3c4 0 4 6-4 11Z', '#ffe3fb'); }
  }

  drawSide(t, talking) {
    const p = this.pose, c = this.c, b = this.b, f = this.fit, br = Math.sin(t / 1000), H = [p.H[0], p.H[1] + p.jump], u = aim(p.a), fr = [-u[1], u[0]], L = 118, S = [H[0] + u[0] * L, H[1] + u[1] * L], C = [(H[0] + S[0]) / 2 + fr[0] * p.cv * 2, (H[1] + S[1]) / 2 + fr[1] * p.cv * 2];
    const spine = k => k < 0 ? [H[0] + u[0] * L * k, H[1] + u[1] * L * k] : [(1 - k) * (1 - k) * H[0] + 2 * k * (1 - k) * C[0] + k * k * S[0], (1 - k) * (1 - k) * H[1] + 2 * k * (1 - k) * C[1] + k * k * S[1]], norm = k => { const a = spine(Math.max(0, k - .02)), z = spine(Math.max(.02, k + .02)), d = Math.hypot(z[0] - a[0], z[1] - a[1]) || 1; return [-(z[1] - a[1]) / d, (z[0] - a[0]) / d]; };
    // a stretch of the trunk from k0 to k1, thicker by g; part 1 is all of it, less is only the side turned away from the light
    const slice = (k0, k1, g = 0, part = 1) => { const A = [], B = [], N = 8; for (let i = 0; i <= N; i++) { const k = k0 + (k1 - k0) * i / N, q = spine(k), n = norm(k), wf = along(b.F, k) * 1.1 + g + (k > .5 ? br * .5 : 0), wb = along(b.B, k) * 1.1 + g; A.push([q[0] + n[0] * wf, q[1] + n[1] * wf]); B.push(part === 1 ? [q[0] - n[0] * wb, q[1] - n[1] * wb] : part > 0 ? [q[0] + n[0] * wf * .25, q[1] + n[1] * wf * .25] : [q[0] - n[0] * wb * .35, q[1] - n[1] * wb * .35]); if (part < 0) A[A.length - 1] = [q[0] - n[0] * wb, q[1] - n[1] * wb]; } return smooth([...A, ...B.reverse()]); };
    const nd = aim(p.nk), hb = [S[0] + nd[0] * 26, S[1] + nd[1] * 26], hc = [S[0] + nd[0] * 52 + aim(p.nk + 90)[0] * 3, S[1] + nd[1] * 52 + aim(p.nk + 90)[1] * 3], sj = [S[0] - u[0] * 9, S[1] - u[1] * 9], down = fr[1] > .25 || fr[0] > .5 ? .6 : -.6;
    const legS = (id, g, far, ft, dir, turn) => { const hx = H[0] + (far ? 3 : -1), hy = H[1] + 4, [kx, ky, ax, ay] = reach(hx, hy, ft[0], ft[1] + p.jump, 98, 94, dir); this.leg(id, g, [hx, hy], [kx, ky], [ax, ay], { side: 1, turn }, far, (th, ca) => [th * .7, th * .5, 0, ca * 1.2]); };
    const armS = (id, g, far, h, dir) => { const s = far ? [sj[0] + fr[0] * 5, sj[1] + fr[1] * 5] : sj, [ex, ey, hx, hy] = reach(s[0], s[1], h[0], h[1] + p.jump, 62, 57, dir); this.arm(id, g, s, [ex, ey], [hx, hy], { s: 1, flat: p.palm > .5 ? true : 0, fist: this.move && this.move.hold }, far, -dir); };
    armS('Sf', 'farArm', true, p.hf, p.ef); legS('Pf', 'farLeg', true, p.ff, p.kf, p.tf);
    this.path('Tsk', 'trunk', slice(-.14, 1), c.skin); this.path('TskS', 'trunk', slice(-.1, .98, 0, down), c.shade, { opacity: .55 });
    this.path('Tpa', 'trunk', slice(-.14, f.band, 1.5), c.pants); this.path('TpaS', 'trunk', slice(-.13, f.band - .02, 1.5, down), c.pantsD);
    this.path('Tto', 'trunk', slice(f.from, f.to, 1.8), c.top); this.path('TtoS', 'trunk', slice(f.from + .01, f.to - .02, 1.8, down), c.topD);
    if (this.coach === 'bestie') this.path('Tbd', 'trunk', slice(f.from - .02, f.from + .05, 2.2), c.topD); if (this.coach === 'mujgan') this.path('Tbd', 'trunk', slice(f.from, f.from + .06, 2.6), c.topD);
    legS('Pn', 'nearLeg', false, p.fn, p.kn, p.tn);
    const hs = .9, tr = `translate(${pt(hc)}) rotate(${n1(p.hd)}) scale(${hs})`; if (this.head.front.parentNode !== this.g.face) { this.g.trunk.insertBefore(this.head.back, this.g.trunk.firstChild); this.g.face.append(this.head.front); }
    this.path('Tnk', 'trunk', limb([S[0] - u[0] * 6, S[1] - u[1] * 6], hb, b.nk * 1.1, b.nk * .95), c.shade);
    this.head.back.setAttribute('transform', tr); this.head.front.setAttribute('transform', tr); this.head.draw(t, talking, { turn: .75, up: p.up, smile: p.smile, open: p.open ?? undefined, close: p.close, look: p.look, sway: this.sway - p.hd * .7 });
    armS('Sn', 'nearArm', false, p.hn, p.en);
    const floor = this.move && this.move.floor; this.shadow.setAttribute('rx', floor ? 128 : 58); this.shadow.setAttribute('cx', n1(floor ? H[0] * .4 : H[0] * .5 + p.fn[0] * .25 + p.ff[0] * .25)); this.shadow.setAttribute('opacity', floor ? .12 : .18);
  }
}
const mixHex = (a, b, k) => '#' + [1, 3, 5].map(i => Math.round(parseInt(a.slice(i, i + 2), 16) * (1 - k) + parseInt(b.slice(i, i + 2), 16) * k).toString(16).padStart(2, '0')).join('');
