'use strict';
/* Jupiter 2011: Room Tone, helpers, the Odyssey 9 interior, exteriors and the small sets. */
(() => {
const G = J.G, P = G.P, A = J.A, CS = J.CS, $ = J.$, T = J.tx;
const RT = J.RT = {};
J.SCENES = [];

/* ---------- general helpers ---------- */
RT.carve = (W, H, fn) => {
  const g = [...Array(H)].map(() => Array(W).fill('#'));
  fn({ rect(x0, z0, x1, z1, c) { for (let z = z0; z <= z1; z++) for (let x = x0; x <= x1; x++) g[z][x] = c; }, set(x, z, c) { g[z][x] = c; } });
  return g.map(r => r.join(''));
};
RT.env = (o) => {
  J.scene.fog = o.fog ? new THREE.Fog(o.fog[0], o.fog[1], o.fog[2]) : null;
  const h = o.hemi || [0x8090a0, 0x202020, .3]; J.hemi.color.set(h[0]); J.hemi.groundColor.set(h[1]); J.hemi.intensity = h[2];
  const s = o.sun || [0xffffff, 0]; J.sun.color.set(s[0]); J.sun.intensity = s[1]; if (s[2]) J.sun.position.set(...s[2]);
  J.post.uTint.value.set(...(o.tint || [1, 1, 1])); J.flash.distance = 18;
};
RT.stars = (L, n = 1400) => { const st = J.makeStars(n, 800); L.root.add(st); L.every(() => st.position.copy(J.cam.position)); return st; };
RT.npc = (L, id, x, z, yaw = 0, o = {}) => {
  const m = J.makeCrew(id, o); L.root.add(m.root); m.root.userData.noCol = true; m.root.position.set(x, 0, z);
  const n = { id, m, x, z, yaw, mode: o.mode || 'idle', spd: 0, goal: null, look: !!o.look, name: J.RTCREW[id].name, yOff: o.y || 0, ghost: o.mode === 'sit' || !!o.ghost, pose: null };
  n.col = J.addCol(x - .3, z - .3, x + .3, z + .3, -1, 1.8); n.col.noRay = true;
  (L.npcs || (L.npcs = [])).push(n);
  if (L.settled && J.settleNpcs) setTimeout(() => { if (J.G.L === L) J.settleNpcs(L); }, 0);   // placed during a scene: same spacing rules
  L.every((dt) => {
    if (n.goal) {
      const dx = n.goal[0] - n.x, dz = n.goal[1] - n.z, d = Math.hypot(dx, dz);
      if (d < .12) { if (n.queue && n.queue.length) { const q = n.queue.shift(); n.goal = [q[0], q[1], n.goal[2]]; } else { n.goal = null; n.spd = 0; if (n.res) n.res(); } }
      else { const s = Math.min(d, n.goal[2] * dt); n.x += dx / d * s; n.z += dz / d * s; n.yaw += J.angDiff(n.yaw, Math.atan2(dx, dz)) * Math.min(1, dt * 8); n.spd = n.goal[2]; }
    } else n.spd = 0;
    if (n.look && !n.goal) n.yaw += J.angDiff(n.yaw, Math.atan2(P.x - n.x, P.z - n.z)) * Math.min(1, dt * 3);
    // a sitting pose lowers the body onto the seat; standing up (or walking) puts the feet back on the floor
    m.root.position.set(n.x, J.groundFn(n.x, n.z) + (n.mode === 'sit' ? (n.yOff || 0) : Math.max(0, n.yOff || 0)), n.z); m.root.rotation.y = n.yaw;
    n.col.x0 = n.x - .3; n.col.x1 = n.x + .3; n.col.z0 = n.z - .3; n.col.z1 = n.z + .3; n.col.on = !n.ghost && m.root.visible;
    J.animHuman(m, dt, n.spd, n.mode);
    if (n.pose) n.pose(m, dt);
  });
  // walks around walls: the level's grid gives a route, the last point is exactly where it was asked to go
  n.go = (x, z, s = 1.4) => new Promise(r => { const pts = L.route ? L.route(n.x, n.z, x, z) : [[x, z]]; const f = pts.shift(); n.queue = pts; n.goal = [f[0], f[1], s]; n.res = r; });
  n.path = async (pts, s = 1.4) => { for (const p of pts) await n.go(p[0], p[1], s); };
  n.hide = () => { m.root.visible = false; n.col.on = false; };
  n.show = () => { m.root.visible = true; };
  return n;
};
RT.setPos = (x, z, yaw = 0, y) => { P.x = x; P.z = z; P.yaw = yaw; P.pitch = 0; P.y = y !== undefined ? y : J.groundAt(x, z, 50); P.vx = P.vz = 0; };
RT.seat = (x, y, z, yaw, range = 1.4, eye = 1.18) => { P.seat = { yaw, range, up: .9, down: 1.2 }; P.x = x; P.y = y; P.z = z; P.yaw = yaw; P.pitch = 0; P.eye = eye; };
RT.unseat = (x, z, yaw) => { P.seat = null; P.eye = 1.62; if (x !== undefined) RT.setPos(x, z, yaw === undefined ? P.yaw : yaw); };
RT.texLines = (lines, w = 256, h = 128, bg = '#0b1a26', fg = '#cfe6ff', size = 16) => {
  const c = document.createElement('canvas'); c.width = w; c.height = h; const x = c.getContext('2d');
  x.fillStyle = bg; x.fillRect(0, 0, w, h); x.fillStyle = fg; x.font = 'bold ' + size + 'px monospace'; x.textBaseline = 'top';
  lines.forEach((l, i) => x.fillText(l, 8, 6 + i * (size + 5)));
  return J.canvasTex(c, false);
};
RT.label = (L, lines, x, y, z, ry, w, h, o = {}) => {
  const m = new THREE.Mesh(new THREE.PlaneGeometry(w, h), J.M('lbl' + lines.join('|') + (o.bg || ''), { basic: true, po: true, tex: RT.texLines(lines, o.tw || 256, o.th || Math.round(256 * h / w), o.bg, o.fg, o.size) }));
  m.position.set(x, y, z); m.rotation.y = ry || 0; (o.parent || L.root).add(m); if (!o.parent && !o.free) m.userData.settle = 'sign'; return m;
};
RT.cine = (L, on) => { L.cine = on; if (on) J.ui.obj(''); J.vmRoot.visible = !on; $('prompt').textContent = ''; };
RT.roll = () => { if (J.set.calm) return; let t = 0; const step = () => { t += .045; J.post.uRoll.value = t < 1 ? t : 0; if (t < 1) setTimeout(step, 16); }; step(); A.static(.25, .12); };
RT.playback = (on) => { J.post.uMove.value = (on || J.wide !== false) && !J.set.calm ? 1 : 0; J.show('play', on); RT._pbT = performance.now(); };
setInterval(() => { const el = $('pbt'); if (el && !$('play').classList.contains('hide')) { const s = (performance.now() - RT._pbT) / 1000; el.textContent = String(Math.floor(s / 60)).padStart(2, '0') + ':' + String(Math.floor(s % 60)).padStart(2, '0'); } }, 250);
RT.mult = () => ({ easy: .35, normal: .6, hard: 1.4 })[J.set.diff] || .6;
RT.tol = () => ({ easy: 1.8, normal: 1, hard: .6 })[J.set.diff] || 1;
// a hint that only appears if the player has not moved on yet
RT.hint = (L, secs, cond, fn) => { let t = 0, done = false; L.every((dt) => { if (done || L.dead) return; if (!cond()) { done = true; return; } t += dt; if (t > secs * RT.mult()) { done = true; fn(); } }); };
RT.flag = (k, v) => { if (v !== undefined) { J.save.flags[k] = v; J.saveNow(); } return J.save.flags[k]; };
RT.defaults = { locker: 'PRIVATE', breakfast: 'TABLE', joeCut: 'TEA', tag: 'REWIND', crossing: 'INNER', cupTurned: false, lastSend: 'RETURN' };
RT.f = (k) => (J.save.flags[k] !== undefined ? J.save.flags[k] : RT.defaults[k]);
RT.name = (id) => J.RTCREW[id] ? J.RTCREW[id].name : id;
// say: who is a crew id, a literal name, or null; en/tr text; channel
RT.say = (L, who, en, tr, ch, dur) => L.say(who === 'mum' ? T('MUM', 'ANNE') : who ? (J.RTCREW[who] ? J.RTCREW[who].short.toUpperCase() : who) : '', T(en, tr), dur, ch);
RT.hands = (mode) => {   // Case's gloved hands appear only when he does something
  while (J.vmRoot.children.length) J.vmRoot.remove(J.vmRoot.children[0]);
  if (!mode) return;
  const g = new THREE.Group(); J.vmRoot.add(g);
  const glove = J.col(0xcfcac0), sleeve = J.col(0xd9d5c9), rust = J.col(0xb8572a);
  const hand = (x, y, z, rx, ry) => { const h = new THREE.Group(); h.position.set(x, y, z); h.rotation.set(rx, ry, 0); g.add(h); J.box(.09, .08, .11, glove, 0, 0, 0, h); const s = J.box(.1, .1, .3, sleeve, 0, -.06, .17, h); s.rotation.x = .4; J.box(.105, .035, .105, J.col(0x1c1c1e), 0, -.03, .08, h); return h; };
  if (mode === 'plug') { const l = hand(-.08, -.2, -.38, .3, .3), r = hand(.09, -.22, -.38, .3, -.3); J.box(.03, .03, .03, J.col(0xf4f2ea), .04, .01, .04, l); const p = J.rtp.plug(g); p.position.set(.06, -.2, -.5); p.rotation.x = .3; p.scale.setScalar(.6); J.box(.11, .025, .1, rust, 0, -.06, .02, r); }
  else if (mode === 'deck') { const r = hand(.2, -.26, -.4, .2, 0); const d = J.rtp.deck(g); d.position.set(.2, -.22, -.48); d.rotation.x = .3; }
  else if (mode === 'object') { const r = hand(.2, -.24, -.42, .2, 0); }
  g.position.y = 0;
};

/* ---------- kit: many small parts merged into one mesh per material (trusses, rails, greebles) ---------- */
RT.kit = () => {
  const parts = new Map(), m4 = new THREE.Matrix4(), q = new THREE.Quaternion(), e = new THREE.Euler(), one = new THREE.Vector3(1, 1, 1), v = new THREE.Vector3();
  const add = (mat, geo, x, y, z, rx = 0, ry = 0, rz = 0) => {
    e.set(rx, ry, rz); q.setFromEuler(e); m4.compose(v.set(x, y, z), q, one);
    const g = (geo.index ? geo.toNonIndexed() : geo); g.applyMatrix4(m4);
    if (!parts.has(mat)) parts.set(mat, []); parts.get(mat).push(g);
  };
  const k = {
    box: (mat, w, h, d, x, y, z, rx, ry, rz) => add(mat, new THREE.BoxGeometry(w, h, d), x, y, z, rx, ry, rz),
    cyl: (mat, rt, rb, h, seg, x, y, z, rx, ry, rz) => add(mat, new THREE.CylinderGeometry(rt, rb, h, seg), x, y, z, rx, ry, rz),
    // a bar from point a to point b with a square section
    bar: (mat, a, b, t = .1) => { const dx = b[0] - a[0], dy = b[1] - a[1], dz = b[2] - a[2], len = Math.hypot(dx, dy, dz); const g = new THREE.BoxGeometry(t, len, t).toNonIndexed(); q.setFromUnitVectors(new THREE.Vector3(0, 1, 0), v.set(dx, dy, dz).normalize()); m4.compose(new THREE.Vector3((a[0] + b[0]) / 2, (a[1] + b[1]) / 2, (a[2] + b[2]) / 2), q, one); g.applyMatrix4(m4); if (!parts.has(mat)) parts.set(mat, []); parts.get(mat).push(g); },
    build: (parent) => {
      for (const [mat, list] of parts) {
        let n = 0; for (const g of list) n += g.attributes.position.count;
        const P = new Float32Array(n * 3), N = new Float32Array(n * 3), U = new Float32Array(n * 2); let o = 0;
        for (const g of list) { const c = g.attributes.position.count; P.set(g.attributes.position.array, o * 3); N.set(g.attributes.normal.array, o * 3); if (g.attributes.uv) U.set(g.attributes.uv.array, o * 2); o += c; g.dispose(); }
        const bg = new THREE.BufferGeometry(); bg.setAttribute('position', new THREE.BufferAttribute(P, 3)); bg.setAttribute('normal', new THREE.BufferAttribute(N, 3)); bg.setAttribute('uv', new THREE.BufferAttribute(U, 2)); bg.computeBoundingSphere();
        parent.add(new THREE.Mesh(bg, mat));
      }
      parts.clear();
    }
  };
  return k;
};
// a square lattice truss from a to b along one axis ('x' or 'z'), section s
RT.truss = (k, mat, axis, from, to, c1, c2, s = 2.4, t = .14) => {
  const P = (u, a, b) => axis === 'x' ? [u, c1 + a, c2 + b] : [c1 + a, c2 + b, u];   // c1: y centre, c2: z (or x) centre
  const h = s / 2, cs = [[-h, -h], [h, -h], [h, h], [-h, h]];
  for (const [a, b] of cs) k.bar(mat, P(from, a, b), P(to, a, b), t);
  const n = Math.max(1, Math.round(Math.abs(to - from) / s)), step = (to - from) / n;
  for (let i = 0; i <= n; i++) { const u = from + i * step; for (let j = 0; j < 4; j++) k.bar(mat, P(u, ...cs[j]), P(u, ...cs[(j + 1) % 4]), t * .8);
    if (i < n) for (let j = 0; j < 4; j++) { const a = cs[j], b = cs[(j + 1) % 4]; k.bar(mat, P(u, ...(i % 2 ? a : b)), P(u + step, ...(i % 2 ? b : a)), t * .6); } }
};

/* ---------- Odyssey 9: the one place the player learns ---------- */
const SHIP_ROWS = (() => {
  const rows = [
    '####WWWW######', '####cccc######', '####cccc######', '####cccc######', '######D#######',
    '###gggggg#####', '###ggggggW####', '###gggggg#####', '###gggggg#####',
    '#####..#######', '#####..#######', '#####..#######', '#............#',
    '##D###D####D##', '#rrr#ppp##kkk#', '#rrr#ppp##kkk#', '#rrr#######D##', '#WDW##KKKKKKK#',
    'Wlll##KKKKKKK#', 'Wlll##KKKKKKK#', 'Wlll##KKKKKKK#', '######KKKKKKK#',
    // the old deck plan's southern rooms: gym + simulator, observation deck
    '########D##D##', '####yyyyy#oooW', '####yyyyy#oooW', '####yyyyy#oooW', '####yyyyy#oooW', '##########WWW#'];
  const g = rows.map(r => r.split(''));
  for (const [x, z] of [[5, 2], [4, 6], [7, 6], [4, 8], [7, 8], [5, 10], [3, 12], [8, 12], [11, 12], [2, 15], [6, 14], [11, 14], [2, 19],
    [8, 19], [11, 19], [6, 24], [11, 24]]) g[z][x] = '*';
  return g.map(r => r.join(''));
})();
RT.SHIP_OX = -15;
RT.ship = (L, o = {}) => {
  L.grid(SHIP_ROWS, {
    c: { floor: 'grate', wall: 'panel', ceil: 'panel', h: 3, lc: 0xd8e4ff, li: o.dim ? .6 : 1.35, ld: 10 },
    g: { floor: 'tile', wall: 'pad', ceil: 'panel', h: 2.8, lc: 0xffe2b8, li: 1.05, ld: 9 },
    '.': { floor: 'floor', wall: 'pad', ceil: 'panel', h: 2.6, trim: 'dark', li: .9, ld: 8 },
    r: { floor: 'carpet', wall: 'panel', ceil: 'panel', h: 2.8, lc: 0xcfe0ff, li: .9 },
    l: { floor: 'tile', wall: 'white', ceil: 'panel', h: 2.8, li: .9 },
    p: { floor: 'floor', wall: 'hull', ceil: 'panel', h: 2.6, trim: 'hazard', li: .8 },
    k: { floor: 'grate', wall: 'hull', ceil: 'panel', h: 2.6, li: .8 },
    K: { floor: 'concrete', wall: 'corr', ceil: 'dark', h: 4, li: 1.1, ld: 13 },
    y: { floor: 'carpet', wall: 'pad', ceil: 'pad', h: 2.8, li: .9 },
    o: { floor: 'carpet', wall: 'hull', ceil: 'panel', h: 3.2, lc: 0xcfe0ff, li: .8 }
  }, { ox: RT.SHIP_OX, oz: 0 });
  RT.shipSouth(L);
  L.surf = () => 'metal';
  const s = L.s = {};
  // cockpit: five seats, Case front left, Forrest front right, Darren, Joe and Mateo across the rear
  s.seats = { case: [-1.3, 4.3, Math.PI], forrest: [1.3, 4.3, Math.PI], darren: [-1.6, 6.4, Math.PI], joe: [0, 6.4, Math.PI], mateo: [1.6, 6.4, Math.PI], parappa: [3.1, 6.4, Math.PI] };
  for (const k in s.seats) { const [x, z] = s.seats[k]; J.box(.62, .5, .62, J.col(0x2a2c30), x, .25, z, L.root); J.box(.62, .8, .12, J.col(0x2a2c30), x, .9, z + .34, L.root); J.addCol(x - .31, z - .31, x + .31, z + .4, -1, .5); }
  J.wbox(6.2, .9, .7, 'panel', 0, .45, 3.05, L.root); J.addCol(-3.1, 2.7, 3.1, 3.4, -1, .9);
  const tilt = J.wbox(6.2, .08, .6, 'dark', 0, .94, 3.15, L.root); tilt.rotation.x = .45; J.wbox(6.2, .16, .3, 'panel', 0, .98, 2.86, L.root); { const hood = J.wbox(4.3, .82, .07, 'dark', -.85, 1.3, 3.2, L.root); hood.rotation.x = -.35; J.wbox(4.3, .06, .3, 'panel', -.85, 1.7, 3.06, L.root); for (const x of [-2.95, 1.25]) J.wbox(.06, .82, .3, 'panel', x, 1.3, 3.2, L.root); }
  s.radio = J.rtp.radioPanel(L.root, ['COMMON', 'NEAR', 'TEST RETURN']); s.radio.g.position.set(-1.6, 1.25, 3.35); s.radio.g.rotation.x = -.35; s.radio.g.scale.setScalar(.7);
  s.recorder = J.box(.34, .12, .1, J.col(0x1a1a1a), -1.6, 1.52, 3.3, L.root);
  for (const x of [-1.68, -1.52]) J.cyl(.03, .03, .02, 6, J.col(0xcfcac0), x, 1.59, 3.3, L.root);
  s.clock = J.rtp.screen(L.root, .5, .18, 128, 46); s.clock.m.position.set(-.55, 1.32, 3.3); s.clock.m.rotation.x = -.35;
  s.ground = J.rtp.screen(L.root, .36, .27, 96, 72); s.ground.m.position.set(.1, 1.3, 3.32); s.ground.m.rotation.x = -.35;
  s.belts = J.rtp.screen(L.root, .5, .12, 128, 30); s.belts.m.position.set(0, 2.75, 3.9); s.belts.m.rotation.x = .6;
  s.helm = J.box(.08, .4, .08, J.col(0x1a1a1a), 1.3, .9, 3.6, L.root);
  L.light(0, 1.5, 3.7, 0xa8ffc0, .55, 4.5, { always: true });   // console glow
  // galley: bolted table, five enamel cups in clips, square port, the bent stool, the cupboard, the radio on the forward wall
  const at = (a, b) => L.at(a, b);
  s.table = [0, 18.4];
  J.wbox(2.4, .08, 1.1, 'panel', 0, .78, 18.4, L.root); J.cyl(.08, .08, .78, 6, J.col(0x55595c), 0, .39, 18.4, L.root); J.addCol(-1.2, 17.85, 1.2, 18.95, -1, .82);
  s.cups = [];
  const cupCols = [0xe8e4da, 0xe8e4da, 0x6a8ac8, 0xe8e4da, 0xe8e4da, 0xc8a050];
  for (let i = 0; i < 6; i++) { const c = J.rtp.cup(L.root, cupCols[i], i === 2); c.position.set(-1.0 + i * .4, .82, 18.05); J.box(.06, .02, .06, J.col(0x777777), -1.0 + i * .4, .82, 18.0, L.root); s.cups.push(c); }
  s.chipped = s.cups[2];
  s.stool = J.rtp.stool(L.root); s.stool.position.set(-3.2, 0, 13.6);
  s.radioG = J.rtp.radioPanel(L.root, ['COMMON', 'NEAR', 'GALLEY/COCKPIT']); s.radioG.g.position.set(-3.2, 1.45, 12.62); s.radioG.g.scale.setScalar(.8);
  s.cupboard = J.rtp.cupboard(L.root); s.cupboard.g.position.set(-7.25, 0, 19.6); s.cupboard.g.rotation.y = Math.PI / 2; J.addCol(-7.5, 19.1, -7.0, 20.1, -1, 2);
  s.rack = J.wbox(.12, .5, 1.3, 'panel', -7.42, 1.35, 21.5, L.root);
  s.rackSlots = [0, 1, 2, 3, 4].map(i => [-7.3, 1.25, 21.0 + i * .25]);
  s.spkGalley = [-1, 2.6, 15.5]; s.spkCockpit = [1.25, 2.5, 12.7];
  for (const p of [s.spkGalley, s.spkCockpit]) J.box(.36, .14, .2, J.col(0x1a1a1a), p[0], p[1], p[2], L.root);
  s.port = [7.45, 1.6, 16.25];
  s.hatch = [-3.2, 13.4];   // the lower service hatch, under the stool's feet
  J.box(.9, .02, .9, J.M('hatchD', { tex: 'hazard', po: true }), s.hatch[0], .012, s.hatch[1], L.root);
  s.cradle = J.box(.22, .12, .1, J.col(0x30343a), -1.7, 1.05, 12.6, L.root);
  s.plug = J.rtp.plug(L.root); s.plug.position.set(-1.7, 1.12, 12.66);
  RT.label(L, ['BEARING / RETURN'], -1.7, 1.25, 12.57, 0, .5, .07, { tw: 160, th: 22, bg: '#1a1a1a', fg: '#e8e2d0', size: 13 });
  // spine, T, armory recess, striped pod door
  J.box(.9, 1.6, .2, J.col(0x2a2c30), -1.4, 1.1, 32.35, L.root); for (let i = 0; i < 3; i++) J.box(.05, .9, .05, J.col(0x111111), -1.7 + i * .3, 1.1, 32.25, L.root);
  RT.label(L, [J.tx('ARMORY', 'CEPHANELİK')], -1.4, 2.05, 32.24, Math.PI, .6, .1, { tw: 96, th: 16, bg: '#7a1c1c', fg: '#fff', size: 11 });
  RT.label(L, [J.tx('POD', 'KAPSÜL')], 1.25, 2.4, 32.24, Math.PI, .4, .1, { tw: 64, th: 16, bg: '#d4a41e', fg: '#111', size: 11 });
  // camera room monitors and the lab
  s.monA = J.rtp.screen(L.root, .7, .52, 160, 120); s.monA.m.position.set(-11.2, 1.65, 35.1);
  s.monB = J.rtp.screen(L.root, .7, .52, 160, 120); s.monB.m.position.set(-10.3, 1.65, 35.1);
  J.wbox(2.6, .85, .6, 'panel', -10.2, .42, 35.4, L.root); J.addCol(-11.5, 35.1, -8.9, 35.7, -1, .9);
  for (const x of [-11.2, -10.3]) { J.box(.07, .5, .07, J.col(0x24282c), x, 1.12, 35.07, L.root); J.box(.3, .03, .2, J.col(0x24282c), x, .865, 35.2, L.root); }   // monitor stands on the desk
  J.wbox(2, .85, .7, 'white', -8.75, .42, 49, L.root); J.addCol(-9.75, 48.65, -7.75, 49.35, -1, .9);
  // outside the lab: the service rail
  J.wbox(.6, .1, 7.5, 'grate', -13.4, -.05, 48.75, L.root); J.box(.05, .05, 7.5, J.col(0xd4a41e), -13.65, 1.0, 48.75, L.root);
  // the mast blister outside the galley port
  s.blister = new THREE.Group(); L.root.add(s.blister); s.blister.position.set(9.6, 0, 16.3);
  J.sph(1.1, 8, 6, J.M('blis', { color: 0x9fb8c8, op: .35, dw: false, spec: 0xffffff, shin: 60 }), 0, 1.5, 0, s.blister);
  J.box(.3, .3, .05, J.col(0xd4a41e), -.6, 1.6, 0, s.blister).rotation.y = Math.PI / 2;
  return s;
};
// cargo hold, gym + simulator and observation deck (the rooms the old deck plan grew to the south)
RT.shipSouth = (L) => {
  const at = (a, b) => L.at(a, b);
  // cargo hold: crates along the walls, the empty B-7 crate, a loader; the aisle from the door stays clear
  const rk = J.seed(71);
  for (const [cx, cz] of [[6, 17], [7, 17], [6, 18], [9, 17], [12, 17], [12, 19], [6, 21], [12, 21]]) { const [x, z] = at(cx, cz), s = 1.2 + rk() * .4; L.solid(J.prop.crate(L.root, s, s * .9, s), x, z, s, s, s * .9, rk() * .3); }
  const b7 = at(7, 19);
  L.solid(J.prop.crate(L.root, 1.6, 1.1, 1.2, 'rust'), b7[0], b7[1], 1.6, 1.2, 1.1);
  RT.label(L, ['B-7'], b7[0], .8, b7[1] + .63, 0, .8, .25, { tw: 64, th: 20, bg: '#d8d2b0', fg: '#1a1a1a', size: 14 });
  const ld = new THREE.Group(); J.box(1.4, 1, 2.2, J.col(0xc8a020), 0, .7, 0, ld); J.box(1.2, 1.2, .1, J.col(0x333333), 0, 1.8, -.6, ld); J.box(.1, 2.4, .1, J.col(0x333333), -.5, 1.2, 1.1, ld); J.box(.1, 2.4, .1, J.col(0x333333), .5, 1.2, 1.1, ld);
  L.solid(ld, at(9, 18)[0], at(9, 18)[1] + .2, 1.4, 2.4, 2.4);
  RT.label(L, [J.tx('CARGO HOLD', 'KARGO AMBARI')], at(12, 16)[0] - .1, 1.75, at(12, 16)[1] - 1.27, Math.PI, 1.6, .24, { tw: 160, th: 22, bg: '#d4a41e', fg: '#111', size: 14 });
  // gym + simulator
  const tm = new THREE.Group(); J.box(.8, .25, 2, J.col(0x2a2c30), 0, .12, 0, tm); J.box(.06, 1.2, .06, J.col(0x555555), -.35, .7, -.9, tm); J.box(.06, 1.2, .06, J.col(0x555555), .35, .7, -.9, tm); J.box(.8, .1, .3, J.col(0x555555), 0, 1.3, -.9, tm);
  L.solid(tm, at(4, 23)[0] + .3, at(4, 23)[1] + .3, .8, 2, 1.3);
  const bk = new THREE.Group(); J.box(.3, .6, 1.2, J.col(0x7a1c1c), 0, .3, 0, bk); J.box(.4, .1, .3, J.col(0x111111), 0, .9, .3, bk); J.box(.5, .05, .1, J.col(0x555555), 0, 1.1, -.5, bk);
  L.solid(bk, at(6, 23)[0], at(6, 23)[1] + .2, .5, 1.2, 1.1);
  const sm = new THREE.Group(); J.cyl(1, 1.3, 2, 8, J.M('simc', { tex: 'white' }), 0, 1, 0, sm); J.box(1, 1.2, .1, J.col(0x1a1a1a), 0, 1, 1.1, sm);
  L.solid(sm, at(5, 25)[0], at(5, 25)[1] + .4, 2.4, 2.4, 2);
  RT.label(L, [J.tx('GYM / SIMULATOR', 'SPOR / SİMÜLATÖR')], at(8, 22)[0], 3.0, at(8, 22)[1] - .17, Math.PI, 1.6, .24, { tw: 160, th: 22, bg: '#2a2c30', fg: '#e8e2d0', size: 13 });
  // observation deck: benches facing the big windows, a telescope
  for (const [cx, cz] of [[10, 25], [12, 24]]) { const [x, z] = at(cx, cz); L.solid(J.wbox(1.8, .45, .5, 'wood', x, .22, z, L.root), x, z, 1.8, .5, .45); }
  const ts = J.rtp.telescope(L.root);
  L.solid(ts, at(12, 26)[0] + .25, at(12, 26)[1] + .1, .9, .9, 1.6, .55);
  RT.label(L, [J.tx('OBSERVATION DECK', 'GÖZLEM GÜVERTESİ')], at(11, 22)[0], 3.0, at(11, 22)[1] - .17, Math.PI, 1.8, .24, { tw: 160, th: 22, bg: '#2d4f9e', fg: '#fff', size: 14 });
};
// what is outside the windows
RT.exterior = (L, kind) => {
  const g = new THREE.Group(); L.root.add(g); L.ext = g;
  if (kind === 'pad') {
    RT.env({ fog: [0x05070c, 30, 260], hemi: [0x3a4458, 0x101010, .55] });
    const lowY = -38;
    const gb = new J.GB(); gb.quadS('concrete', [-80, lowY, 60], [80, lowY, 60], [80, lowY, -160], [-80, lowY, -160], [0, 1, 0], 4, 20); gb.build(g);
    for (let x = -60; x <= 60; x += 6) J.box(.1, 2.5, .1, J.col(0x777777), x, lowY + 1.25, -26, g);
    for (let i = 0; i < 8; i++) { const x = -40 + i * 11; J.box(.6, .3, .6, J.M('wl', { basic: true, color: 0xfff0c0 }), x, lowY + 6, -30, g); L.light(x, lowY + 6, -30, 0xffe2b0, 2, 40, { always: true }); }
    const tw = J.makeTower(); tw.position.set(9, lowY, -1); tw.scale.set(1, 1, 1); g.add(tw);
    L.light(4, 4, -6, 0xffe2b8, 1.2, 14, { always: true });
    RT.stars(L, 700);
  } else if (kind === 'space') {
    RT.env({ fog: null, hemi: [0x40485a, 0x101010, .45], sun: [0xfff6e8, .9, [40, 30, -60]] });
    const e = J.sph(60, 24, 16, J.M('earth', { color: 0x2a5a9a, emissive: 0x0a1a30, fog: false }), 0, -75, -40, g); L.earth = e;
    RT.stars(L);
  } else if (kind === 'jupiter') {
    RT.env({ fog: null, hemi: [0x5a5048, 0x101010, .45], sun: [0xfff0e0, .7, [60, 20, -40]] });
    const j = J.makeJupiter(150); j.position.set(40, -20, -260); g.add(j); L.jup = j;
    const j2 = J.makeJupiter(70); j2.position.set(170, 10, 16); g.add(j2);   // seen through the galley port
    RT.stars(L);
  } else if (kind === 'europa') {
    RT.env({ fog: null, hemi: [0x56607a, 0x101010, .5], sun: [0xfff0e0, .8, [60, 30, -40]] });
    const j = J.makeJupiter(170); j.position.set(-120, 40, -330); g.add(j); L.jup = j;
    const eu = J.makeEuropa(90); eu.position.set(40, -120, -60); g.add(eu);
    const st = J.makeStation(); st.position.set(52, -2, 24); st.rotation.y = Math.PI; g.add(st); L.station = st;   // well clear of the hull, docking arm toward the ship
    L.light(38, 4, 24, 0xffd8a0, 1.1, 34, { always: true });
    RT.stars(L);
  } else if (kind === 'callisto') {
    RT.env({ fog: [0x05060a, 40, 300], hemi: [0x6a7080, 0x202020, .5], sun: [0xfff6e8, .8, [80, 60, -30]] });
    const gb = new J.GB(); gb.quadS('rock', [-200, -2.6, 200], [200, -2.6, 200], [200, -2.6, -200], [-200, -2.6, -200], [0, 1, 0], 6, 25); gb.build(g);
    for (let i = 0; i < 30; i++) { const r = new THREE.Mesh(new THREE.TorusGeometry(4 + Math.random() * 8, .6, 3, 12), J.M('crater', { tex: 'rock' })); r.rotation.x = Math.PI / 2; r.position.set((Math.random() - .5) * 300, -2.6, (Math.random() - .5) * 300); if (Math.hypot(r.position.x, r.position.z - 25) > 30) g.add(r); }
    const j = J.makeJupiter(110); j.position.set(-160, 70, -320); g.add(j);
    RT.stars(L);
  }
  return g;
};

/* ---------- live frame and clock ---------- */
RT.cam = (name) => { $('camName').textContent = name; };
})();
