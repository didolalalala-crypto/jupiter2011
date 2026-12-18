'use strict';
/* Jüpiter 2011, shared level helpers, maps, tapes 1–2.
   Chronology (fan lore of the 2011 Jupiter Incident): Odyssey 9 launches 23 March 2011 → seven months of travel →
   arrives at the Europa Research Station (238 staff, silent) → night of 2 November 2011: camera room (Darren, then Joe),
   near the armory (Mateo's call, Case "I got a gun", scratch, reloading), escape pods (Pip's engine starter, Forrest's
   failed pod, comms die) → Case is the only survivor. */
(() => {
const G = J.G, P = G.P, A = J.A, CS = J.CS;
const LV = J.LV = {};
J.TAPES = [];
const $ = J.$;

/* ---------- helpers ---------- */
LV.carve = (W, H, fn) => {
  const g = [...Array(H)].map(() => Array(W).fill('#'));
  const api = {
    rect(x0, z0, x1, z1, c) { for (let z = z0; z <= z1; z++) for (let x = x0; x <= x1; x++) g[z][x] = c; },
    set(x, z, c) { g[z][x] = c; },
    lights(x0, z0, x1, z1, sx, sz = sx) { for (let z = z0; z <= z1; z++) for (let x = x0; x <= x1; x++) if ((x - x0) % sx === Math.floor(sx / 2) && (z - z0) % sz === Math.floor(sz / 2) && g[z][x] !== '#') g[z][x] = '*'; }
  };
  fn(api); return g.map(r => r.join(''));
};
LV.env = (o) => {
  // darker, foggier than the level asks for: everything a little more frightening
  J.scene.fog = o.fog ? new THREE.Fog(o.fog[0], o.fog[1] * .8, o.fog[2] * .85) : null;
  const h = o.hemi || [0x8090a0, 0x202020, .3]; J.hemi.color.set(h[0]); J.hemi.groundColor.set(h[1]); J.hemi.intensity = h[2] * .72;
  const s = o.sun || [0xffffff, 0]; J.sun.color.set(s[0]); J.sun.intensity = s[1]; if (s[2]) J.sun.position.set(...s[2]);
  J.post.uTint.value.set(...(o.tint || [1, 1, 1]));
  J.flash.distance = o.flashD || 26;
};
LV.sky = (L, o = {}) => {
  const stars = J.makeStars(o.n || 1400, 800); L.root.add(stars); L.sky = [stars];
  if (o.jup) { const j = J.makeJupiter(o.jup[3] || 120); j.position.set(o.jup[0], o.jup[1], o.jup[2]); L.root.add(j); L.sky.push(j); L.jup = j; }
  if (o.eur) { const e = J.makeEuropa(o.eur[3] || 20); e.position.set(o.eur[0], o.eur[1], o.eur[2]); L.root.add(e); L.sky.push(e); }
  L.every(() => { for (const s of L.sky) if (s.isPoints) s.position.copy(J.cam.position); });
};
LV.europaSky = (L, o = {}) => {
  const c = o.c || [40, 0, 20];
  const eu = new THREE.Mesh(new THREE.SphereGeometry(560, 72, 48), J.europaMat()); eu.position.set(c[0], -260, c[2] - 780); eu.rotation.set(.3, .8, 0); L.root.add(eu);
  const j = J.makeJupiter(150); j.position.set(c[0] - 120, 110, c[2] + 720); L.root.add(j); L.jup = j;
  return eu;
};
LV.npc = (L, id, x, z, yaw = 0, o = {}) => {
  const m = J.makeHuman(id, o); L.root.add(m.root); m.root.userData.noCol = true; m.root.position.set(x, 0, z);
  const n = { id, m, x, z, yaw, mode: o.mode || 'idle', spd: 0, goal: null, look: !!o.look, name: J.CREW[id].name, lie: !!o.lie, yOff: o.y || 0, ghost: !!(o.lie || o.mode === 'sit' || o.ghost) };
  n.col = J.addCol(x - .3, z - .3, x + .3, z + .3, -1, 1.8); n.col.noRay = true;
  (L.npcs || (L.npcs = [])).push(n);
  if (L.settled && J.settleNpcs) setTimeout(() => { if (J.G.L === L) J.settleNpcs(L); }, 0);   // placed during a scene: same spacing rules
  m.root.rotation.order = 'YXZ';
  L.every((dt) => {
    m.sleeping = n.lie && !n.awake;
    if (n.lie) { m.root.position.set(n.x, n.yOff, n.z); m.root.rotation.set(-Math.PI / 2, n.yaw, 0); n.col.on = false; J.animHuman(m, dt * .25, 0, 'idle'); m.head.rotation.y = Math.sin(m.t * .5) * .15; return; }
    if (n.goal) {
      const dx = n.goal[0] - n.x, dz = n.goal[1] - n.z, d = Math.hypot(dx, dz);
      if (d < .15) { if (n.queue && n.queue.length) { const q = n.queue.shift(); n.goal = [q[0], q[1], n.goal[2]]; } else { n.goal = null; n.spd = 0; if (n.res) n.res(); } }
      else { const s = Math.min(d, n.goal[2] * dt); n.x += dx / d * s; n.z += dz / d * s; n.yaw += J.angDiff(n.yaw, Math.atan2(dx, dz)) * Math.min(1, dt * 8); n.spd = n.goal[2]; }
    } else n.spd = 0;
    if (n.look && !n.goal) n.yaw += J.angDiff(n.yaw, Math.atan2(P.x - n.x, P.z - n.z)) * Math.min(1, dt * 3);
    m.root.position.set(n.x, J.groundFn(n.x, n.z) + (n.mode === 'sit' ? (n.yOff || 0) : Math.max(0, n.yOff || 0)), n.z); m.root.rotation.y = n.yaw;
    n.col.x0 = n.x - .3; n.col.x1 = n.x + .3; n.col.z0 = n.z - .3; n.col.z1 = n.z + .3; n.col.on = !n.ghost && m.root.visible;
    J.animHuman(m, dt, n.spd, n.mode);
  });
  // walks around walls: the level's grid gives a route, the last point is exactly where it was asked to go
  n.go = (x, z, s = 1.6) => new Promise(r => { const pts = L.route ? L.route(n.x, n.z, x, z) : [[x, z]]; const f = pts.shift(); n.queue = pts; n.goal = [f[0], f[1], s]; n.res = r; });
  n.path = async (pts, s = 1.6) => { for (const p of pts) await n.go(p[0], p[1], s); };
  n.hide = () => { m.root.visible = false; n.col.on = false; };
  n.show = () => { m.root.visible = true; };
  return n;
};
// a conversation with a choice in it (J.convo); the prompt follows the NPC like LV.talk
LV.talkTree = (L, n, nodes, label) => new Promise(res => {
  const it = L.interact(n.x, 1.5, n.z, label || (() => J.tx('Talk: ', 'Konuş: ') + J.CREW[n.id].short), async () => {
    if (L.talking) return;
    it.on = false; const was = n.look; n.look = true; L.talking = true;
    try { await J.convo(L, nodes, { them: n.id }); } finally { L.talking = false; }
    n.look = was; n.talked = true; res();
  }, { r: 2.4, cond: () => !L.talking });
  L.every(() => { it.x = n.x; it.z = n.z; });
});
// a personal thing on the ship, drawn on a little canvas; looking at it gives you something to talk about
LV.item = (L, key, o) => {
  const c = document.createElement('canvas'); c.width = o.pw || 64; c.height = o.ph || 64; const x = c.getContext('2d'); x.imageSmoothingEnabled = false; o.draw(x, c.width, c.height);
  const m = new THREE.Mesh(new THREE.PlaneGeometry(o.w, o.h), J.M('item_' + key + J.set.lang, { basic: true, po: true, tex: J.canvasTex(c, false) }));
  m.position.set(o.x, o.y, o.z); m.rotation.set(o.rx || 0, o.ry || 0, 0); L.root.add(m);
  if (o.box) { const bx = J.box(...o.box, L.root); bx.userData.noCol = true; m.userData.under = bx; }
  m.userData.lvItem = key; m.userData.settle = o.rx ? 'down' : 'wall'; if (o.rx) m.userData.yOff = o.box ? o.box[1] + .003 : .003;
  m.userData.ix = L.interact(o.x, o.y, o.z, () => J.tx(...o.label), async (it) => { if (L.talking) return; it.on = false; J.bond.know(key); A.clip(.15); L.talking = true; const v = J.inspect(o.draw, c.width, c.height, J.tx(...o.label).replace(/^(Look|Bak): /, '')); try { await J.convo(L, o.look, {}); v.autoClose(2.5); await v.done; } finally { v.close(); L.talking = false; } }, { r: 2.2, cond: () => !L.talking && (!o.cond || o.cond()) });
  return m;
};
const crayon = (x, col, pts, w = 2) => { x.strokeStyle = col; x.lineWidth = w; x.beginPath(); pts.forEach(([a, b], i) => i ? x.lineTo(a, b) : x.moveTo(a, b)); x.stroke(); };
// the five personal things on Odyssey 9 (day 3)
LV.crewItems = (L) => {
  const at = (a, b) => L.at(a, b), early = () => L.stage <= 1, hand = (x, t, a, b, s = 9, c = '#2a2a6a') => { x.fillStyle = c; x.font = s + 'px VT323'; x.fillText(t, a, b); };
  // Forrest: a printout of Earth his dad posted back, with a pencil line ruled under the horizon
  LV.item(L, 'forrest_item', { pw: 64, ph: 48, w: .46, h: .345, x: at(3, 2)[0], y: 1.55, z: at(3, 2)[1] - 1.22, cond: early,
    draw: (x, w, h) => { x.fillStyle = '#f2efe6'; x.fillRect(0, 0, w, h); x.fillStyle = '#0b1220'; x.fillRect(3, 3, w - 6, 30); x.fillStyle = '#4a7ab8'; x.beginPath(); x.ellipse(32, 52, 46, 26, 0, Math.PI, 0); x.fill(); x.fillStyle = '#e8eef4'; x.fillRect(14, 28, 9, 2); x.fillRect(36, 27, 12, 2); x.strokeStyle = '#555'; x.lineWidth = 1; x.beginPath(); x.moveTo(3, 34.5); x.lineTo(61, 31.5); x.stroke(); hand(x, J.tx('Straight? -Dad', 'Düz mü? -Baban'), 4, 44, 9, '#444'); },
    label: ['Look: a printed photo', 'Bak: basılı bir fotoğraf'],
    look: [['me', 'Earth from orbit, printed and posted back. Somebody\'s ruled a pencil line under the horizon. "Straight? Dad."', 'Yörüngeden Dünya, basılıp geri yollanmış. Biri ufkun altına kurşun kalemle cetvel çekmiş. "Düz mü? Baban."']] });
  // Mateo: his tape deck on the barrel in engineering
  LV.item(L, 'mateo_item', { pw: 64, ph: 40, w: .26, h: .16, x: at(26, 3)[0], y: 1.03, z: at(26, 3)[1] + .05, rx: -Math.PI / 2, cond: early, box: [.3, .08, .2, J.col(0x2a2c30), at(26, 3)[0] - .05, 1.0, at(26, 3)[1] + .05],
    draw: (x, w, h) => { x.fillStyle = '#222'; x.fillRect(0, 0, w, h); x.fillStyle = '#e8e0c8'; x.fillRect(4, 4, w - 8, 18); hand(x, J.tx('STREET 21.03', 'SOKAK 21.03'), 6, 12, 10, '#1a3a8a'); hand(x, J.tx('+8 s room', '+8 sn oda'), 6, 20, 8, '#1a3a8a'); x.fillStyle = '#888'; x.beginPath(); x.arc(20, 30, 5, 0, 7); x.arc(44, 30, 5, 0, 7); x.fill(); },
    label: ['Look: a tape deck', 'Bak: bir teyp'],
    look: [['me', 'Mateo\'s tape deck. "Street, 21.03." Under it, smaller: "+8 s room".', 'Mateo\'nun teybi. "Sokak, 21.03." Altında, daha küçük: "+8 sn oda".']] });
  // Joe: a postcard from his Mum, pinned by his bunk
  LV.item(L, 'joe_item', { pw: 64, ph: 44, w: .34, h: .23, x: at(6, 2)[0] - 1.22, y: 1.35, z: at(6, 2)[1] + .3, ry: Math.PI / 2, cond: early,
    draw: (x, w, h) => { x.fillStyle = '#f2ead8'; x.fillRect(0, 0, w, h); J.tx('Joey - the mug\'s|on the shelf. I\'m|using the small one|till you\'re back.|6 yrs Tuesday. Mum', 'Joey - kupa rafta.|Sen dönene kadar|küçüğünü|kullanıyorum. Salı|6 yıl. Annen').split('|').forEach((l, i) => hand(x, l, 3, 9 + i * 8)); },
    label: ['Look: a postcard', 'Bak: bir kartpostal'],
    look: [['me', '"Joey. The mug\'s on the shelf. I\'m using the small one till you\'re back. Six years Tuesday. Mum."', '"Joey. Kupa rafta. Sen dönene kadar küçüğünü kullanıyorum. Salı altı yıl. Annen."'], ['me', 'Six years of what?', 'Altı yıl. Neyin?']] });
  // Pip: the name plate on his locker, still Lang's under a strip of tape
  LV.item(L, 'parappa_item', { pw: 64, ph: 20, w: .4, h: .125, x: at(19, 1)[0], y: 1.7, z: at(19, 1)[1] - 1.22, cond: early,
    draw: (x, w, h) => { x.fillStyle = '#9aa0a4'; x.fillRect(0, 0, w, h); hand(x, 'J. B. LANG', 6, 14, 12, '#2a2c30'); x.fillStyle = '#ecebe4'; x.fillRect(2, 3, 50, 13); x.fillStyle = '#d8d6ce'; x.fillRect(46, 3, 6, 5); hand(x, 'PIP', 5, 13, 11, '#1a1a1a'); },
    label: ['Look: a locker name plate', 'Bak: bir dolap etiketi'],
    look: [['me', 'Pip\'s locker. His name\'s on a strip of tape. Under the peeling corner, the plate still says J. B. LANG.', 'Pip\'in dolabı. Adı bir bant parçasının üstünde yazıyor. Kalkan köşenin altında plaka hâlâ J. B. LANG diyor.']] });
  // Darren: the crew photo he took at the pad, with himself not in it
  LV.item(L, 'darren_item', { pw: 64, ph: 48, w: .4, h: .3, x: at(20, 7)[0], y: 2.05, z: at(20, 7)[1] - 1.22, cond: early,
    draw: (x, w, h) => { x.fillStyle = '#f0ece0'; x.fillRect(0, 0, w, h); x.fillStyle = '#9cc0e0'; x.fillRect(3, 3, w - 6, 24); x.fillStyle = '#c8b898'; x.fillRect(3, 27, w - 6, 10); x.fillStyle = '#8a8c90'; x.fillRect(46, 6, 6, 22); const cs = ['#d0602a', '#2b4a78', '#dedcd2', '#d0602a', '#2b4a78']; cs.forEach((c, i) => { x.fillStyle = c; x.fillRect(8 + i * 7, 20, 4, 9); x.fillStyle = '#d8b090'; x.fillRect(8 + i * 7, 16, 4, 4); }); hand(x, 'PAD 39-B  21.03', 4, 45, 8, '#3a3a3a'); },
    label: ['Look: a crew photo', 'Bak: bir ekip fotoğrafı'],
    look: [['me', 'The crew at the pad. Five of us squinting into the sun. No Darren. He\'s the one holding the camera.', 'Rampada ekip. Beşimiz güneşe gözlerimizi kısmışız. Darren yok. Kamera onda.']] });
};
// talk to an NPC (prompt follows them); resolves after the conversation
LV.talk = (L, n, lines, label) => new Promise(res => {
  const it = L.interact(n.x, 1.5, n.z, label || ('Konuş: ' + J.CREW[n.id].short), async () => {
    it.on = false; const was = n.look; n.look = true;
    for (const [who, txt] of lines) await L.say(who === 'me' ? J.CREW[L.def.crew].name : who === 'them' ? n.name : who, txt);
    n.look = was; n.talked = true; res();
  }, { r: 2.4 });
  L.every(() => { it.x = n.x; it.z = n.z; });
});
LV.ground = (L, mat, x0, z0, x1, z1, y = 0, seg = 8, ts = 3) => { const gb = new J.GB(); gb.quadS(mat, [x0, y, z1], [x1, y, z1], [x1, y, z0], [x0, y, z0], [0, 1, 0], ts, seg); gb.build(L.root); };
LV.note = async (L, title, lines) => { J.ui.toast(title, 2.5); for (const l of lines) await L.say('Kayıt', l, Math.max(3, l.length * .06 + 1.2)); };
LV.log = (L, x, y, z, title, lines, label) => {   // a little cassette recorder lying around: lore
  const m = J.prop.tape(L.root); m.position.set(x, y, z); m.rotation.y = Math.random() * 6;
  return m.userData.ix = L.interact(x, y + .2, z, label || ('Kayıt: ' + title), () => { LV.note(L, title, lines); L.flags['log_' + title] = 1; }, { once: true, r: 2 });
};
LV.multiTex = (lines, w = 256, h = 128, bg = '#0b1a26', fg = '#cfe6ff', size = 16) => {
  const c = document.createElement('canvas'); c.width = w; c.height = h; const x = c.getContext('2d');
  x.fillStyle = bg; x.fillRect(0, 0, w, h); x.fillStyle = fg; x.font = 'bold ' + size + 'px monospace'; x.textBaseline = 'top';
  lines.forEach((l, i) => x.fillText(l, 10, 8 + i * (size + 6)));
  return J.canvasTex(c, false);
};
LV.panel = (L, lines, x, y, z, ry, w = 2.4, h = 1.2, o = {}) => {
  const m = new THREE.Mesh(new THREE.PlaneGeometry(w, h), J.M('pnl' + lines.join('|'), { basic: true, po: true, tex: LV.multiTex(lines, o.tw || 256, o.th || 128, o.bg, o.fg, o.size) }));
  m.position.set(x, y, z); m.rotation.y = ry || 0; L.root.add(m); if (!o.parent && !o.free) m.userData.settle = 'sign'; return m;
};
LV.knock = (x, z, n = 3) => { const [v, p] = A.at(x, z, 30); for (let i = 0; i < n; i++) { A.tone(95, .18, 'sine', .3 * v + .03, p, 60, .002, i * .34); A.nz(.1, .2 * v + .02, 400, 1.5, p, 'lowpass', i * .34); } };
// tape 2: small keys peek now and then; the big one comes rarely (after the 2nd fuse), walks to you, flees from light
LV.director2 = (L) => {
  if (L.dirOn) return; L.dirOn = true;
  const fuses = () => (L.flags.f1 ? 1 : 0) + (L.flags.f2 ? 1 : 0) + (L.flags.f3 ? 1 : 0);
  let peekT = 6, bigT = -1, big = null, first = true, knockT = 20;
  L.every((dt) => {
    if (L.power || L.cine || L.dead) return;
    const nf = fuses();
    knockT -= dt; if (knockT <= 0) { knockT = J.rnd(25, 45); const s = L.spot(8, 20); if (s) LV.knock(s[0], s[1], 3 + (Math.random() * 3 | 0)); }
    if (nf >= 1) {
      peekT -= dt;
      if (peekT <= 0) {
        peekT = J.rnd(18, 30);
        if (!G.ens.some(e => e.alive && e.type === 'kucuk')) {
          L.peekN = Math.min(2, (L.peekN || .5) * 2);
          for (let k = 0; k < L.peekN; k++) { const s = L.spot(7, 16, true); if (s) L.spawn('kucuk', s[0], s[1], { state: 'peek', life: J.rnd(2.5, 4.5), drop: false }); }
          A.kiesChant(.3, 0, 3, 1.5);
        }
      }
    }
    if (nf >= 2 && bigT < 0 && !big) bigT = 8;
    if (bigT >= 0 && (!big || !big.alive)) {
      bigT -= dt;
      if (bigT <= 0) {
        const s = L.spot(16, 32, false);
        if (!s) { bigT = 3; return; }
        bigT = 1e9;
        big = L.spawn('keis', s[0], s[1], { state: 'stalk', lightFlee: true, lightDespawn: true, oneHit: true, drop: false, sight: 14, stalkMul: 1.15, dmgMul: .9,
          onGone: () => { big = null; bigT = J.rnd(45, 70); } });
        if (first) { first = false; J.ui.toast('Büyük Keis geliyor. Işık onu kovar: feneri (F) yüzüne tut! Ya da bir dolaba saklan (E).', 7); }
      }
    }
  });
};
// set dressing for station/ship grids: pipe runs under the ceiling, wall vents, papers, cans and stains on the floor
LV.dress = (L, o = {}) => {
  const r = J.seed(o.seed || 7), gb = new J.GB(), W = L.gw, H = L.gh, rows = L.rows, pz = o.pipes || '.';
  const ch = (x, z) => (z < 0 || z >= H || x < 0 || x >= W) ? ' ' : (rows[z][x] || ' ');
  const wall = (x, z) => { const c = ch(x, z); return c === '#' || c === 'W'; };
  const paper = J.M('paper', { color: 0xd8d2c0, flat: true }), can = J.col(0x8a3a2a), blk = LV.stainMat();
  for (let z = 0; z < H; z++) for (let x = 0; x < W; x++) {
    const c = ch(x, z); if (c === '#' || c === 'W' || c === ' ' || c === 'D' || c === 'L') continue;
    const h = L.ceilH[z * W + x]; if (!h) continue;
    const [cx, cz] = L.at(x, z), x0 = cx - CS / 2, x1 = cx + CS / 2, z0 = cz - CS / 2, z1 = cz + CS / 2;
    const piped = pz.includes(c) || (c === '*' && pz.includes('.'));
    if (piped) {
      if (wall(x, z - 1)) { gb.box('rust', x0, h - .34, z0 + .1, x1, h - .18, z0 + .26); gb.box('dark', x0, h - .52, z0 + .08, x1, h - .44, z0 + .16); }
      if (wall(x + 1, z)) gb.box('rust', x1 - .26, h - .34, z0, x1 - .1, h - .18, z1);
      if (wall(x, z + 1) && r() < .5) gb.box('dark', x0, h - .3, z1 - .2, x1, h - .2, z1 - .1);
    }
    for (const [dx, dz] of [[0, -1], [1, 0], [0, 1], [-1, 0]]) {
      if (ch(x + dx, z + dz) !== '#' || r() > .1) continue;   // vents only on solid walls (not on windows)
      const wx = cx + dx * (CS / 2 - .03), wz = cz + dz * (CS / 2 - .03), hw = .35;
      if (dx) gb.box('grate', wx - .03, 2.0, wz - hw, wx + .03, 2.4, wz + hw); else gb.box('grate', wx - hw, 2.0, wz - .03, wx + hw, 2.4, wz + .03);
    }
    if (o.clean) continue;
    // litter keeps to the edges of a room (where it would be kicked), clustered, never in a perfectly even sprinkle
    const edge = () => { const a = r() * 6.283, d = .6 + r() * .55; return [cx + Math.cos(a) * d, cz + Math.sin(a) * d]; };
    if (r() < .11) { const [px, pz] = edge(); for (let k = 0; k < 2 + (r() * 3 | 0); k++) { const p = J.box(.21 + r() * .06, .01, .29 + r() * .05, paper, px + (r() - .5) * .5, .01 + k * .002, pz + (r() - .5) * .5, L.root); p.rotation.y = r() * 6; (L._litter = L._litter || []).push(p); } }
    if (r() < .04) { const [px, pz] = edge(); const cn = J.cyl(.05, .05, .13, 6, can, px, .05, pz, L.root); cn.rotation.z = Math.PI / 2; cn.rotation.y = r() * 6; (L._litter = L._litter || []).push(cn); }
    if (r() < .06) { const rad = .45 + r() * .7, s = new THREE.Mesh(new THREE.PlaneGeometry(rad * 2, rad * (1.1 + r() * .9)), blk); s.rotation.x = -Math.PI / 2; s.rotation.z = r() * 6; s.position.set(cx + (r() - .5) * 1.4, .015, cz + (r() - .5) * 1.4); L.root.add(s); (L._litter = L._litter || []).push(s); }
  }
  gb.build(L.root);
};
// a stain that soaks into the floor: several overlapping soft blotches, no hard edge, never read as a hole
LV.stainMat = () => LV._stainM || (LV._stainM = (() => {
  const c = document.createElement('canvas'); c.width = c.height = 128; const x = c.getContext('2d'), r = J.seed(515);
  for (let i = 0; i < 14; i++) { const px = 64 + (r() - .5) * 60, py = 64 + (r() - .5) * 60, rad = 12 + r() * 30, g = x.createRadialGradient(px, py, 1, px, py, rad); g.addColorStop(0, 'rgba(255,255,255,.5)'); g.addColorStop(1, 'rgba(255,255,255,0)'); x.fillStyle = g; x.fillRect(0, 0, 128, 128); }
  const g = x.createRadialGradient(64, 64, 20, 64, 64, 64); g.addColorStop(0, 'rgba(0,0,0,0)'); g.addColorStop(1, 'rgba(0,0,0,1)'); x.globalCompositeOperation = 'destination-out'; x.fillStyle = g; x.fillRect(0, 0, 128, 128);
  return new THREE.MeshBasicMaterial({ map: J.smoothTex(c), color: 0x2a2118, transparent: true, opacity: .5, depthWrite: false, polygonOffset: true, polygonOffsetFactor: -1, polygonOffsetUnits: -1 });
})());
// an uneven stain: a ring of points at random distances, not a regular polygon
LV.blot = (r, rad) => { const sh = new THREE.Shape(), n = 11; for (let i = 0; i <= n; i++) { const a = i / n * 6.283, d = rad * (.62 + r() * .5); if (!i) sh.moveTo(Math.cos(a) * d, Math.sin(a) * d); else sh.lineTo(Math.cos(a) * d, Math.sin(a) * d); } return new THREE.ShapeGeometry(sh); };
LV.setPos = (x, z, yaw = 0, y) => { P.x = x; P.z = z; P.yaw = yaw; P.pitch = 0; P.y = y !== undefined ? y : J.groundAt(x, z, 50); P.vx = P.vz = 0; };
LV.nearestPick = (L, kind) => { let b = null, bd = 1e9; for (const p of L.picks) { if (!p.on || p.kind !== kind) continue; const d = Math.hypot(p.x - P.x, p.z - P.z); if (d < bd) { bd = d; b = [p.x, p.mesh.position.y + .5, p.z]; } } return b; };
LV.nearestEnemy = () => { let b = null, bd = 1e9; for (const e of G.ens) { if (!e.alive || e.state === 'script') continue; const d = Math.hypot(e.x - P.x, e.z - P.z); if (d < bd) { bd = d; b = [e.x, e.y + 1.6, e.z]; } } return b; };
LV.nearestNpc = (list) => { let b = null, bd = 1e9; for (const n of list) { if (n.talked || !n.m.root.visible) continue; const d = Math.hypot(n.x - P.x, n.z - P.z); if (d < bd) { bd = d; b = [n.x, 1.9, n.z]; } } return b; };
LV.ghost = (L, type, x, z, yaw) => { const e = L.spawn(type, x, z, { state: 'script', deaf: true, yaw, drop: false }); e.yaw = yaw; return e; };
LV.remove = (e) => { e.alive = false; e.gone = true; J.scene.remove(e.m.root); };
LV.looking = (x, y, z, dot = .93) => { const f = G.camFwd(), c = J.cam.position, dx = x - c.x, dy = y - c.y, dz = z - c.z, d = Math.hypot(dx, dy, dz); return (dx * f.x + dy * f.y + dz * f.z) / d > dot; };
LV.cine = async (L, on) => { L.cine = on; if (on) J.ui.obj(''); J.vmRoot.visible = !on; $('hud').style.opacity = on ? .0 : 1; $('prompt').textContent = ''; };
LV.keyRain = (n = 1) => {
  const box = $('keyrain'), labels = 'QWERTYUIOPASDFGHJKLZXCVBNM0123456789';
  for (let i = 0; i < n; i++) {
    const k = document.createElement('i'); k.textContent = labels[Math.random() * labels.length | 0];
    k.style.left = (Math.random() * 96) + 'vw'; box.appendChild(k);
    const sp = 40 + Math.random() * 60, rot = (Math.random() - .5) * 200; let y = -40, t0 = performance.now();
    const step = () => { const t = (performance.now() - t0) / 1000; y = -40 + t * t * sp * 9 + t * 60; k.style.transform = `translateY(${y}px) rotate(${rot * t}deg)`; if (y < innerHeight + 50) setTimeout(step, 16); else k.remove(); };
    step();
  }
};
LV.scatter = (L, rnd, cells, kind) => {
  for (const [cx, cz] of cells) {
    const [x, z] = L.at(cx, cz);
    if (kind === 'keys') J.makeHangingKeys(L.root, 6 + (rnd() * 6 | 0), 1, Math.min(3.1, L.ceilAt(x, z)) - .06, rnd).position.set(x, 0, z);
    else if (kind === 'chair') { const ch = J.prop.chair(L.root); ch.position.set(x + rnd() - .5, 0, z + rnd() - .5); ch.rotation.set(rnd() < .5 ? Math.PI / 2 : 0, rnd() * 6, 0); if (ch.rotation.x) ch.position.y = .25; }
    else if (kind === 'suit') { const m = J.makeHuman(J.pick(['mateo', 'joe', 'forrest']), { cos: J.COS[0], helmet: true }); m.root.position.set(x, 0, z); m.root.rotation.set(-Math.PI / 2, rnd() * 6, 0); m.root.position.y = .15; m.head.visible = false; L.root.add(m.root); }
  }
};

/* ---------- the Odyssey 9 (ship) ---------- */
const SHIP = [
  '############################',
  '######qqqq#ggggg#hhhhh#eeee#',
  'Wbbbb#q*qq#gg*gg#hh*hh#e*ee#',
  'Wb*bb#qqqq#ggggg#hhhhh#eeee#',
  'Wbbbb##D#####D#####D####D###',
  'WbbbbD..*...*...*...*...*..#',
  'Wbbbb###D####D#####D####L###',
  'Wbbbb#sssss#mmmm#ccccc#aaaaW',
  'Wb*bb#ss*ss#m*mm#cc*cc#a*aaW',
  '######sssss#mmmm#ccccc#aaaaW',
  '############################'
];
// the deck plan grows to the south: cargo hold, gym/simulator and an observation deck with big windows
const SHIPX = (() => {
  const g = SHIP.map(r => r.split('')); while (g.length < 18) g.push(Array(28).fill('#'));
  const rect = (x0, z0, x1, z1, c) => { for (let z = z0; z <= z1; z++) for (let x = x0; x <= x1; x++) g[z][x] = c; };
  rect(1, 11, 14, 16, 'K'); g[10][8] = 'D';       // cargo hold (from storage)
  rect(16, 11, 20, 15, 'y'); g[10][18] = 'D';     // gym + simulator (from the comms room)
  rect(22, 11, 26, 16, 'o'); g[10][24] = 'D';     // observation deck (through the airlock)
  for (let z = 11; z <= 16; z++) g[z][27] = 'W';
  for (let x = 22; x <= 26; x++) g[17][x] = 'W';
  for (const [x, z] of [[4, 13], [9, 13], [4, 15], [11, 15], [18, 13], [24, 13], [24, 15]]) g[z][x] = '*';
  return g.map(r => r.join(''));
})();
LV.shipZones = {
  K: { floor: 'concrete', wall: 'corr', ceil: 'dark', h: 5, li: 1.2, ld: 14 },
  y: { floor: 'carpet', wall: 'pad', ceil: 'pad', h: 3 },
  o: { floor: 'carpet', wall: 'hull', ceil: 'panel', h: 3.6, lc: 0xcfe0ff },
  b: { floor: 'grate', wall: 'panel', ceil: 'panel', h: 3.4, lc: 0xcfe0ff },
  q: { floor: 'carpet', wall: 'pad', ceil: 'pad', h: 2.8 },
  g: { floor: 'tile', wall: 'pad', ceil: 'panel', h: 3 },
  h: { floor: 'grate', wall: 'panel', ceil: 'panel', h: 3.2, lc: 0xe0a0ff },
  e: { floor: 'grate', wall: 'rust', ceil: 'dark', h: 3.6, lc: 0xffd8a0 },
  '.': { floor: 'floor', wall: 'pad', ceil: 'panel', h: 3, trim: 'hazard' },
  s: { floor: 'floor', wall: 'panel', ceil: 'dark', h: 3.2 },
  m: { floor: 'tile', wall: 'white', ceil: 'white', h: 3 },
  c: { floor: 'carpet', wall: 'panel', ceil: 'panel', h: 3 },
  a: { floor: 'floor', wall: 'hull', ceil: 'panel', h: 3 }
};
LV.buildShip = (L, o = {}) => {
  LV.env({ fog: [0x05060a, 6, 46], hemi: [0x30384a, 0x101010, o.calm ? .3 : .18] });
  LV.sky(L, o.sky || { jup: [-560, -40, 260, 170], eur: [300, 90, -520, 9] });
  L.grid(SHIPX, LV.shipZones, {}); LV.dress(L, { pipes: '.esK', seed: 22, clean: o.calm });
  L.surf = () => 'metal';
  const at = (a, b) => L.at(a, b);
  // quarters: two bunks
  L.b1 = L.bedFit([at(6, 3)[0] + .3, at(6, 3)[1]]); L.b2 = L.bedFit([at(9, 3)[0] - .3, at(9, 3)[1]]);
  L.solid(J.prop.bunk(L.root), L.b1[0], L.b1[1], 2, .92, 2, Math.PI / 2);
  L.solid(J.prop.bunk(L.root), L.b2[0], L.b2[1], 2, .92, 2, Math.PI / 2);
  L.locker(at(9, 1)[0] + .5, at(9, 1)[1] - .5, Math.PI);
  L.toolbox = at(6, 1);
  J.box(.7, .35, .4, J.col(0xb83a1e), L.toolbox[0], .97, L.toolbox[1] - .6, L.root); J.box(1.2, .8, .5, J.col(0x555a5e), L.toolbox[0], .4, L.toolbox[1] - .6, L.root); J.addCol(L.toolbox[0] - .6, L.toolbox[1] - .9, L.toolbox[0] + .6, L.toolbox[1] - .3, -1, 1.1);
  // galley
  L.solid(J.prop.table(L.root, 2.4, 1.1), at(13, 2)[0], at(13, 2)[1], 2.4, 1.1, .8);
  for (const dx of [-.8, 0, .8]) L.place(J.prop.chair(L.root), at(13, 2)[0] + dx, at(13, 2)[1] + .9, Math.PI);
  J.box(3, 1, .6, J.col(0x9a9ea0), at(12, 1)[0] + .8, .5, at(12, 1)[1] - .9, L.root); J.addCol(at(12, 1)[0] - .7, at(12, 1)[1] - 1.25, at(12, 1)[0] + 2.3, at(12, 1)[1] - .6, -1, 1);
  L.locker(at(15, 3)[0] + .5, at(15, 3)[1], -Math.PI / 2);
  // hydroponics
  for (const cx of [17.5, 20.5]) { const [x, z] = at(cx, 2); L.solid(J.prop.plants(L.root), x, z - .2, 2, .7, 2.2, Math.PI / 2); }
  L.locker(at(17, 1)[0] - .5, at(17, 1)[1] - .4, Math.PI);
  // engineering
  L.fb = J.prop.fusebox(L.root); L.solid(L.fb, at(25, 1)[0], at(25, 1)[1] - 1.05, 1.1, .3, 2.1);
  for (let i = 0; i < 3; i++) J.cyl(.12, .12, 3.6, 6, J.col(0x7a5a3a), at(23, 1)[0] - 1 + i * .35, 1.8, at(23, 1)[1] - 1.05, L.root);
  L.solid(J.prop.barrel(L.root, 0x3a3a3a), at(26, 3)[0], at(26, 3)[1], .7, .7, 1);
  L.locker(at(23, 3)[0] - .5, at(23, 3)[1] + .2, Math.PI / 2);
  // storage (cargo)
  for (const [cx, cz] of [[6, 7], [10, 7], [6, 9], [7, 9], [10, 9]]) { const [x, z] = at(cx, cz); L.solid(J.prop.crate(L.root, 1.3, 1.1, 1.3), x, z, 1.3, 1.3, 1.1); }
  L.locker(at(9, 9)[0], at(9, 9)[1] + .5, Math.PI);
  // med bay
  L.solid(J.prop.table(L.root, 2, .9), at(13, 8)[0], at(13, 8)[1], 2, .9, .8);
  L.locker(at(15, 9)[0] + .5, at(15, 9)[1] + .3, -Math.PI / 2);
  // camera / comms room (Darren's cameras)
  L.solid(J.prop.console(L.root), at(19, 7)[0], at(19, 7)[1] - .6, 1.4, .6, 1.5);
  L.solid(J.prop.console(L.root), at(21, 7)[0], at(21, 7)[1] - .6, 1.4, .6, 1.5);
  L.locker(at(17, 9)[0] - .5, at(17, 9)[1] + .3, Math.PI / 2);
  // airlock: label over its door, portholes to space
  LV.panel(L, ['HAVA KİLİDİ'], at(24, 6)[0], 2.85, at(24, 6)[1] - .18, Math.PI, 1.6, .26, { tw: 128, th: 22, bg: '#d4a41e', fg: '#111', size: 15 });
  // cargo hold: rows of crates, the empty B-7 crate, a loader
  const rk = J.seed(71);
  for (const [cx, cz] of [[2, 12], [3, 12], [6, 12], [7, 12], [11, 12], [12, 12], [2, 16], [6, 16], [7, 16], [10, 16], [13, 14]]) { const [x, z] = at(cx, cz), s = 1.2 + rk() * .4; L.solid(J.prop.crate(L.root, s, s * .9, s), x, z, s, s, s * .9, rk() * .3); }
  L.b7s = at(4, 14);
  L.solid(J.prop.crate(L.root, 1.6, 1.1, 1.2, 'rust'), L.b7s[0], L.b7s[1], 1.6, 1.2, 1.1);
  LV.panel(L, ['B-7'], L.b7s[0], .8, L.b7s[1] + .63, 0, .8, .25, { tw: 64, th: 20, bg: '#d8d2b0', fg: '#1a1a1a', size: 14 });
  const ld = new THREE.Group(); J.box(1.4, 1, 2.2, J.col(0xc8a020), 0, .7, 0, ld); J.box(1.2, 1.2, .1, J.col(0x333333), 0, 1.8, -.6, ld); J.box(.1, 2.4, .1, J.col(0x333333), -.5, 1.2, 1.1, ld); J.box(.1, 2.4, .1, J.col(0x333333), .5, 1.2, 1.1, ld);
  L.solid(ld, at(10, 14)[0], at(10, 14)[1], 1.4, 2.4, 2.4);
  L.locker(at(14, 11)[0] + .5, at(14, 11)[1] - .3, -Math.PI / 2);
  // gym + simulator
  const tm = new THREE.Group(); J.box(.8, .25, 2, J.col(0x2a2c30), 0, .12, 0, tm); J.box(.06, 1.2, .06, J.col(0x555555), -.35, .7, -.9, tm); J.box(.06, 1.2, .06, J.col(0x555555), .35, .7, -.9, tm); J.box(.8, .1, .3, J.col(0x555555), 0, 1.3, -.9, tm);
  L.solid(tm, at(17, 12)[0], at(17, 12)[1], .8, 2, 1.3);
  const bk = new THREE.Group(); J.box(.3, .6, 1.2, J.col(0x7a1c1c), 0, .3, 0, bk); J.box(.4, .1, .3, J.col(0x111111), 0, .9, .3, bk); J.box(.5, .05, .1, J.col(0x555555), 0, 1.1, -.5, bk);
  L.solid(bk, at(19, 12)[0], at(19, 12)[1], .5, 1.2, 1.1);
  L.sim = at(18, 15);
  const sm = new THREE.Group(); J.cyl(1, 1.3, 2, 8, J.M('simc', { tex: 'white' }), 0, 1, 0, sm); J.box(1, 1.2, .1, J.col(0x1a1a1a), 0, 1, 1.1, sm);
  L.solid(sm, L.sim[0], L.sim[1] - .3, 2.4, 2.4, 2);
  L.locker(at(20, 15)[0] + .5, at(20, 15)[1], -Math.PI / 2);
  // observation deck: benches facing the big windows, a telescope
  for (const [cx, cz] of [[23, 13], [25, 13], [23, 15]]) { const [x, z] = at(cx, cz); L.solid(J.wbox(1.8, .45, .5, 'wood', x, .22, z, L.root), x, z, 1.8, .5, .45); }
  const ts = new THREE.Group(); J.cyl(.04, .04, 1.3, 5, J.col(0x333333), 0, .65, 0, ts); const tb2 = J.cyl(.1, .14, 1, 8, J.col(0xdedcd2), 0, 1.4, .2, ts); tb2.rotation.x = 1.1;
  L.solid(ts, at(26, 16)[0], at(26, 16)[1], .4, .4, 1.6);
  LV.panel(L, ['GÖZLEM GÜVERTESİ'], at(24, 10)[0], 2.85, at(24, 10)[1] + .17, 0, 1.8, .24, { tw: 160, th: 22, bg: '#2d4f9e', fg: '#fff', size: 14 });
  // bridge
  for (const [cx, cz] of [[2, 3], [2, 7], [3, 5]]) L.solid(J.prop.console(L.root), at(cx, cz)[0] - .6, at(cx, cz)[1], 1.4, .6, 1.5, -Math.PI / 2);
  L.place(J.prop.chair(L.root), at(2, 5)[0] + .3, at(2, 5)[1], -Math.PI / 2);
  if (!o.calm) {
    for (const [cx, cz] of [[7, 5], [15, 5], [23, 5], [3, 5], [8, 2], [13, 2], [19, 2], [24, 2], [8, 8], [14, 8], [19, 8], [25, 8]]) { const [x, z] = at(cx, cz); L.light(x, 2.4, z, 0xff2010, .75, 9, { always: true, emer: true }); J.box(.25, .15, .25, J.M('el', { basic: true, color: 0xff3020 }), x, 2.7, z, L.root); }
  }
};

/* ---------- the Europa Research Station ---------- */
const STATION = LV.carve(32, 19, (c) => {
  c.rect(1, 7, 5, 12, 'k');            // dock
  c.rect(7, 9, 28, 10, '.');           // main corridor
  c.set(6, 9, 'D'); c.set(6, 10, '#');
  c.rect(8, 4, 13, 7, 'c'); c.set(10, 8, 'D');     // camera room
  c.rect(15, 3, 20, 7, 'd'); c.set(17, 8, 'D');    // dorm
  c.rect(8, 12, 15, 16, 'f'); c.set(11, 11, 'D');  // cafeteria
  c.rect(17, 12, 21, 16, 'm'); c.set(19, 11, 'D'); // med
  c.rect(22, 3, 23, 8, '.');           // north corridor
  c.rect(25, 1, 30, 6, 'x'); c.set(24, 4, 'D');    // lab B
  c.rect(23, 12, 30, 17, 'l'); c.set(25, 11, 'D'); // lab A
  c.lights(7, 9, 28, 9, 4, 1); c.lights(22, 3, 22, 8, 1, 3);
  c.lights(8, 4, 13, 7, 3); c.lights(15, 3, 20, 7, 3); c.lights(8, 12, 15, 16, 3); c.lights(17, 12, 21, 16, 3); c.lights(25, 1, 30, 6, 3); c.lights(23, 12, 30, 17, 3); c.lights(1, 7, 5, 12, 3);
  // windows: Europa below to the north, Jupiter to the south
  for (let x = 9; x <= 14; x++) { c.set(x, 17, 'W'); c.set(x, 18, ' '); } for (let x = 24; x <= 29; x++) c.set(x, 18, 'W');
  for (let x = 16; x <= 19; x++) { c.set(x, 2, 'W'); c.set(x, 1, ' '); c.set(x, 0, ' '); } for (let x = 26; x <= 29; x++) c.set(x, 0, 'W'); for (let z = 8; z <= 11; z++) c.set(0, z, 'W');
});
LV.stationZones = {
  k: { floor: 'grate', wall: 'hull', ceil: 'panel', h: 3.4, flick: true },
  '.': { floor: 'floor', wall: 'wall', ceil: 'panel', h: 3.1, trim: 'dark', flick: true },
  c: { floor: 'carpet', wall: 'panel', ceil: 'panel', h: 3, lc: 0xcfe0ff },
  d: { floor: 'carpet', wall: 'pad', ceil: 'pad', h: 2.9, flick: true },
  f: { floor: 'tile', wall: 'wall', ceil: 'panel', h: 3.2 },
  m: { floor: 'tile', wall: 'white', ceil: 'white', h: 3 },
  x: { floor: 'tile', wall: 'white', ceil: 'panel', h: 3.4, lc: 0xb0d8ff },
  l: { floor: 'tile', wall: 'white', ceil: 'panel', h: 3.4 }
};
LV.buildStation = (L, o = {}) => {
  LV.env({ fog: [0x040506, 5, 40], hemi: [0x2c3440, 0x0c0c0c, .16] });
  LV.sky(L, {}); LV.europaSky(L);
  L.grid(STATION, LV.stationZones, {}); LV.dress(L, { pipes: '.km', seed: 33 });
  L.surf = () => 'metal';
  const r = J.seed(303), at = (a, b) => L.at(a, b);
  // camera room
  L.solid(J.prop.console(L.root), at(10, 4)[0], at(10, 4)[1] - .6, 1.4, .6, 1.5);
  L.solid(J.prop.console(L.root), at(12, 4)[0], at(12, 4)[1] - .6, 1.4, .6, 1.5);
  for (let i = 0; i < 6; i++) { const s = new THREE.Mesh(new THREE.PlaneGeometry(.9, .6), J.M('mon' + i, { basic: true, po: true, tex: i === 3 ? 'screenR' : 'screen' })); s.position.set(at(9, 4)[0] + i * .95 - .3, 2.25 + (i % 2) * .65, at(9, 4)[1] - 1.19); L.root.add(s); }
  L.camChair = J.prop.chair(L.root); L.place(L.camChair, at(11, 5)[0], at(11, 5)[1], Math.PI);
  L.locker(at(13, 7)[0] + .5, at(13, 7)[1], -Math.PI / 2);
  L.secLocker = at(8, 7);
  const sl = J.prop.locker(L.root); L.solid(sl, L.secLocker[0] - .5, L.secLocker[1], .8, .6, 2.1, Math.PI / 2);
  LV.panel(L, ['GÜVENLİK'], L.secLocker[0] - .09, 1.8, L.secLocker[1], Math.PI / 2, .5, .18, { tw: 64, th: 18, bg: '#a02020', fg: '#fff', size: 11 });
  // dorm: four bunks
  L.bunks = [[15, 4, 1], [15, 6, 1], [20, 6, -1], [20, 4, -1]].map(([cx, cz, s]) => L.bedFit([at(cx, cz)[0] + s * .3, at(cx, cz)[1]]));
  for (const [x, z] of L.bunks) L.solid(J.prop.bunk(L.root), x, z, 2, .92, 2, Math.PI / 2);
  L.locker(at(18, 3)[0], at(18, 3)[1] - .5, Math.PI);
  // cafeteria
  // cafeteria: tables not quite in line, chairs left where people stood up, trays where they were set down
  { const cr = J.seed(2808), tray = J.col(0x8a8e90), food = J.col(0x7a5a2a);
    for (const [cx, cz, dx, dz, rot, n] of [[10, 13, -.3, .2, .06, 3], [13, 13, .4, -.25, -.04, 2], [10, 15, .2, .35, -.08, 4], [13.2, 15, -.2, .1, .1, 1]]) {
      const [x0, z0] = at(cx, cz), x = x0 + dx, z = z0 + dz;
      L.solid(J.prop.table(L.root, 2, 1), x, z, 2, 1, .8, rot);
      for (let k = 0; k < n; k++) { const tx = x - .6 + cr() * 1.2, tz = z + (cr() - .5) * .45; J.box(.36, .02, .26, tray, tx, .8, tz, L.root).rotation.y = (cr() - .5) * .6; J.box(.16, .04, .12, food, tx, .83, tz, L.root); }
      for (const side of [-1, 1]) for (const ox of [-.55, .55]) { if (cr() < .3) continue; const out = cr() < .35 ? .4 + cr() * .4 : 0; L.place(J.prop.chair(L.root), x + ox + (cr() - .5) * .2, z + side * (.75 + out), (side > 0 ? Math.PI : 0) + (cr() - .5) * (out ? 1.2 : .25)); }
    } }
  L.locker(at(15, 16)[0] + .5, at(15, 16)[1], -Math.PI / 2);
  // med
  L.solid(J.prop.table(L.root, 2, .9), at(19, 13)[0], at(19, 13)[1], 2, .9, .8);
  // lab A
  for (const [cx, cz] of [[25, 13], [28, 13], [25, 16], [28, 16]]) L.solid(J.prop.table(L.root, 2, 1), at(cx, cz)[0], at(cx, cz)[1], 2, 1, .8);
  L.locker(at(30, 15)[0] + .5, at(30, 15)[1], -Math.PI / 2);
  // lab B: the Europa ice core
  L.core = at(28, 3);
  {
    const g = new THREE.Group(); g.position.set(L.core[0], 0, L.core[1]); L.root.add(g);
    const metal = J.col(0x5a5e62, { spec: 0xcccccc, shin: 50 }), dark = J.col(0x24272a);
    J.cyl(.75, .85, .35, 14, metal, 0, .18, 0, g); J.cyl(.7, .7, .12, 14, dark, 0, .4, 0, g);
    J.cyl(.64, .64, .2, 14, metal, 0, 2.62, 0, g); J.cyl(.08, .08, .55, 6, dark, 0, 2.98, 0, g);
    for (let i = 0; i < 4; i++) { const a = i / 4 * Math.PI * 2 + .4; J.box(.06, 2.2, .06, metal, Math.sin(a) * .62, 1.5, Math.cos(a) * .62, g); }
    J.cyl(.58, .58, 2.15, 18, J.M('coreGlass', { color: 0xcfe8ff, op: .16, dw: false, spec: 0xffffff, shin: 90 }), 0, 1.5, 0, g);
    J.cyl(.36, .38, 1.9, 14, J.M('coreIce', { color: 0xc4e4f6, op: .4, emissive: 0x0d2438, spec: 0xffffff, shin: 70, dw: false }), 0, 1.5, 0, g);
    for (let i = 0; i < 6; i++) J.cyl(.385, .385, .025, 14, J.M('coreBand', { color: 0xe8f6ff, op: .5, dw: false }), 0, .7 + i * .32, 0, g);   // layers in the ice
    const km = J.M('keyholeRed', { basic: true, color: 0xd01810 });
    const ring = new THREE.Shape(); ring.absarc(0, .12, .11, 0, Math.PI * 2, false);
    const slot = new THREE.Shape(); slot.moveTo(-.05, .06); slot.lineTo(.05, .06); slot.lineTo(.1, -.22); slot.lineTo(-.1, -.22); slot.closePath();
    for (const s of [ring, slot]) { const m = new THREE.Mesh(new THREE.ExtrudeGeometry(s, { depth: .1, bevelEnabled: false }), km); m.position.set(0, 1.45, .2); m.scale.setScalar(1.3); g.add(m); }
    LV.panel(L, ['ÇEKİRDEK 7 · 1,9 km'], L.core[0], .5, L.core[1] + .87, 0, .9, .14, { tw: 160, th: 22, bg: '#1a1a1a', fg: '#9fd0f0', size: 13 });
    L.coreMat = km;
  }
  J.addCol(L.core[0] - .7, L.core[1] - .7, L.core[0] + .7, L.core[1] + .7, -1, 2.8);
  { const cl = L.light(L.core[0], 1.5, L.core[1] + 1, 0xff3020, .9, 6, { always: true });
    L.every(() => { const k = .55 + Math.sin(J.T * 1.6) * .45; if (L.coreMat) L.coreMat.color.setRGB(.35 + .55 * k, .03 + .05 * k, .02 + .03 * k); cl.i = .45 + k * .75; }); }
  for (const [cx, cz] of [[26, 2], [30, 5]]) L.solid(J.prop.console(L.root), at(cx, cz)[0], at(cx, cz)[1], 1.4, .6, 1.5);
  // dock: the Odyssey's airlock and the roster board
  J.wbox(.2, 2.8, 2.4, 'hull', at(1, 9)[0] - 1.1, 1.4, at(1, 9)[1], L.root);
  LV.panel(L, ['EUROPA ARAŞTIRMA İSTASYONU', 'PERSONEL ... 238', 'SON YOKLAMA ... 28.08.2011', 'DURUM ... ...'], at(3, 7)[0], 1.9, at(3, 7)[1] - 1.2, 0, 2.6, 1.3, { size: 14 });
  // dressing
  if (!o.clean) {
    LV.scatter(L, r, [[10, 9], [16, 10], [23, 5], [27, 9], [3, 8], [18, 5], [12, 15], [28, 15], [20, 13]], 'keys');
    LV.scatter(L, r, [[14, 9], [21, 10], [27, 2]], 'suit');
    for (const [cx, cz] of [[13, 9], [20, 9], [26, 9], [9, 9]]) { const [x, z] = at(cx, cz); const s = new THREE.Mesh(new THREE.PlaneGeometry(1.4, 1.4), J.M('scr', { tex: 'scratch', alphaTest: .3, flat: true, po: true })); s.position.set(x, 1.6, z - 1.21); L.root.add(s); }
  } else LV.scatter(L, r, [[16, 10], [3, 8], [18, 5]], 'keys');
  LV.scatter(L, r, [[9, 14], [12, 14], [14, 16], [11, 16], [8, 12], [16, 9]], 'chair');
  L.camFeedsList = () => [
    { name: 'İSKELE', pos: [at(1, 7)[0] - .8, 3, at(1, 7)[1] - .8], look: [at(4, 11)[0], 0, at(4, 11)[1]] },
    { name: 'ANA KORİDOR', pos: [at(7, 9)[0], 2.9, at(7, 9)[1] - .9], look: [at(20, 10)[0], .5, at(20, 10)[1]] },
    { name: 'YATAKHANE', pos: [at(15, 3)[0] - .9, 2.7, at(15, 3)[1] - .9], look: [at(20, 7)[0], 0, at(20, 7)[1]] },
    { name: 'LAB B', pos: [at(25, 1)[0] - .9, 3.2, at(25, 1)[1] - .9], look: [at(29, 5)[0], .6, at(29, 5)[1]] },
    { name: 'YEMEKHANE', pos: [at(8, 12)[0] - .9, 3, at(8, 12)[1] - .9], look: [at(15, 16)[0], 0, at(15, 16)[1]] },
    { name: 'REVİR', pos: [at(17, 12)[0] - .9, 2.8, at(17, 12)[1] - .9], look: [at(21, 16)[0], 0, at(21, 16)[1]] },
    { name: 'KAMERA ODASI', pos: [at(13, 4)[0] + .9, 2.8, at(13, 4)[1] - .9], look: [at(10, 6)[0], .8, at(10, 6)[1]] }
  ];
};

/* ======================================================================
   TAPE 1, FIRLATMA · Mateo O. Algo · 22–26 Mart 2011
   ====================================================================== */
const HANGAR = LV.carve(30, 20, (c) => {
  c.rect(1, 1, 28, 6, 'h'); c.set(11, 0, 'D');
  c.rect(24, 8, 28, 11, 'p'); c.set(23, 10, 'D');                   // press room
  c.rect(24, 13, 28, 17, 'v'); c.set(23, 14, 'D');                  // launch simulator
  c.set(26, 7, 'D');                     // assembly hall, exit to the pad
  c.set(3, 7, 'D'); c.set(10, 7, 'D'); c.set(19, 7, 'D');
  c.rect(1, 8, 7, 15, 'k'); c.set(8, 12, 'D');                      // cargo
  c.rect(9, 8, 11, 15, '.');                                         // corridor
  c.rect(13, 8, 22, 11, 'b'); c.set(12, 9, 'D');                    // briefing room
  c.rect(13, 13, 17, 15, 'c'); c.set(12, 14, 'D');                  // launch control
  c.rect(19, 13, 22, 15, 'm'); c.set(18, 14, 'D');                  // medical
  c.set(10, 16, 'D'); c.rect(8, 17, 16, 18, 'l');                    // crew locker room
  c.lights(1, 1, 28, 6, 5, 3); c.lights(24, 8, 28, 11, 3, 2); c.lights(24, 13, 28, 17, 3); c.lights(1, 8, 7, 15, 3); c.lights(9, 8, 11, 15, 3); c.lights(13, 8, 22, 11, 3, 2); c.lights(13, 13, 17, 15, 3); c.lights(19, 13, 22, 15, 2); c.lights(8, 17, 16, 18, 3, 2);
});
const T1A = {
  crew: 'case', cam: 1, date: '22.03.2011', clock: [23, 12], amb: 'night', place: 'Cape Canaveral, Florida',
  card: ['KASET 1 · BÖLÜM 1', 'Fırlatma', 'Case O. · Komutan ve silah sorumlusu', '22 Mart 2011 · Cape Canaveral, Florida'],
  build(L) {
    LV.env({ fog: [0x0b0e16, 20, 190], hemi: [0x4a5878, 0x151a10, .55], sun: [0x9fb0d8, .35, [-40, 80, 30]] });
    LV.sky(L, { n: 900 });
    J.sph(6, 10, 8, J.M('moon', { basic: true, color: 0xe8e4d0, fog: false }), -120, 160, -380, L.root);
    L.grid(HANGAR, {
      h: { floor: 'concrete', wall: 'corr', ceil: 'dark', h: 7, lc: 0xfff0d0, li: 1.4, ld: 20 },
      k: { floor: 'concrete', wall: 'corr', ceil: 'dark', h: 5, li: 1.2, ld: 14 },
      '.': { floor: 'floor', wall: 'wall', ceil: 'panel', h: 3.2 },
      b: { floor: 'carpet', wall: 'wall', ceil: 'panel', h: 3.2, lc: 0xffe8c8 },
      c: { floor: 'carpet', wall: 'wall', ceil: 'panel', h: 3.2 },
      m: { floor: 'tile', wall: 'white', ceil: 'white', h: 3 },
      p: { floor: 'carpet', wall: 'wall', ceil: 'panel', h: 3.4, lc: 0xfff2e0, li: 1.3 },
      v: { floor: 'floor', wall: 'panel', ceil: 'dark', h: 3.6 },
      l: { floor: 'tile', wall: 'tile', ceil: 'panel', h: 3.2 }
    }, { ox: -30, oz: 0, exterior: true, extH: 7.6, extMat: 'corr', roofMat: 'dark' });
    const at = (a, b) => L.at(a, b);
    // outside: ground + road + pad
    LV.ground(L, 'grass', -160, -260, 160, 120, -.06, 16, 3);
    LV.ground(L, 'asphalt@po', -4, -136, 4, 0, -.02, 8, 3);
    LV.ground(L, 'concrete@po', -26, -190, 26, -136, -.02, 10, 3);
    L.surf = (x, z) => (z > 0 && z < 50 && Math.abs(x) < 30) ? 'concrete' : (Math.abs(x) < 4 || z < -136 ? 'concrete' : 'grass');
    L.bounds = [-120, -205, 120, 80];
    LV.panel(L, ['  HANGAR 39-B · ODYSSEY 9'], -1.25, 6.2, -.06, Math.PI, 10, 1.1, { tw: 320, th: 34, bg: '#1a1d22', fg: '#e8e2d0', size: 18 });
    for (const x of [-14, 12]) { L.light(x, 6.5, -2.5, 0xffe2b0, 1.3, 18, { always: true }); J.box(.8, .3, .4, J.M('fl', { basic: true, color: 0xfff0c8 }), x, 7, -.25, L.root); }
    for (let z = -20; z > -140; z -= 30) for (const s of [-1, 1]) {
      J.cyl(.12, .15, 8, 5, J.col(0x555555), s * 6, 4, z, L.root);
      J.box(.8, .3, .5, J.M('pl', { basic: true, color: 0xfff0c0 }), s * 5.6, 8, z, L.root);
      L.light(s * 5, 7, z, 0xffd8a0, 1.3, 22, { always: true });
      J.addCol(s * 6 - .2, z - .2, s * 6 + .2, z + .2, -1, 8);
    }
    // launch complex: rocket (body + boosters as separate colliders so the access arm can reach the hatch)
    const rk = L.rocket = J.makeRocket(); L.place(rk, 0, -165);
    J.addCol(-2.7, -167.7, 2.7, -162.3, -1, 48); J.addCol(-5.1, -166.3, -2.5, -163.7, -1, 29); J.addCol(2.5, -166.3, 5.1, -163.7, -1, 29);
    const tw = J.makeTower(); L.place(tw, 9.5, -165); J.addCol(7.3, -167.3, 11.8, -162.7, -1, 60);
    for (const [x, z] of [[-18, -150], [18, -150], [-18, -182], [18, -182]]) { L.light(x, 10, z, 0xe8f0ff, 2.2, 45, { always: true }); J.cyl(.2, .3, 12, 5, J.col(0x666666), x, 6, z, L.root); J.box(1.6, .8, .6, J.M('sl', { basic: true, color: 0xf0f6ff }), x, 12, z, L.root); }
    L.light(0, 30, -158, 0xd8e4ff, 1.6, 60, { always: true });
    // access arm at 38 m: walkway from the tower to the capsule hatch
    const AY = L.armY = 38, arm = new THREE.Group(); L.root.add(arm);
    J.wbox(4.8, .25, 1.8, 'grate', 5.1, AY - .125, -165, arm);
    for (const s of [-1, 1]) { J.box(4.8, .06, .06, J.col(0xa83a22), 5.1, AY + 1.05, -165 + s * .9, arm); for (let x = 3; x <= 7.4; x += 1.1) J.box(.06, 1.05, .06, J.col(0xa83a22), x, AY + .52, -165 + s * .9, arm); }
    J.wbox(1.6, 2.6, 2.2, 'white', 3.4, AY + 1.3, -162.9, arm); J.wbox(1.6, 2.6, 2.2, 'white', 3.4, AY + 1.3, -167.1, arm); J.wbox(1.6, .2, 4.4, 'white', 3.4, AY + 2.7, -165, arm);
    // the capsule hatch: a frame, a door on a hinge and a warm-lit cabin behind it; it swings open as you step in
    { const hf = J.col(0x3a3c40, { spec: 0x555555, shin: 20 }), hx = 2.68, hz = -165;
      J.box(.1, .12, 1.24, hf, hx, AY + 1.68, hz, arm); J.box(.1, .12, 1.24, hf, hx, AY + .12, hz, arm);
      J.box(.1, 1.68, .12, hf, hx, AY + .9, hz - .56, arm); J.box(.1, 1.68, .12, hf, hx, AY + .9, hz + .56, arm);
      const c = document.createElement('canvas'); c.width = 64; c.height = 96; const x = c.getContext('2d');
      const gr = x.createLinearGradient(0, 0, 0, 96); gr.addColorStop(0, '#6a4a28'); gr.addColorStop(.55, '#3a2814'); gr.addColorStop(1, '#120c08'); x.fillStyle = gr; x.fillRect(0, 0, 64, 96);
      x.fillStyle = '#1a140e'; x.fillRect(6, 50, 22, 30); x.fillRect(36, 50, 22, 30); x.fillRect(4, 40, 26, 12); x.fillRect(34, 40, 26, 12);   // two couches, seen end on
      x.fillStyle = '#2a2a2a'; x.fillRect(8, 8, 48, 18); for (let i = 0; i < 9; i++) { x.fillStyle = ['#ffb040', '#40ff70', '#ff4030'][i % 3]; x.fillRect(12 + (i % 5) * 9, 12 + (i / 5 | 0) * 7, 3, 2); }
      const cab = new THREE.Mesh(new THREE.PlaneGeometry(1.0, 1.44), J.M('capIn', { basic: true, po: true, tex: J.canvasTex(c, false) })); cab.position.set(hx + .01, AY + .9, hz); cab.rotation.y = Math.PI / 2; arm.add(cab);
      const hinge = new THREE.Group(); hinge.position.set(hx + .06, AY + .9, hz + .5); arm.add(hinge);
      J.box(.06, 1.4, .98, J.M('rktHatch', { tex: 'white', flat: false }), 0, 0, -.49, hinge); J.box(.04, .06, .3, J.col(0x222222), .05, 0, -.85, hinge);
      J.cyl(.12, .12, .04, 10, J.col(0x9a9ea2), .06, .35, -.49, hinge).rotation.z = Math.PI / 2;
      L.capHatch = hinge; }
    L.light(4, AY + 2.2, -165, 0xfff4e0, 1.4, 10, { always: true });
    J.addCol(2.6, -165.9, 7.4, -164.1, AY - 1, AY);                 // walkway floor
    J.addCol(2.6, -166.2, 7.4, -165.9, AY, AY + 1.2); J.addCol(2.6, -164.1, 7.4, -163.8, AY, AY + 1.2);   // railings
    // crew van
    const van = new THREE.Group(); J.box(2.2, 2.2, 5, J.col(0xe8e6de), 0, 1.4, 0, van); J.box(2.3, .3, 5.1, J.col(0x2d4f9e), 0, 1.2, 0, van); for (const [x, z] of [[-1, -1.6], [1, -1.6], [-1, 1.6], [1, 1.6]]) J.cyl(.4, .4, .3, 8, J.col(0x111111), x * 1.05, .4, z, van).rotation.z = Math.PI / 2;
    L.solid(van, -7, -146, 2.2, 5, 2.6, .3);
    for (let x = -100; x <= 100; x += 8) J.box(.1, 2.4, .1, J.col(0x777777), x, 1.2, -196, L.root);
    const fm = J.M('fence', { tex: 'fence', alphaTest: .5, side: THREE.DoubleSide, flat: true });
    const f = new THREE.Mesh(new THREE.PlaneGeometry(200, 2.4), fm); f.position.set(0, 1.2, -196); fm.map.repeat.set(60, 1); L.root.add(f);
    // locker room
    L.myLocker = at(13, 18);
    for (let cx = 9; cx <= 15; cx++) { const [x, z] = at(cx, 18); L.place(J.prop.locker(L.root), x, z + .8, Math.PI); J.addCol(x - .4, z + .5, x + .4, z + 1.25, -1, 2.1); }
    LV.panel(L, ['CASE O.'], L.myLocker[0], 2.25, L.myLocker[1] + .48, Math.PI, .7, .16, { tw: 64, th: 16, bg: '#d0602a', fg: '#fff', size: 10 });
    J.wbox(5, .4, .5, 'wood', at(12, 17)[0], .2, at(12, 17)[1] - .2, L.root); J.addCol(at(12, 17)[0] - 2.5, at(12, 17)[1] - .45, at(12, 17)[0] + 2.5, at(12, 17)[1] + .05, -1, .4);
    // briefing room: long table, crew seated, mission screen
    const tc = at(17.5, 9.5); L.briefT = tc;
    L.solid(J.prop.table(L.root, 6, 1.4), tc[0], tc[1], 6, 1.4, .8);
    L.seats = [];
    for (let i = 0; i < 3; i++) for (const s of [-1, 1]) { const x = tc[0] - 2 + i * 2, z = tc[1] + s * 1.15; L.place(J.prop.chair(L.root), x, z, s < 0 ? 0 : Math.PI); L.seats.push([x, z, s]); }
    // the mission board is NASA's, so it is in English in both languages; it hangs left of the press-room door, not over it
    LV.panel(L, ['ODYSSEY 9  ·  OV-9', 'DESTINATION: JUPITER ORBIT', 'EUROPA RESEARCH STATION', 'PERSONNEL: 238', 'TRANSIT: ~ 7 MONTHS'], at(22, 8.5)[0] + 1.2, 1.9, at(22, 8.5)[1], -Math.PI / 2, 3.2, 1.6, { size: 15 });
    L.briefCrew = {};
    const seat = { joe: 0, darren: 2, mateo: 4, forrest: 1, parappa: 3 };
    for (const id in seat) { const [x, z, s] = L.seats[seat[id]]; L.briefCrew[id] = LV.npc(L, id, x, z - s * .1, s < 0 ? 0 : Math.PI, { mode: 'sit', y: -.26 }); }
    if (!L.flags.press) { L.briefCrew.forrest.hide(); L.briefCrew.darren.hide(); }
    L.briefCrew.parappa.hide();   // the sixth seat is John B. Lang's until the last second
    { const dr = at(12, 9); L.soldier = LV.npc(L, 'soldier', dr[0] - 2.5, dr[1], Math.PI / 2, {}); L.soldier.hide(); L.lateP = LV.npc(L, 'parappa', dr[0] - 3.6, dr[1], Math.PI / 2, {}); L.lateP.hide(); }
    L.mySeat = L.seats[5];
    L.briefMe = LV.npc(L, 'case', L.mySeat[0], L.mySeat[1] - .1, Math.PI, { mode: 'sit', y: -.26 }); L.briefMe.hide();
    // launch control
    L.solid(J.prop.console(L.root), at(15, 13)[0], at(15, 13)[1] - .5, 1.4, .6, 1.5);
    L.solid(J.prop.console(L.root), at(13, 13)[0], at(13, 13)[1] - .5, 1.4, .6, 1.5);
    L.solid(J.prop.console(L.root, true), at(17, 13)[0], at(17, 13)[1] - .5, 1.4, .6, 1.5);
    L.place(J.prop.chair(L.root), at(15, 14)[0], at(15, 14)[1] - .3, Math.PI);
    L.solid(J.prop.table(L.root), at(16, 15)[0], at(16, 15)[1], 1.6, .9, .8);
    L.termPos = [at(15, 13)[0], at(15, 13)[1] - .1];
    L.interact(at(16, 15)[0], .9, at(16, 15)[1], 'Kargo manifestosunu oku', () => LV.note(L, 'Kargo manifestosu', ['B-7 kasası. İçerik: BELİRTİLMEMİŞ. Gönderen: ...', 'Not: Kasa kimse yüklemeden önce rampadaydı. Kimse imzalamadı.']), { r: 2, once: true });
    // medical
    L.medBed = at(21, 14);
    J.wbox(2, .6, .9, 'white', L.medBed[0], .3, L.medBed[1], L.root); J.addCol(L.medBed[0] - 1, L.medBed[1] - .45, L.medBed[0] + 1, L.medBed[1] + .45, -1, .6);
    L.solid(J.prop.console(L.root), at(22, 13)[0] + .4, at(22, 13)[1] - .4, 1.4, .6, 1.5, -Math.PI / 2);
    // cargo
    const r = J.seed(11);
    for (const [cx, cz, s] of [[1, 8, 1.4], [2, 8, 1.2], [5, 8, 1.3], [6, 9, 1.1], [1, 10, 1.2], [5, 13, 1.4], [6, 14, 1.2], [1, 11, 1], [3, 15, 1.3]]) {
      const [x, z] = at(cx, cz); const c = J.prop.crate(L.root, s, s * .8, s); L.solid(c, x, z, s, s, s * .8, r() * .3);
    }
    L.b7 = at(3, 11);
    L.solid(J.prop.crate(L.root, 1.6, 1.1, 1.2, 'rust'), L.b7[0], L.b7[1], 1.6, 1.2, 1.1);
    L.cargoMateo = LV.npc(L, 'joe', L.b7[0] + 1.3, L.b7[1] + 1.1, -Math.PI * .75, { look: true }); L.cargoMateo.hide();
    LV.panel(L, ['B-7'], L.b7[0], .8, L.b7[1] + .63, 0, .8, .25, { tw: 64, th: 20, bg: '#d8d2b0', fg: '#1a1a1a', size: 14 });
    L.pickup(at(1, 14)[0], at(1, 14)[1], 'gold', 1, { id: 'gold1' });
    L.pickup(at(10, 10)[0] + .5, at(10, 10)[1], 'bat', 1, { id: 'b1' });
    // assembly hall
    const mock = new THREE.Group(); J.cyl(1.4, 2.4, 3, 8, J.M('mock', { tex: 'white' }), 0, 1.5, 0, mock); J.cyl(2.5, 2.5, .3, 8, J.col(0x333333), 0, .15, 0, mock);
    L.solid(mock, -8, 9, 4.6, 4.6, 3);
    for (const [x, z] of [[8, 6], [14, 13], [-18, 14]]) L.solid(J.prop.crate(L.root, 1.2, 1, 1.2), x, z, 1.2, 1.2, 1);
    L.solid(J.prop.barrel(L.root), 16, 4, .7, .7, 1); L.solid(J.prop.barrel(L.root, 0xb83a1e), 17, 5, .7, .7, 1);
    LV.log(L, at(20, 4)[0], .02, at(20, 4)[1], 'Gece bekçisi', ['22 Mart. B-7 kasası rampada duruyordu, ben bakmadan önce.', 'Kasadan şıngırtı geliyor. Anahtarlık gibi. İçinde anahtar yazmıyor.', 'Kasayı kimin getirdiğini kimse bilmiyor.']);
    // press room: Forrest's pre-launch interview, Darren filming
    const pc = at(26, 9.5); L.pressC = pc;
    J.wbox(1, 1.1, .6, 'wood', at(28, 9.5)[0] - .3, .55, pc[1], L.root); J.addCol(at(28, 9.5)[0] - .8, pc[1] - .3, at(28, 9.5)[0] + .2, pc[1] + .3, -1, 1.1);
    J.box(.04, .3, .04, J.col(0x222222), at(28, 9.5)[0] - .75, 1.25, pc[1], L.root);
    LV.panel(L, ['ODYSSEY 9 · BASIN TOPLANTISI', '22 MART 2011 · CAPE CANAVERAL'], at(28, 9.5)[0] + 1.2, 2.2, pc[1], -Math.PI / 2, 3, .7, { tw: 320, th: 64, bg: '#14243e', fg: '#e8e2d0', size: 16 });
    for (let i = 0; i < 3; i++) for (let k = 0; k < 4; k++) L.place(J.prop.chair(L.root), at(24.5 + i, 8.5)[0] - .4, at(24, 8.6 + k * .9)[1], -Math.PI / 2);
    // Darren's TV camera on a tripod, turned towards Forrest, eyepiece at the back at eye height; on the other side a soft light on a stand
    { const cx = at(25, 9.5)[0], cz = pc[1] - 1.4, aim = Math.atan2(1.4, at(28, 9.5)[0] - 1.05 - cx), tp = new THREE.Group(), blk = J.col(0x1a1a1a), dk = J.col(0x222222);
      for (let k = 0; k < 3; k++) { const a = k * 2.094, lg = J.box(.03, 1.5, .03, dk, Math.cos(a) * .22, .72, Math.sin(a) * .22, tp); lg.rotation.set(-Math.sin(a) * .15, 0, Math.cos(a) * .15); }
      J.box(.05, .1, .05, dk, 0, 1.47, 0, tp); J.box(.5, .26, .24, blk, .05, 1.64, 0, tp); J.cyl(.08, .09, .16, 8, J.col(0x0c0c0e), .37, 1.64, 0, tp).rotation.z = Math.PI / 2;
      J.box(.1, .08, .08, blk, -.24, 1.68, 0, tp); J.box(.02, .06, .06, J.col(0x050505), -.3, 1.68, 0, tp);   // the eyepiece Darren looks through
      J.box(.05, .1, .05, J.M('rec', { basic: true, color: 0xff2020 }), .25, 1.8, .06, tp); J.box(.18, .05, .03, dk, -.1, 1.79, 0, tp);
      L.place(tp, cx, cz, -aim); J.addCol(cx - .3, cz - .3, cx + .3, cz + .3, -1, 1.8); L.pressCam = [cx, cz, aim];
      const lx = cx + .3, lz = pc[1] + 1.5, la = Math.atan2(-1.5, at(28, 9.5)[0] - 1.05 - lx), ls = new THREE.Group();
      J.cyl(.02, .02, 1.9, 5, dk, 0, .95, 0, ls); for (let k = 0; k < 3; k++) { const a = k * 2.094 + .5; const lg = J.box(.4, .025, .025, dk, Math.cos(a) * .18, .06, Math.sin(a) * .18, ls); lg.rotation.y = -a; }
      const sb = new THREE.Group(); sb.position.y = 1.95; sb.rotation.z = -.25; ls.add(sb); J.box(.3, .5, .6, J.col(0x1c1c1c), -.15, 0, 0, sb); J.box(.02, .46, .56, J.M('softbox', { basic: true, color: 0xfff6e8 }), .01, 0, 0, sb);
      L.place(ls, lx, lz, -la); J.addCol(lx - .25, lz - .25, lx + .25, lz + .25, -1, 2); L.light(lx + .6, 1.9, lz - .4, 0xfff0dc, .6, 6, { always: true }); }
    L.pressCrew = { forrest: LV.npc(L, 'forrest', at(28, 9.5)[0] - 1.05, pc[1], -Math.PI / 2, { helmet: true, helmetOff: true }), darren: LV.npc(L, 'darren', L.pressCam[0] - .42 * Math.cos(L.pressCam[2]), L.pressCam[1] - .42 * Math.sin(L.pressCam[2]), Math.PI / 2 - L.pressCam[2], { mode: 'aim' }) };
    L.pressCrew.darren.keep = true;   // placed on purpose, right at the camera
    // Darren bends to the eyepiece: head forward and down a little, hands on the camera body
    { const m = L.pressCrew.darren.m; if (m.head) { m.head.rotation.x = .3; } if (m.torso) m.torso.rotation.x = .22; }
    // launch simulator (optional)
    L.simPos = at(26, 15.5);
    const smc = new THREE.Group(); J.cyl(1.3, 1.8, 2.4, 10, J.M('simh', { tex: 'white' }), 0, 1.3, 0, smc); J.box(1, 1.3, .1, J.col(0x1a1a1a), 0, 1.1, 1.62, smc); J.cyl(1.9, 1.9, .3, 10, J.col(0x333333), 0, .15, 0, smc);
    L.solid(smc, L.simPos[0], L.simPos[1] - .5, 3.6, 3.6, 2.6);
    L.interact(L.simPos[0], 1.2, L.simPos[1] + 1.3, 'Kalkış simülatörü (isteğe bağlı)', async () => {
      await LV.cine(L, true); J.cam.position.set(L.simPos[0], 1.3, L.simPos[1] - .2); J.cam.lookAt(L.simPos[0], 1.3, L.simPos[1] + 3);
      L.dim = .25; A.tone(80, 4, 'sawtooth', .06, 0, 40, .5);
      for (let i = 3; i >= 1; i--) { J.ui.say('Simülatör', String(i), .8); A.beep(1100, .1); await L.wait(.9); }
      for (let i = 0; i < 150; i++) { J.cam.position.set(L.simPos[0] + J.rnd(-.04, .04), 1.3 + J.rnd(-.04, .04), L.simPos[1] - .2); P.shake = .2; if (i === 90) { A.jingle(.6); J.ui.say('Simülatör', 'UYARI: TANIMLANAMAYAN KÜTLE · GÖVDE ÜSTÜ', 2.5); } await L.wait(1 / 60); }
      L.dim = 1; await LV.cine(L, false); J.ui.say('Simülatör', 'Simülasyon tamamlandı. Not: bu uyarı programda yok.', 3.5);
    }, { once: true, r: 2.6 });
    LV.log(L, at(27, 13)[0], .02, at(27, 13)[1], 'Simülatör teknisyeni', ['Simülatör üç gündür aynı uyarıyı veriyor: gövdenin üstünde tanımlanamayan bir kütle.', 'Program kodunda böyle bir uyarı yok. Yazdırdım, kâğıtta anahtar resimleri vardı.']);
    // crew at the pad
    L.padCrew = {
      joe: LV.npc(L, 'joe', -3, -150, Math.PI, { look: true }), darren: LV.npc(L, 'darren', -1, -151.5, Math.PI, { look: true }),
      mateo: LV.npc(L, 'mateo', 1.5, -150.5, Math.PI, { look: true }), forrest: LV.npc(L, 'forrest', 3.5, -152, Math.PI, { look: true, helmet: true, helmetOff: true }),
      parappa: LV.npc(L, 'parappa', 2.5, -154, Math.PI, { look: true })
    };
    for (const k in L.padCrew) L.padCrew[k].hide();
  },
  stages: [
    async (L) => {      // 0: locker room, suit up
      const [x, z] = L.myLocker;
      LV.setPos(L.at(9, 17)[0], L.at(9, 17)[1], -Math.PI / 2);
      J.ui.toast('WASD: yürü · Fare: bak · E: etkileşim · F: fener · Sarı işaret hedefi gösterir', 8);
      await L.wait(.8);
      await L.say('Fırlatma Kontrol', 'Case, burası kontrol. Brifing beş dakika sonra. Önce kıyafetini al.');
      L.obj('Dolabından fırlatma kıyafetini al', [x, 1.2, z + .4]);
      let done = false;
      L.interact(x, 1.2, z + .4, 'Kıyafet dolabı (Case O.)', async () => {
        const avail = J.COS.filter(J.cosUnlocked);
        const i = await G.choose('Case için bir kıyafet seç', avail.map(c => c.name));
        J.save.cos.case = avail[i].id; J.saveNow(); G.equip(P.cur); done = true;
      }, { once: true, r: 2.2 });
      await L.until(() => done);
    },
    async (L) => {      // 1: press room, Forrest's pre-launch interview (the astronaut still on the ground)
      if (L.flags.press) return;
      const pc = L.pressC;
      await L.say('Darren Watkins Jr.', 'Case, basın odasına gel! Forrest röportaj veriyor, kaydediyorum.', 3);
      L.obj('Basın odasına git (hangarın doğusu)', [pc[0], 1.4, pc[1]]);
      await L.until(() => Math.hypot(P.x - pc[0], P.z - pc[1]) < 3.2);
      const say = (w, t) => L.say(w, t);
      await say('Muhabir', 'Forrest, bu gece Jüpiter\'e gidiyorsunuz. Korkuyor musun?');
      await say('Forrest Waldron', 'Hayır. Ben pilotum. Yedi ay sonra Jüpiter\'in yanındayız, dönüşte de buradayız.');
      await say('Muhabir', 'Neden Jüpiter? Orada ne var?');
      await say('Forrest Waldron', 'Resmî cevap: bilim. Telsizde "Jüpiter" diyeceğiz. Gerisini soramazsınız.');
      await say('Darren Watkins Jr.', 'Kayıtta, Forrest. Bir gülümse.');
      await say('Muhabir', 'Komutan! Case! Ailene bir mesajın var mı?');
      const i = await G.choose('Muhabire ne diyorsun?', ['"Dönünce görüşürüz."', '"Cephanelik mi? Protokol, diyorlar."', '"Fotoğraf yok, lütfen."']);
      await say('Case O.', ['Dönünce görüşürüz.', 'Cephanelik mi? Protokol, diyorlar.', 'Fotoğraf yok, lütfen.'][i]);
      await say('Forrest Waldron', 'Bu kadar. Brifinge geç kaldık.');
      L.flags.press = 1;
      // they walk to the briefing room and take their own chairs; nobody pops into a seat
      for (const id of ['forrest', 'darren']) {
        const w = L.pressCrew[id], [x, z, sd] = L.seats[{ forrest: 1, darren: 2 }[id]];
        w.mode = 'idle'; if (w.m.head) w.m.head.rotation.x = 0; if (w.m.torso) w.m.torso.rotation.x = 0; w.go(x, z + sd * .75, 1.4).then(() => { if (J.G.L !== L) return; w.hide(); L.briefCrew[id].show(); });
      }
    },
    async (L) => {      // 2: the briefing. Nick, who withdrew from the flight, on the speaker; John B. Lang's empty chair; the man who comes instead
      const [sx, sz] = L.mySeat, tc = L.briefT, dr = L.at(12, 9);
      L.obj('Brifing odasına geç ve yerine otur', [sx, 1.2, sz]);
      let sat = false;
      L.interact(sx, 1, sz, 'Yerine otur', () => { sat = true; }, { once: true, r: 2 });
      await L.until(() => sat);
      await LV.cine(L, true);
      L.briefMe.show();
      const shot = (px, py, pz, lx, ly, lz) => { J.cam.position.set(px, py, pz); J.cam.lookAt(lx, ly, lz); };
      const say = (w, t, d) => L.say(w, t, d), NICK = 'Nick (uçuş direktörü · hoparlör)';
      shot(tc[0] + 5.2, 2.0, tc[1] + .1, tc[0] - 2, .8, tc[1]);                       // down the table from the screen
      await say(NICK, 'Odyssey 9. 23 Mart, saat 03:14, kısıtlı rampa. Roket bir Atlas V 451, hiçbir katalogda yok. Dışarıya uydu testi diyeceğiz.');
      await say(NICK, 'Hedef Jüpiter. İtiş deneysel; yolun ne kadar süreceğini tam bilmiyoruz. Telsizde hedefin adı Jüpiter, başka isim yok.');
      shot(tc[0] - 3.6, 1.6, tc[1] - 2.6, tc[0] + 1, 1.1, tc[1]);
      await say(NICK, 'Case, komutan ve cephanelik. Forrest, pilot. Darren, uçuş mühendisi ve kameralar. Joe, bilim. Mateo, görev uzmanı.');
      await say('Case O.', 'Cephanelik mi? Uzayda kime ateş edeceğiz?');
      await say(NICK, 'Umarız kimseye. Gemide tek silah var, tek dolap. Anahtarı sende.');
      await say('Case O.', 'Nick, altıncı koltuk senin değil miydi?');
      await say(NICK, 'Ben yerde kalıyorum. Sebebini sorma, Case. Biri buradan sizi dinlemeli.');
      await say(NICK, 'Altıncı koltuk ordudan: John B. Lang. Makine ve kaçış kapsülleri.');
      shot(tc[0] - 1.5, 1.5, tc[1] + 2.9, tc[0], .8, tc[1] + 1.15);                   // Lang's empty chair
      await say('Forrest Waldron', 'Lang nerede? Altıncı koltuk hâlâ boş. Kalkışa üç saatten az var.');
      await say('Darren Watkins Jr.', 'Dosyasında fotoğraf bile yok. Kayda ne yazacağım, "boş sandalye" mi?');
      // the door: a soldier, running
      const s = L.soldier, p = L.lateP;
      s.show(); A.door(.6); A.thud(.3);
      shot(tc[0] - 1.8, 1.7, tc[1] + 4.2, dr[0] + 1.5, 1.3, dr[1]);
      await s.path([[dr[0] + 1.6, dr[1] + .2], [tc[0] - 4.2, tc[1] + .3]], 4.2); s.look = true;
      await say('Asker', 'Komutanım! Bay Lang gelemeyecek!', 2.4);
      await say('Case O.', 'Ne demek gelemeyecek?', 2);
      await say('Asker', 'Dün gece üsten çıkmış. Kapı kaydında giriyor ama çıkmıyor. Kimse yerini bilmiyor.', 4);
      p.show(); p.path([[dr[0] + 1.6, dr[1] - .3], [tc[0] - 4.6, tc[1] - 1]], 1.4).then(() => { p.look = true; });
      await say('Asker', 'Son dakika emri. Onun yerine o geliyor.', 2.6);
      shot(tc[0] - 2.2, 1.6, tc[1] - 1.4, tc[0] - 4.6, 1.5, tc[1] - 1);
      await say('Asker', 'Bu Pip. Makine mühendisi. Kaçış kapsülleri ve marş motorları ondan sorumlu. Evrakı tam, imza yukarıdan.', 4.5);
      await say('Pip', 'Merhaba. Lang\'in koltuğu ısınmadan oturayım dedim.', 3);
      await say('Case O.', 'Bu ismi hiç duymadım.', 2.2);
      await say('Asker', 'Emir yukarıdan, komutanım. Benim de tek bildiğim bu.', 3);
      s.look = false; s.path([[dr[0] + 1.6, dr[1]], [dr[0] - 2.5, dr[1]]], 4.2).then(() => { s.hide(); A.door(.4); });
      // he walks round to the sixth chair
      shot(tc[0] + 5.2, 2.0, tc[1] + .1, tc[0] - 3, .9, tc[1] + 1);
      await p.path([[tc[0] - 3.6, tc[1] + 2.1], [tc[0], tc[1] + 2.1]], 1.4);
      p.hide(); L.briefCrew.parappa.show();
      shot(tc[0] + 5.2, 2.0, tc[1] + .1, tc[0] - 2, .8, tc[1]);
      await say('Darren Watkins Jr.', 'Kayda girdin dostum. Odyssey 9\'a hoş geldin.', 3);
      await say('Pip', 'Sağ ol. Kapsüllerin planlarını yolda okudum: üç kapsül, her birinin ayrı marş motoru var. Onlara ben bakarım. Kimse geride kalmaz.', 5.5);
      await say('Case O.', 'Hoş geldin, Pip.', 2.2);
      await say('Joe Bartolozzi', 'Lang\'in gelmemesi... iyi oldu belki. Kalabalık olmaz.', 3.2);
      await say('Mateo O. Algo', 'Joe, bu ne biçim laf?', 2.2);
      await say('Joe Bartolozzi', 'Şaka. Şaka yapıyorum.', 2);
      await say('Forrest Waldron', 'Kimse kapsül lafı etmesin. Uğursuzluk.', 2.4);
      await say(NICK, 'Son kontroller: revir, fırlatma onay kodu, kargo. Kalkıştan önce herkesin kimliği yeniden doğrulanacak. Protokol.', 5);
      await LV.cine(L, false);
      L.briefMe.hide();
      LV.setPos(sx, sz + .9, Math.PI);
    },
    async (L) => {      // 2: launch control terminal, the keys rain while Mateo types
      L.obj('Kontrol odasındaki terminale fırlatma onay kodunu gir', [L.termPos[0], 1.2, L.termPos[1]]);
      let done = false, rain = 0;
      L.interact(L.termPos[0], 1.2, L.termPos[1], 'Terminal: fırlatma onayı', async () => {
        J.unlock(); G.paused = true;
        await G.terminal('ODYSSEY 9 · FIRLATMA ONAYI\nMÜRETTEBAT KODU GİRİN:', 'ODYSSEY9', 'Kâğıt not: "kod = ODYSSEY9"', (t) => {
          rain++; LV.keyRain(rain * 2);
          if (t.length >= 4) A.jingle(.25 + t.length * .04, (Math.random() - .5));
          if (t.length >= 6) { L.flickAll = true; J.post.uGl.value = .6; }
        });
        G.paused = false; J.wantLock = true; J.lock();
        LV.keyRain(40); A.jingle(.7); A.jingle(.6, -.5); A.jingle(.6, .5);
        await L.wait(1.5); L.flickAll = false; done = true;
      }, { once: true, r: 2.2 });
      await L.until(() => done);
      await L.say('Case O.', 'Tuşlar... ekrandan tuşlar mı yağdı az önce? Ya da... anahtarlar?');
      await L.say('Darren Watkins Jr.', 'Case? Kodun geldi ama sinyalin cızırtılı. Joe kargoda, B-7 kasasının başında. Manifestoda boş görünüyor, bir bak.');
    },
    async (L) => {      // 3: cargo, the key; first apparition
      L.briefCrew.joe.hide(); L.cargoMateo.show();
      L.obj('Kargo bölümündeki B-7 kasasını kontrol et', [L.b7[0], 1, L.b7[1] + .7]);
      let found = false;
      L.interact(L.b7[0], 1, L.b7[1] + .7, 'B-7 kasasını aç', () => { found = true; }, { once: true, r: 2.2, hold: 1.2 });
      await L.until(() => found);
      A.jingle(.5); J.ui.toast('Eski bir anahtar. Soluk, ağır... sapında bir yüz var gibi.', 4);
      await L.say('Joe Bartolozzi', 'Buldum. Demek gerçekten buradaymış.');
      await L.say('Case O.', 'Ne demek "gerçekten buradaymış"? Bu kimin?', 2.6);
      await L.say('Joe Bartolozzi', 'Kimsenin. Uğur getirir. Yanıma alıyorum. Kimseye söyleme, Case.');
      await L.wait(.6);
      L.power = false; A.boom(.3); A.stinger(.35);
      L.obj('Işıklar gitti. El fenerini aç (F)', null);
      await L.until(() => P.fl);
      const gx = -24, gz = 4, g = LV.ghost(L, 'keis', gx, gz, Math.PI / 2);
      L.obj('Revire git: son sağlık kontrolü', [L.medBed[0], 1, L.medBed[1] - 1]);
      let seen = 0, t = 0;
      await L.until(() => {
        t += 1 / 60;
        if (Math.hypot(P.x - gx, P.z - gz) < 45 && LV.looking(gx, 2, gz, .9) && J.los(J.cam.position.x, J.cam.position.y, J.cam.position.z, gx, 2.2, gz)) seen += 1 / 60;
        return seen > .6 || t > 25 || Math.hypot(P.x - L.medBed[0], P.z - L.medBed[1]) < 6;
      });
      if (seen > .6) { A.stinger(.7); A.shriek(.4); J.post.uGl.value = 1; P.shake = .5; await L.wait(.35); }
      LV.remove(g); L.power = true; A.door(.3);
    },
    async (L) => {      // 4: medical check, the pulse is too high
      L.obj('Revir: sağlık kontrolü (yatağa uzan)', [L.medBed[0], 1, L.medBed[1] - 1]);
      let ok = false;
      L.interact(L.medBed[0], .9, L.medBed[1] - .5, 'Sağlık kontrolü (basılı tut)', () => { ok = true; }, { hold: 2.5, r: 2.2 });
      for (let i = 0; i < 6; i++) setTimeout(() => A.heart(.25), i * 450);
      await L.until(() => ok);
      for (let i = 0; i < 8; i++) setTimeout(() => A.heart(.3), i * 330);
      await L.say('Doktor (hoparlör)', 'Nabız 132. Case, sakin misin? Bir şey mi gördün?');
      await L.say('Case O.', 'Hayır. Heyecan sadece.');
      await L.say('Doktor (hoparlör)', 'Peki. Uçuşa uygunsun. Bir de Joe\'ya söyle, elindeki o anahtarı kargoya versin. Kişisel eşya sınırı var.');
      await L.say('Case O.', '...Söylerim.', 1.6);
      J.ui.toast('Joe anahtarı kargoya vermedi.', 3);
    },
    async (L) => {      // 5: to the pad
      for (const k in L.padCrew) L.padCrew[k].show();
      for (const k in L.briefCrew) L.briefCrew[k].hide();
      L.cargoMateo.hide();
      await L.say('Pip', 'Komutanım, neredesiniz? Herkes rampada. Jeneratör de saçmaladı, gördünüz mü?');
      L.obj('Hangardan çık, fırlatma rampasına git', [0, -149]);
      await L.until(() => P.z < -140);
      const c = L.padCrew;
      await L.say('Mateo O. Algo', 'Joe! Elinde ne var öyle?');
      await L.say('Joe Bartolozzi', 'Kargoda buldum. Eski bir anahtar. Uğur getirsin diye.');
      await L.say('Forrest Waldron', 'Uzayda kilit yok ki dostum. Ne açacaksın, Jüpiter\'i mi?');
      await L.say('Darren Watkins Jr.', 'Kamera kayıtta. Bir şey söylemek ister misin Joe?');
      await L.say('Joe Bartolozzi', 'Dönünce görüşürüz.');
      // the tower elevator: an open cage on the tower's south face; the whole crew rides up in it together
      const car = new THREE.Group(); L.root.add(car); car.position.set(8.5, 0, -161.2);
      { const fr = J.col(0x3a3c40, { spec: 0x555555, shin: 20 }), rd = J.col(0xa83a22, { flat: true });
        J.wbox(3.0, .1, 2.8, 'grate', 0, .05, 0, car);
        for (const [x, z] of [[-1.45, -1.35], [1.45, -1.35], [-1.45, 1.35], [1.45, 1.35]]) J.box(.1, 2.6, .1, fr, x, 1.3, z, car);
        J.box(3.0, .1, .1, fr, 0, 2.6, -1.35, car); J.box(3.0, .1, .1, fr, 0, 2.6, 1.35, car); J.box(.1, .1, 2.8, fr, -1.45, 2.6, 0, car); J.box(.1, .1, 2.8, fr, 1.45, 2.6, 0, car);
        for (const y of [.5, 1.05]) { J.box(3.0, .06, .06, rd, 0, y, 1.35, car); J.box(.06, .06, 2.8, rd, -1.45, y, 0, car); J.box(.06, .06, 2.8, rd, 1.45, y, 0, car); } }
      // where each of them stands in the cage, all facing out over the pad
      const camX = 9.6, camZ = -162.3, fx = -.68, fz = .73, sx = .73, sz = .68, face = Math.atan2(fx, fz);
      const spot = (f, s) => [camX + fx * f + sx * s, camZ + fz * f + sz * s];
      const spots = { joe: spot(1.4, .6), darren: spot(1.4, -.6), mateo: spot(2.3, 0), forrest: spot(2.3, .75), parappa: spot(2.3, -.75) };
      const ids = Object.keys(c).filter((k) => spots[k]);
      const arrived = Promise.all(ids.map((k) => c[k].go(spots[k][0], spots[k][1], 1.8).then(() => { c[k].look = false; c[k].yaw = face; })));
      for (const k in c) if (!spots[k]) c[k].go(8 + J.rnd(-1, 1), -161 + J.rnd(-.5, .5), 1.8).then(() => c[k].hide());
      L.obj('Kule asansörüne bin', [8.5, 1.4, -161.2]);
      let go = false;
      L.interact(8.5, 1.4, -161.2, 'Asansöre bin', () => { go = true; }, { once: true, r: 3 });
      await L.until(() => go);
      // nobody is left behind: anyone still walking steps straight into the cage
      for (const k of ids) { const n = c[k]; n.goal = null; n.queue = []; n.x = spots[k][0]; n.z = spots[k][1]; n.yaw = face; n.look = false; }
      await Promise.race([arrived, L.wait(.1)]);
      // the elevator ride up the tower, all six of them
      await LV.cine(L, true);
      A.door(.4);
      for (let i = 0; i <= 360; i++) {
        const k = i / 360, y = 1.6 + (L.armY - 1.6 + .02) * k, fl = y - 1.6;
        car.position.y = fl; for (const id of ids) c[id].yOff = fl;
        J.cam.position.set(camX, y, camZ); J.cam.lookAt(camX + fx * 10, y - .6 - y * .25, camZ + fz * 10);
        if (i % 40 === 0) A.tone(80, .3, 'sawtooth', .04, 0, 70);
        await L.wait(1 / 60);
      }
      A.door(.4);
      // at the top they file out along the access arm ahead of you
      for (const id of ids) { const n = c[id]; n.queue = [[3.4, -165]]; n.goal = [7.2, -165, 1.6]; n.res = () => n.hide(); }
      for (let i = 0; i < 70; i++) { J.cam.lookAt(5, L.armY + 1, -165); await L.wait(1 / 60); }
      for (const id of ids) c[id].hide();
      await LV.cine(L, false);
      LV.setPos(7, -165, Math.PI / 2, L.armY);
    },
    async (L) => {      // 6: the access arm at 38 m
      await L.say('Pip', 'Yukarıdan manzara güzel, değil mi? Herkes içeride, kapak seni bekliyor.');
      L.obj('Erişim kolunda yürü, kapsül kapağından gir', [2.9, L.armY + 1, -165]);
      L.every(() => { if (P.y > L.armY - 2 && Math.random() < .01) A.nz(2, .05, 400, 2, 0); });
      let go = false;
      L.interact(2.9, L.armY + 1, -165, 'Kapsüle gir', () => { go = true; }, { once: true, r: 2.2 });
      await L.until(() => go);
      // the hatch swings out, the camera ducks through it into the warm cabin, then black
      await LV.cine(L, true); A.door(.35);
      const c0 = J.cam.position.clone(), eye = new THREE.Vector3(3.9, L.armY + 1.5, -165);
      for (let i = 1; i <= 40; i++) { const k = i / 40; if (L.capHatch) L.capHatch.rotation.y = -1.9 * (1 - Math.pow(1 - k, 2)); J.cam.position.lerpVectors(c0, eye, k); J.cam.lookAt(2.6, L.armY + 1.1, -165); await L.wait(1 / 60); }
      J.ui.fade(1, .9);
      for (let i = 1; i <= 54; i++) { const k = i / 54; J.cam.position.set(3.9 - 1.5 * k, L.armY + 1.5 - .45 * k, -165); J.cam.lookAt(0, L.armY + 1.0, -165); await L.wait(1 / 60); }
    },
    async (L) => {      // 7: launch
      await LV.cine(L, true);
      await J.ui.fade(1, 1);
      const cap = new THREE.Group(); L.root.add(cap); cap.position.set(300, 0, 300);
      J.wbox(5, .2, 5, 'dark', 0, 0, 0, cap); J.wbox(5, 4, .2, 'pad', 0, 2, -2.5, cap); J.wbox(.2, 4, 5, 'pad', -2.5, 2, 0, cap); J.wbox(.2, 4, 5, 'pad', 2.5, 2, 0, cap); J.wbox(5, .2, 5, 'pad', 0, 3.8, 0, cap);
      const pnl = J.prop.console(cap); pnl.position.set(0, .6, -1.9);
      ['joe', 'darren', 'mateo', 'forrest', 'parappa'].forEach((id, i) => { const m = J.makeHuman(id, { helmet: true }); m.root.position.set(-1.8 + i * .9, -.4, -.3 + (i % 2) * .2); m.root.rotation.y = Math.PI; cap.add(m.root); J.animHuman(m, .01, 0, 'sit'); J.box(.6, .5, .6, J.col(0x2a2c30), m.root.position.x, .25, m.root.position.z - .1, cap); });
      L.light(300, 3, 300, 0xffd8b0, 1.2, 8, { always: true });
      J.cam.position.set(300.2, 1.5, 301.6); J.cam.lookAt(300, 1.9, 297);
      await J.ui.fade(0, 1);
      await L.say('Fırlatma Kontrol', '23 Mart 2011, 03:14 UTC. Odyssey 9, tüm sistemler hazır. Altı kemer bağlı. Geri sayım başlıyor.');
      for (let i = 10; i >= 1; i--) { J.ui.say('Fırlatma Kontrol', String(i), .9); A.beep(i <= 3 ? 1400 : 1000, .15); if (i === 4) A.jingle(.3); await L.wait(1); J.cam.position.x = 300.2 + J.rnd(-.01, .01) * (10 - i); }
      J.ui.say('Fırlatma Kontrol', 'Ateşleme. Kalkış!', 3); A.boom(1);
      for (let i = 0; i < 90; i++) { J.cam.position.set(300.2 + J.rnd(-.06, .06), 1.5 + J.rnd(-.06, .06), 301.6); J.post.uGl.value = .3; await L.wait(1 / 60); }
      J.cam.position.set(-70, 6, -112); J.cam.lookAt(0, 25, -165);
      const fl = J.cyl(.5, 3, 14, 8, J.M('flame', { basic: true, color: 0xffb050 }), 0, -7, 0, L.rocket); fl.rotation.x = Math.PI;
      const ig = L.light(0, 2, -165, 0xffa040, 5, 90, { always: true });
      let v = 0;
      for (let i = 0; i < 60 * 9; i++) {
        const dt = 1 / 60; v += dt * (2 + v * .3); L.rocket.position.y += v * dt; ig.y = L.rocket.position.y - 6; ig.i = 4 + Math.random() * 2;
        fl.scale.set(1 + Math.random() * .2, 1 + Math.random() * .4, 1 + Math.random() * .2);
        if (i % 3 === 0) G.fx.push({ m: J.box(3, 3, 3, J.M('smoke', { color: 0x9a9a9a, op: .5, dw: false }), J.rnd(-4, 4), Math.max(1, L.rocket.position.y - 8), -165 + J.rnd(-4, 4), J.scene), vx: J.rnd(-4, 4), vy: J.rnd(0, 2), vz: J.rnd(-4, 4), life: 4, g: 0, spin: 1 });
        J.cam.lookAt(0, Math.max(25, L.rocket.position.y + 10), -165); P.shake = .2; J.cam.position.y = 6 + J.rnd(-.05, .05);
        if (i === 60 * 5) J.ui.say('Fırlatma Kontrol', 'Odyssey 9 kuleyi geçti. İyi yolculuklar.', 4);
        await L.wait(dt);
      }
      await J.ui.fade(1, 2);
      await LV.cine(L, false);
    }
  ]
};
const T1B = {
  crew: 'case', cam: 1, date: '26.03.2011', clock: [19, 40], amb: 'ship', place: 'Odyssey 9 · yolculuğun 3. günü',
  card: ['KASET 1 · BÖLÜM 2', 'Gün 3', 'Case O.', '26 Mart 2011 · Odyssey 9, 72 saatte Jüpiter yörüngesi'],
  build(L) {
    LV.buildShip(L, { calm: true, sky: { jup: [-700, 30, 40, 18] } });
    const at = (a, b) => L.at(a, b);
    L.keyHook = J.makeHangingKeys(L.root, 1, .05, 2.74, Math.random, 2.12); L.keyHook.position.set(L.b1[0], 0, L.b1[1] - .2); L.keyHook.visible = false;
    L.crewB = {
      forrest: LV.npc(L, 'forrest', at(2, 5)[0] + .3, at(2, 5)[1], -Math.PI / 2, { mode: 'sit', y: -.26 }),
      joe: LV.npc(L, 'mateo', at(24, 2)[0], at(24, 2)[1], 0, {}),
      mateo: LV.npc(L, 'joe', L.b1[0] + .9, L.b1[1] + .3, Math.PI, {}),
      parappa: LV.npc(L, 'parappa', at(19, 2)[0], at(19, 3)[1], 0, {}),
      darren: LV.npc(L, 'darren', at(20, 8)[0], at(20, 8)[1], Math.PI, {})
    };
    LV.crewItems(L);
    LV.log(L, at(14, 8)[0], .82, at(14, 8)[1], 'Revir günlüğü · gün 2', ['Mürettebatın uyku düzeni bozuk. Herkes gece aynı sesi duyduğunu söylüyor.', 'Şıngırtı. Anahtarlık gibi. Joe\'nun kabininden geliyor.']);
  },
  stages: [
    async (L) => {      // 0: hang the key above the bunk
      LV.setPos(L.at(8, 2)[0], L.at(8, 2)[1], Math.PI + .4);
      await L.say('Forrest Waldron', 'Akşam oldu, Case. Gün 3. Plazma itişte bir şey oldu: yedi ay sürecek yolu 72 saatte geldik. Jüpiter camın dışında. Kimse nasıl olduğunu bilmiyor.');
      await L.say('Joe Bartolozzi', 'Komutan, şunu ranzamın üstüne asmama yardım eder misin? Kimseye söyleme.');
      L.obj('Joe\'nun anahtarını ranzasının üstüne as', [L.b1[0], 2.3, L.b1[1] - .2]);
      let ok = false;
      L.interact(L.b1[0], 2.3, L.b1[1] - .2, 'Joe\'nun anahtarını as', () => { ok = true; L.keyHook.visible = true; A.jingle(.4); }, { once: true, r: 2.2 });
      await L.until(() => ok);
      await L.say('Joe Bartolozzi', 'İşte. Kimse dokunmasın. Geceleri biraz konuşuyor, alışırsın.');
      L.crewB.mateo.go(L.at(13, 2)[0], L.at(13, 2)[1] + .85, 1.3);
    },
    async (L) => {      // 1: talk to everyone
      const c = L.crewB, list = Object.values(c);
      const n = () => list.filter(x => x.talked).length;
      const upd = () => L.obj('Mürettebatla konuş (' + n() + '/' + list.length + ')', () => LV.nearestNpc(list));
      upd();
      J.ui.toast(J.tx('Their things are all over the ship. Look before you talk.', 'Eşyaları geminin her yerinde. Konuşmadan önce bak.'), 5);
      // each of them says what they came to say, then you answer; what you noticed on the ship opens a more personal answer
      const K = (k) => () => J.bond.knows(k);
      const talks = [
        LV.talkTree(L, c.forrest, [
          ['them', '72 hours. I still can\'t believe it. Go easy on the coffee, the trip home might not be this fast.', '72 saat. Hâlâ inanamıyorum. Kahveyi idareli iç, eve dönüş bu kadar hızlı olmayabilir.'],
          ['them', 'Europa Station sends a routine signal every day. 238 people, all fine.', 'Europa İstasyonu\'ndan her gün rutin sinyal geliyor. 238 kişi, hepsi iyi.'],
          ['them', 'Want to hear something? Last night the radar showed an object stuck to the ship. Then it disappeared.', 'Bir şey diyeyim mi? Dün gece radar gemiye yapışık bir cisim gösterdi. Sonra kayboldu.'],
          { key: 't3_forrest', opts: [
            { if: K('forrest_item'), t: ['Your dad ruled a line on that photo.', 'Baban o fotoğrafa cetvelle çizgi çekmiş.'], bond: 2, then: [
              ['them', 'He does that. Retired draughtsman. Can\'t leave a crooked line alone.', 'Hep yapar. Emekli teknik ressam. Eğri çizgiye dayanamaz.'],
              ['them', 'Don\'t tell him about the seventy-two hours. He\'ll want it measured.', 'Ona yetmiş iki saati söyleme. Ölçmek ister.']] },
            { t: ['How are you doing, Forrest?', 'Sen nasılsın, Forrest?'], bond: 1, then: [['them', 'Ask me after I\'ve slept.', 'Uyuduktan sonra sor.']] },
            { t: ['Send me the radar log.', 'Radar kaydını bana gönder.'], bond: 0, then: [['them', 'It\'s in your inbox.', 'Gelen kutunda.']] },
            { t: ['Radar ghosts. Get some sleep.', 'Radar hayaleti. Biraz uyu.'], bond: -1, then: [['them', 'Copy.', 'Anlaşıldı.']] }] }]),
        LV.talkTree(L, c.joe, [      // (Mateo, in engineering)
          ['them', 'Commander! Come sit down, the food\'s awful but it\'s hot.', 'Komutan! Gel otur, yemek berbat ama sıcak.'],
          ['them', 'Did you see the key over Joe\'s bunk? Last night he was whispering something to it.', 'Joe\'nun ranzasının üstündeki anahtarı gördün mü? Dün gece ona bir şey fısıldıyordu.'],
          ['me', 'What was he whispering?', 'Ne fısıldıyordu?'],
          ['them', 'Something like "we\'re coming". Maybe I heard wrong. Maybe.', '"Geliyoruz" gibi bir şey. Belki yanlış duydum. Belki.'],
          { key: 't3_mateo', opts: [
            { if: K('mateo_item'), t: ['You labelled the room tone.', 'Oda sesini de etiketlemişsin.'], bond: 2, then: [
              ['them', 'Eight seconds of my kitchen. Fridge, clock, the bakery fan through the floor.', 'Mutfağımın sekiz saniyesi. Buzdolabı, saat, yerin altından fırının vantilatörü.'],
              ['them', 'When I can\'t sleep I play just those.', 'Uyuyamadığımda sadece onları çalıyorum.']] },
            { t: ['Are you sleeping, Mateo?', 'Uyuyabiliyor musun, Mateo?'], bond: 1, then: [['them', 'Headphones on. Tape loud. It helps.', 'Kulaklık takıyorum. Kaset yüksek. İşe yarıyor.']] },
            { t: ['Write it down. Anything the key does.', 'Yaz. Anahtar ne yaparsa.'], bond: 0, then: [['them', 'Already am.', 'Yazıyorum zaten.']] },
            { t: ['Keys don\'t whisper.', 'Anahtarlar fısıldamaz.'], bond: -1, then: [['them', 'No. Course not.', 'Yok. Tabii ki.']] }] }]),
        LV.talkTree(L, c.mateo, [    // (Joe, in the galley)
          ['them', 'Power systems are ticking along.', 'Güç sistemleri tıkır tıkır.'],
          ['them', 'There\'s a small current on the cargo shelf. Nothing important, I\'ll look at it.', 'Kargo rafında küçük bir akım var. Önemsiz, ben bakarım.'],
          ['me', 'Do you still have the key, Joe?', 'Anahtar hâlâ sende mi, Joe?'],
          ['them', 'What key?', 'Hangi anahtar?'],
          { key: 't3_joe', opts: [
            { if: K('joe_item'), t: ['Your Mum\'s postcard. Six years of what?', 'Annenin kartpostalı. Altı yıl neyin?'], bond: 2, then: [
              ['them', 'You read my post now?', 'Artık postamı mı okuyorsun?'],
              ['them', '...Another time. Not over the cargo log.', '...Başka zaman. Kargo kaydının başında değil.']] },
            { t: ['Joe. The key. You can tell me.', 'Joe. Anahtar. Bana söyleyebilirsin.'], bond: 1, then: [['them', 'It\'s for luck, Case. I\'m owed some.', 'Uğur için, Case. Biraz uğuru hak ettim.']] },
            { t: ['Personal item limit. Put it in cargo.', 'Kişisel eşya sınırı var. Kargoya koy.'], bond: 0, then: [['them', 'Tomorrow.', 'Yarın.']] },
            { t: ['I hung it over your bunk myself, Joe.', 'Ranzanın üstüne kendim astım, Joe.'], bond: -1, then: [['them', 'Then you know where it is.', 'O zaman nerede olduğunu biliyorsun.']] }] }]),
        LV.talkTree(L, c.parappa, [
          ['them', 'The greenhouse is fine. The tomatoes are growing.', 'Sera iyi. Domatesler büyüyor.'],
          ['them', 'I checked the escape pods. The starters are fine.', 'Kaçış kapsüllerini kontrol ettim. Marş motorları sağlam.'],
          ['them', 'I hope we never need them.', 'Umarım hiç lazım olmaz.'],
          { key: 't3_parappa', opts: [
            { if: K('parappa_item'), t: ['Your locker still says Lang.', 'Dolabında hâlâ Lang yazıyor.'], bond: 2, then: [
              ['them', 'Didn\'t want to peel it. Like moving into a man\'s house while he\'s out.', 'Sökmek istemedim. Adam dışarıdayken evine taşınmak gibi.'],
              ['them', 'The pods, though. Those are mine.', 'Ama kapsüller. Onlar benim.']] },
            { t: ['How are you settling in?', 'Nasıl alıştın?'], bond: 1, then: [['them', 'Everyone knows where the spoons are except me.', 'Kaşıkların yerini benden başka herkes biliyor.']] },
            { t: ['Check the pods again tomorrow.', 'Kapsülleri yarın yine kontrol et.'], bond: 0, then: [['them', 'And the day after.', 'Ertesi gün de.']] },
            { t: ['Nobody asked for a pod check.', 'Kimse kapsül kontrolü istemedi.'], bond: -1, then: [['them', '...Understood.', '...Anlaşıldı.']] }] }]),
        LV.talkTree(L, c.darren, [
          ['them', 'I\'m setting up the cameras. Everything gets recorded to the black box.', 'Kameraları kuruyorum. Her şey kara kutuya kaydediliyor.'],
          ['them', 'Last night I saw something on the corridor camera. A key on the floor. Crawling by itself.', 'Dün gece koridor kamerasında bir şey gördüm. Yerde bir anahtar. Kendi kendine sürünüyordu.'],
          ['them', 'Probably a glitch in the picture. Probably.', 'Muhtemelen görüntü hatası. Muhtemelen.'],
          { key: 't3_darren', opts: [
            { if: K('darren_item'), t: ['You\'re not in your own crew photo.', 'Kendi ekip fotoğrafında yoksun.'], bond: 2, then: [
              ['them', 'Somebody\'s got to hold it.', 'Birinin tutması lazım.'],
              ['them', 'Dad shot weddings for thirty years. Not one of him either. Family business.', 'Babam otuz yıl düğün çekti. Onun da tek fotoğrafı yok. Aile mesleği.']] },
            { t: ['Get some sleep. The cameras will keep.', 'Biraz uyu. Kameralar bekler.'], bond: 1, then: [['them', 'That\'s what worries me.', 'Beni korkutan da bu.']] },
            { t: ['Pull that frame. I want to see it.', 'O kareyi çıkar. Görmek istiyorum.'], bond: 0, then: [['them', 'On your screen. Six frames, then nothing.', 'Ekranında. Altı kare, sonra hiçbir şey.']] },
            { t: ['Glitches, Darren. Don\'t scare the crew.', 'Görüntü hatası, Darren. Mürettebatı korkutma.'], bond: -1, then: [['them', 'Copy. Glitches.', 'Anlaşıldı. Görüntü hatası.']] }] }])
      ];
      talks.forEach(p => p.then(upd));
      await Promise.all(talks);
    },
    async (L) => {      // 2: night, the keys knock on the hull
      L.obj('Gece oldu: ranzana dön ve uyu', [L.b1[0] + .6, 1, L.b1[1]]);
      let slept = false;
      L.interact(L.b1[0] + .6, 1, L.b1[1], 'Uyu', () => { slept = true; }, { once: true, r: 2.2 });
      await L.until(() => slept);
      await J.ui.fade(1, 1.2);
      Object.values(L.crewB).forEach(n => n.hide());
      L.dim = .3; L.keyHook.visible = false; G.t0 = J.T - 7 * 3600 - 20 * 60;
      LV.setPos(L.at(8, 2)[0], L.at(8, 2)[1], Math.PI);
      await J.ui.fade(0, 1.5);
      A.jingle(.6, .8); await L.wait(1.2); A.jingle(.5, .9);
      await L.say('Case O.', 'Joe\'nun anahtarı... yerinde değil.', 2.5);
      const [ax, az] = L.at(26, 8);
      L.doors.forEach((d, i) => { if (d.locked) L.unlock(i); });   // the airlock door opens tonight
      J.ui.toast('Hava kilidi kaydı · son açılış: BARTOLOZZI kartı · 03:11', 4.5);
      A.door(.4); A.jingle(.4, .8);
      L.obj('Sesi takip et', [ax, 1.6, az]);
      let k = 0;
      L.every((dt) => { k -= dt; if (k <= 0 && L.stage === 2) { k = 3.5; LV.knock(ax + 2, az, 3); } });
      await L.until(() => Math.hypot(P.x - ax, P.z - az) < 2.6);
      // a face at the porthole
      const g = LV.ghost(L, 'keis', ax + 2.6, az, -Math.PI / 2); g.m.root.position.y = .3;
      A.stinger(.8); A.shriek(.5); J.post.uGl.value = 1; L.flickAll = true;
      await L.wait(1.4);
      await L.say('Hoparlör (Case\'in sesi?)', 'Case... anahtarı geri ver.', 3);
      L.flickAll = false; LV.remove(g);
      await L.say('Case O.', 'Bu benim sesimdi. Ben bir şey söylemedim.', 3);
    },
    async (L) => {      // 3: the keys as a gang, chasing Mateo back to his cabin
      A.jingle(.8, -.6); A.jingle(.8, .6); A.kiesChant(.6, 0, 3, 1.5);
      const [qx, qz] = L.at(7, 3);
      L.obj('KABİNE KOŞ! (Shift)', [qx, 1.2, qz]);
      const spots = [L.at(22, 5), L.at(24, 8), L.at(20, 5), L.at(25, 7)];
      for (let i = 0; i < 4; i++) L.spawn('kucuk', ...spots[i], { state: 'chase', hunt: true, sight: 40, ttl: 0, dmgMul: .5, drop: false, spdMul: .8 });
      await L.until(() => P.z < L.at(7, 4)[1] - .6 && Math.abs(P.x - qx) < 6);
      const door = L.doors.find(d => d.cx === 7 && d.cz === 4); if (door) door.forceClosed = true;
      A.door(.6);
      await L.wait(.6);
      G.ens.forEach(e => { if (e.alive) LV.remove(e); });
      LV.knock(L.at(7, 5)[0], L.at(7, 5)[1], 6); A.jingle(.7);
      await L.say('Case O.', 'Kapının öbür tarafında... şıngırdıyorlar.', 3);
      await L.wait(2.5);
      if (door) door.forceClosed = false;
    },
    async (L) => {      // 3: back to the bunk, now there are three
      L.obj('Kabine dön', [L.b1[0], 2.3, L.b1[1] - .2]);
      L.keyHook = J.makeHangingKeys(L.root, 3, .15, 2.74, Math.random, 2.12); L.keyHook.position.set(L.b1[0], 0, L.b1[1] - .2);
      await L.until(() => Math.hypot(P.x - L.b1[0], P.z - L.b1[1]) < 2.2);
      A.jingle(.6);
      await L.say('Case O.', 'Üç tane... Üç anahtar. Dün bir taneydi.', 3);
      await L.say('Case O.', 'Joe\'ya sormayacağım. Henüz değil.', 2.5);
      await J.ui.fade(1, 2);
    }
  ]
};
J.TAPES.push({ n: 1, title: 'Fırlatma', date: '22–26.03.2011', place: 'Cape Canaveral → Odyssey 9', parts: [T1A, T1B] });

/* ======================================================================
   TAPE 2, YOLCULUK · Joe Bartolozzi · 14 Ekim – 1 Kasım 2011
   ====================================================================== */
const T2A = {
  crew: 'case', cam: 2, date: '14.08.2011', clock: [3, 4], amb: 'ship', place: 'Odyssey 9 · Jüpiter yörüngesinde 141. gün',
  card: ['KASET 2 · BÖLÜM 1', 'Karanlık', 'Case O. · Komutan', '14 Ağustos 2011 · Odyssey 9, Jüpiter yörüngesinde 141. gün'],
  build(L) {
    LV.buildShip(L, {});
    L.power = false;
    const at = (a, b) => L.at(a, b);
    L.keyHook = J.makeHangingKeys(L.root, 7, .25, 2.74, Math.random, 2.12); L.keyHook.position.set(L.b1[0], 0, L.b1[1] - .2);
    const fuseTaken = L.flags.f1 || L.flags.f2 || L.flags.f3;
    L.qCrew = {
      mateo: LV.npc(L, 'joe', L.b1[0], L.b1[1] + .85, 0, { lie: true, y: .8 }),
      case: LV.npc(L, 'mateo', L.b2[0], L.b2[1] + .85, 0, { lie: true, y: 1.8 }),
      parappa: LV.npc(L, 'parappa', L.b2[0] - .5, L.b2[1] - .2, -Math.PI / 2, { mode: 'sit', y: -.26 })
    };
    if (fuseTaken) { L.qCrew.mateo.hide(); L.keyHook.visible = false; }
    let snore = 2;
    L.every((dt) => { snore -= dt; if (snore <= 0 && L.qCrew.case.m.root.visible) { snore = 3.4; const [v, p] = A.at(L.b2[0], L.b2[1], 9); if (v > .01) A.nz(1.1, .12 * v, 260, 2, p, 'bandpass', 0, A.brown); } });
    L.pickup(at(12, 9)[0], at(12, 9)[1] + .4, 'gold', 1, { id: 'gold2' });
    L.pickup(at(14, 7)[0], at(14, 7)[1], 'med', 40, { id: 'm1' });
    L.pickup(at(20, 9)[0], at(20, 9)[1], 'bat', 1, { id: 'b2' });
    LV.log(L, at(14, 2)[0], .82, at(14, 2)[1], 'Gemi günlüğü · gün 98', ['Gün 3\'te Joe\'nun ranzasının üstünde bir anahtar vardı. Ertesi sabah üç. Bugün beş.', 'Geceleri şıngırdıyorlar. Gemide rüzgâr yok. Kimse dokunmuyor.', 'Gün 140: yedi.']);
    LV.log(L, at(20, 7)[0], .95, at(20, 7)[1] + .1, 'Darren · kamera notu', ['Gün 141. Koridor kamerası her gece 03:00\'te bir kare atlıyor.', 'Atlanan karede hep aynı şey var: duvarda asılı bir anahtar. Sonraki karede yok.']);
  },
  resume(L, i) { if (i >= 1 && P.weapons.indexOf('wrench') < 0) G.give('wrench'); },
  stages: [
    async (L) => {
      LV.setPos(L.at(8, 2)[0], L.at(8, 2)[1], Math.PI + .5);
      L.power = false;
      A.tone(660, 1.5, 'square', .05); A.tone(440, 1.5, 'square', .05, 0, null, .01, 1.6);
      L.qCrew.parappa.look = true;
      await L.say('Pip', 'Case... uyandın mı? Işıklar az önce gitti. Ben zaten uyuyamıyordum.');
      await L.say('Pip', 'Joe\'nun anahtarları bütün gece şıngırdadı. Yedi tane oldular. Kimse dokunmadı.');
      await L.say('Case O.', 'Mateo\'yla Joe\'yu uyandırma. Ben hallederim.');
      await L.say('Darren Watkins Jr.', 'Case! Ana güç gitti. Yaşam desteği yedekte, ama uzun dayanmaz.');
      await L.say('Darren Watkins Jr.', 'Mühendislikte üç sigorta yanmış. Yedekleri mutfağa, seraya ve depoya dağıtmıştık.');
      L.obj('Alet çantasından İngiliz anahtarını al', [L.toolbox[0], 1, L.toolbox[1] - .4]);
      let got = false;
      L.interact(L.toolbox[0], 1, L.toolbox[1] - .4, 'Alet çantası', () => { G.give('wrench'); got = true; }, { once: true, r: 2.2 });
      await L.until(() => got);
      J.ui.toast('Sol tık: vur · F: el feneri', 4);
    },
    async (L) => {
      const n = () => (L.flags.f1 ? 1 : 0) + (L.flags.f2 ? 1 : 0) + (L.flags.f3 ? 1 : 0);
      const upd = () => L.obj('Yedek sigortaları bul (' + n() + '/3) · mutfak, sera, depo', () => LV.nearestPick(L, 'fuse'));
      upd();
      const take = (id) => () => { L.flags[id] = 1; upd(); };
      L.pickup(L.at(13, 2)[0] + .7, L.at(13, 2)[1], 'fuse', 1, { id: 'f1', y: .82, onTake: take('f1') });
      L.pickup(L.at(19, 3)[0], L.at(19, 3)[1] + .2, 'fuse', 1, { id: 'f2', onTake: take('f2') });
      L.pickup(L.at(8, 9)[0], L.at(8, 9)[1], 'fuse', 1, { id: 'f3', onTake: take('f3') });
      LV.director2(L);
      await L.until(() => n() >= 1);
      await L.wait(1.5);
      A.jingle(.5, .8); await L.wait(.6); A.jingle(.4, .7);
      L.qCrew.mateo.hide(); L.keyHook.visible = false;
      await L.say('Pip', 'Case... Joe\'nun yatağı boş. Az önce buradaydı, uyuyordu. Anahtarlar da yok.');
      await L.say('Case O.', 'Kapıyı kilitle Pip. Ben sigortaları getiriyorum.');
      await L.until(() => n() >= 2);
      await L.wait(3);
      // the keys borrow a voice over the intercom
      L.flickAll = true; A.static(.5, .3);
      await L.say('Darren Watkins Jr.?', 'Case... hava kilidine gel. Hemen. Bir şey göstereceğim.', 3);
      L.flickAll = false;
      await L.wait(2);
      await L.say('Darren Watkins Jr.', 'Case? Hava kilidi mi? Ben bir şey demedim. Ben kamera odasındayım.', 3.5);
      await L.say('Forrest Waldron', 'Herkes dinlesin: COM-4\'ten gelen sese cevap vermeyin. O kanal bizim değil.', 3.5);
      await L.say('Darren Watkins Jr.', 'Koridor kamerasında bir şey var. Uzun. Çok uzun. Sana doğru gidiyor.');
      await L.until(() => n() >= 3);
    },
    async (L) => {
      LV.director2(L);
      L.obj('Mühendislikteki sigorta kutusuna sigortaları tak', [L.at(25, 1)[0], 1.4, L.at(25, 1)[1] - .7]);
      let done = false;
      L.interact(L.at(25, 1)[0], 1.4, L.at(25, 1)[1] - .7, 'Sigortaları tak (basılı tut)', () => { done = true; }, { hold: 2.5, r: 2.2 });
      await L.until(() => done);
      L.fb.userData.slots.forEach(s => s.material = J.M('fuseOn', { basic: true, color: 0x88ccff }));
      A.boom(.3); await L.wait(.4);
      L.power = true; A.setAmb('ship');
      if (G.ens.some(e => e.alive)) { A.shriek(.5, 0); G.ens.forEach(e => { if (e.alive) LV.remove(e); }); }
      await L.say('Case O.', 'Güç geri geldi. Yaşam desteği normal.');
      await L.say('Case O.', 'Sigorta kutusunun kapağı içeriden sökülmüş. Vidalar yan yana dizilmiş. Telaşla yapılmamış.', 4);
      await L.say('Forrest Waldron', 'Case, köprüye gel. Herkesi topluyorum.');
    },
    async (L) => {
      L.power = true;
      L.qCrew.case.hide(); L.qCrew.mateo.hide(); L.qCrew.parappa.hide();
      L.obj('Köprüye git', L.at(3, 5));
      LV.npc(L, 'forrest', L.at(2, 5)[0] + .3, L.at(2, 5)[1], -Math.PI / 2, { mode: 'sit', y: -.26 });
      LV.npc(L, 'darren', ...L.at(3, 7), -Math.PI / 2, { look: true });
      LV.npc(L, 'joe', ...L.at(4, 3), -Math.PI / 2, { look: true });
      LV.npc(L, 'parappa', ...L.at(1, 3), 0, { look: true });
      LV.npc(L, 'mateo', ...L.at(4, 7), -Math.PI / 2, { look: true });
      await L.until(() => P.x < L.at(5, 5)[0] + 1);
      await L.say('Forrest Waldron', 'Joe\'yu depoda bulduk. Kasaların arasında uyuyordu. Hiçbir şey hatırlamadığını söylüyor.');
      await L.say('Joe Bartolozzi', 'Anahtarlarım kayboldu. Kabinimdeydi. Şimdi... sadece ip asılı.');
      await L.say('Forrest Waldron', 'Rota hazır: 28 Ağustos\'ta önce Callisto, aynı akşam Europa İstasyonu. On dört gün.');
      await L.say('Darren Watkins Jr.', 'İstasyonun bu sabahki raporu normal. 238 kişi. Ama sonuna biri bir satır eklemiş: "Anahtarları duvara asmayı bırakın."', 5);
      await L.say('Forrest Waldron', 'İmza yok. Kimse yazdığını söylemiyor.');
      await L.say('Case O.', 'Devam ediyoruz. Kenetlenince kendimiz sorarız.');
    }
  ]
};
const T2B = {
  crew: 'case', cam: 2, date: '28.08.2011', clock: [21, 30], amb: 'ship', place: 'Odyssey 9 · Europa yörüngesi',
  card: ['KASET 2 · BÖLÜM 3', 'Kenetlenme', 'Case O.', '28 Ağustos 2011 · Callisto\'dan sonra, Europa İstasyonu'],
  build(L) {
    LV.buildShip(L, { calm: true, sky: { jup: [-60, 30, 260, 150], eur: [90, 6, 150, 12] } });   // both in the observation deck's south windows
    { const di = L.doors.findIndex(d => d.cx === 24 && d.cz === 6); if (di >= 0) L.unlock(di); }   // you come in from the lander through the airlock: its inner door must open
    const st = L.station = J.makeStation(); st.position.set(-125, 4, 13.75); st.rotation.y = 0; L.root.add(st);
    L.light(-60, 6, 13, 0xffd8a0, 1.2, 40, { always: true });
    LV.npc(L, 'forrest', L.at(2, 5)[0] + .3, L.at(2, 5)[1], -Math.PI / 2, { mode: 'sit', y: -.26 });
    LV.npc(L, 'darren', ...L.at(3, 7), -Math.PI / 2, { look: true });
    LV.npc(L, 'joe', ...L.at(4, 3), -Math.PI / 2, { look: true });
    LV.npc(L, 'parappa', ...L.at(1, 3), 0, { look: true });
    LV.npc(L, 'mateo', ...L.at(4, 7), -Math.PI / 2, { look: true });
  },
  stages: [
    async (L) => {
      LV.setPos(L.at(24, 13)[0], L.at(24, 13)[1], Math.PI);   // facing the big windows
      await L.say('Forrest Waldron', 'Herkes köprüye. Callisto arkada kaldı, Europa\'ya yaklaşıyoruz. Görmek isteyen gözlem güvertesine baksın.', 3.5);
      L.obj('Gözlem güvertesinden Europa\'ya bak, sonra köprüye git', L.at(3, 5));
      await L.wait(3);
      await L.say('Case O.', 'Beş aydır Jüpiter\'e bakıyorum, hâlâ alışamadım. Şu çatlak beyaz top da Europa.', 3.5);
      await L.until(() => P.x < L.at(5, 5)[0] + 1);
      await L.say('Case O.', 'Telsizde hâlâ "Jüpiter" diyoruz, değil mi? Herkes Europa\'ya geldiğimizi biliyor zaten.');
      await L.say('Darren Watkins Jr.', 'İstasyondan 238 kişinin hiçbiri cevap vermiyor. Ama COM-4 sürekli cızırdıyor.');
      await L.say('Mateo O. Algo', 'Kargodaki kasa... B-7. Dün gece içinden şıngırtı geldi. Boştu halbuki.');
      await L.say('Darren Watkins Jr.', 'Bir şey daha. Callisto\'dan dönünce hava kilidi on beş dakika açık kalmış. Kayıtta kapıdan geçen kimse yok.', 4.5);
      await L.say('Case O.', 'On beş dakika... ve hiçbirimiz fark etmedik.');
      await L.say('Case O.', J.tx('And the sample from the cave is still in my bag.', 'Mağaradaki numune de hâlâ çantamda.'));
    },
    async (L) => {
      await L.say('Forrest Waldron', 'İşte orada. Europa Araştırma İstasyonu. Işıkları yanıyor ama kimse cevap vermiyor.');
      await L.say('Forrest Waldron', 'Otomatik kenetlenme kabul edilmedi. Elle yapacağız. Case, hizalama sende.');
      L.obj('Köprüdeki konsoldan kenetlenmeyi yap', [L.at(3, 5)[0] - .6, 1.2, L.at(3, 5)[1]]);
      let ok = false;
      L.interact(L.at(3, 5)[0] - .3, 1.2, L.at(3, 5)[1], 'Kenetlenme konsolu', async () => {
        const p = L.station.localToWorld(L.station.userData.port.clone());
        await G.dockGame({ from: [p.x + 60, p.y + 2, p.z + 4], at: [p.x, p.y, p.z], time: 10 });
        ok = true;
      }, { once: true, r: 2.4 });
      await L.until(() => ok);
      A.boom(.5); P.shake = .8; A.door(.6);
      await L.say('Darren Watkins Jr.', 'Kenetlendik. 28 Ağustos 2011, 21:47. Kamera bağlantısı yok, istasyonun içi karanlık.');
      await L.say('Forrest Waldron', 'Hava basıncı normal. Kapıyı açıyorum. Hep birlikte giriyoruz.');
      await L.wait(1.2);
      // from the other side of the docking hatch: knocking, and the keys chanting their own name
      LV.knock(L.at(1, 5)[0] - 2, L.at(1, 5)[1], 4); await L.wait(1.6);
      A.kiesChant(.5, -.6, 3, .9);
      await L.say('Mateo O. Algo', 'Kapının öbür tarafından... biri vuruyor.', 2.6);
      A.stinger(.7); J.post.uGl.value = 1;
      await J.ui.fade(1, .25);
      A.static(1.5, .4);
      await L.wait(1.2);
    }
  ]
};
const T2C = {
  crew: 'case', cam: 2, date: '28.08.2011', clock: [22, 5], amb: 'station', place: 'Europa Araştırma İstasyonu',
  card: ['TAM OYUN', 'İstasyon', 'Case O.', '28 Ağustos 2011 · Europa Araştırma İstasyonu, 238 personel'],
  build(L) {
    LV.buildStation(L, { clean: true });
    const at = (a, b) => L.at(a, b);
    L.dockCrew = {
      forrest: LV.npc(L, 'forrest', ...at(2, 8), Math.PI / 2, { look: true }), darren: LV.npc(L, 'darren', ...at(3, 10), Math.PI / 2, { look: true }),
      case: LV.npc(L, 'joe', ...at(4, 8), Math.PI / 2, { look: true }), parappa: LV.npc(L, 'parappa', ...at(2, 11), Math.PI / 2, { look: true }),
      mateo: LV.npc(L, 'mateo', ...at(4, 11), Math.PI / 2, { look: true })
    };
    L.interact(at(19, 13)[0], 1, at(19, 13)[1], 'Revir kaydını oku', () => LV.note(L, 'Revir kaydı', ['Personel: 238. Yoklama 25 Ağustos: 197. 26 Ağustos: 112. 28 Ağustos: 41.', 'Yaralanma yok. Kan yok. Sadece eksiliyorlar.', 'Herkes aynı şeyi söylüyor: koridorda anahtar sesi.']), { once: true });
    LV.log(L, at(26, 13)[0], .82, at(26, 13)[1], 'Lab A notu', ['Çekirdek numunesi 7, Europa buzu, 1,9 km derinlik.', 'İçinde bir boşluk var. Şekli bir anahtar deliğine benziyor.', 'Anahtarları duvarlara asmayı bırakın. Kimse asmadı. Kendileri asılıyor.']);
    LV.log(L, at(9, 5)[0], .02, at(9, 5)[1], 'Güvenlik şefi', ['26 Ağustos. Telsizlerden kendi sesimizi duyuyoruz. Söylemediğimiz şeyleri söylüyor.', 'Sesin söylediği yere gitmeyin.']);
  },
  stages: [
    async (L) => {
      LV.setPos(L.at(3, 9)[0], L.at(3, 9)[1] + .4, -Math.PI / 2);
      await L.say('Forrest Waldron', 'Kimse yok. Kenetlenme bölmesi boş, ışıklar titriyor.');
      await L.say('Case O.', 'Yoklama tahtasına bakın. 238. Son yoklama 28 Ağustos sabahı.');
      await L.say('Darren Watkins Jr.', 'Kamera odasını çalıştırabilirim. Case, sen bir tur at, odalara bak.');
      const rooms = [['Kamera odası', L.at(10, 6), 'Kameralar çalışıyor ama 25 Ağustos\'tan sonraki kayıtlar boş. Sadece cızırtı.'],
        ['Yemekhane', L.at(11, 14), 'Tepsiler dolu. Yemekler soğumuş ama bozulmamış. Kimse sofradan kalkmamış gibi.'],
        ['Revir', L.at(19, 14), 'Yataklar düzgün. Sedyede bir sürü anahtar, ipe dizilmiş.'],
        ['Yatakhane', L.at(17, 5), 'Yataklar yapılmış. Yastıkların üstünde... birer anahtar.']];
      const seen = {};
      const left = () => rooms.filter(r => !seen[r[0]]);
      L.obj('İstasyonu kontrol et (0/4): kamera odası, yemekhane, revir, yatakhane', () => { let b = null, bd = 1e9; for (const r of left()) { const d = Math.hypot(r[1][0] - P.x, r[1][1] - P.z); if (d < bd) { bd = d; b = r[1]; } } return b; });
      for (const r of rooms) L.trig(r[1][0], r[1][1], 3.2, async () => { seen[r[0]] = 1; J.ui.obj('İstasyonu kontrol et (' + Object.keys(seen).length + '/4): kamera odası, yemekhane, revir, yatakhane'); await L.say('Case O.', r[2], 4); if (Math.random() < .5) A.jingle(.3, (Math.random() - .5)); });
      await L.until(() => left().length === 0);
      await L.wait(1);
      LV.knock(L.at(20, 10)[0], L.at(20, 10)[1], 5);
      await L.say('Case O.', 'Havalandırmanın içinden... şıngırtı geliyor.', 2.5);
    },
    async (L) => {
      L.obj('Kenetlenme bölmesine dön, mürettebatla buluş', L.at(3, 9));
      await L.until(() => Math.hypot(P.x - L.at(3, 9)[0], P.z - L.at(3, 9)[1]) < 4);
      await L.say('Forrest Waldron', 'Burada uyumuyoruz. Sabah ekip olarak dağılacağız.');
      await L.say('Darren Watkins Jr.', 'Gece vardiyası bende. Kamera odasından her yeri görürüm.');
      await L.say('Joe Bartolozzi', 'Ben kenetlenme bölmesinde kalırım. Odyssey\'yle bağlantıyı biri tutmalı.');
      await L.say('Case O.', 'Sabah ilk iş cephaneliğe bakarım.');
      await L.say('Pip', 'Forrest\'la ben kapsül hangarına. Marş motorları sağlam mı görelim.');
      await L.say('Mateo O. Algo', 'Ben istasyonun kargosuna bakarım. Şıngırtı oradan geliyor, Joe.');
      await L.say('Joe Bartolozzi', 'Kapıları ben kilitlerim. Siz yatın.', 2.6);
      await L.say('Forrest Waldron', 'Herkes Odyssey\'ye. Darren kamera odasında nöbette, Joe kenetlenme bölmesinde. Saat 22:40.');
      const c = L.dockCrew, dorm = L.at(17, 6);
      for (const k of ['forrest', 'case', 'parappa', 'mateo']) c[k].path([L.at(3, 9), L.at(1, 9)], 1.5).then(() => c[k].hide());
      c.darren.path([L.at(7, 9), L.at(10, 9), L.at(10, 6)], 1.5).then(() => c.darren.hide());
      await L.wait(2);
    }
  ]
};
/* ---- Tape 2, part 2: spacewalk on the hull, the keys "board the hull" and knock on it ---- */
const HR = 5, HZ0 = -44, HZ1 = 40;          // hull radius and length; the top of the hull is y = 0
const hullY = (x, z) => (Math.abs(x) < HR - .3 && z > HZ0 && z < HZ1) ? Math.sqrt(HR * HR - x * x) - HR : -60;
const T2E = {
  crew: 'case', cam: 2, date: '24.08.2011', clock: [10, 12], amb: 'space', place: 'Odyssey 9 · dış gövde',
  card: ['KASET 2 · BÖLÜM 2', 'Dış Gövde', 'Case O. · uzay yürüyüşü', '24 Ağustos 2011 · Dünya ile bağlantı kesildi · gövdede birlikte hareket eden şeyler'],
  build(L) {
    LV.env({ fog: [0x000000, 200, 900], hemi: [0x6a7488, 0x101010, .35], sun: [0xfff6e8, 1.4, [80, 40, -60]], flashD: 30 });
    LV.sky(L, { jup: [-260, -60, -420, 190], eur: [160, 30, -500, 10], n: 2200 });
    J.sph(10, 10, 8, J.M('sunb', { basic: true, color: 0xfffbe8, fog: false }), 500, 250, -380, L.root);
    J.groundFn = hullY;
    L.bounds = [-6, HZ0 + 1, 6, HZ1 - 1];
    L.surf = () => 'metal';
    const hull = J.M('hullE', { tex: 'hull', flat: false }), dark = J.col(0x2a2c30), gold = J.col(0xc89a3a, { spec: 0xffdd88, shin: 40 });
    const body = J.cyl(HR, HR, HZ1 - HZ0, 24, hull, 0, -HR, (HZ0 + HZ1) / 2, L.root); body.rotation.x = Math.PI / 2;
    J.cyl(HR * .6, HR, 6, 24, hull, 0, -HR, HZ0 - 3, L.root).rotation.x = -Math.PI / 2;     // bow
    J.cyl(HR * 1.1, HR * .8, 5, 24, gold, 0, -HR, HZ1 + 2.5, L.root).rotation.x = Math.PI / 2; // engine block
    J.cyl(3, 5, 7, 16, dark, 0, -HR, HZ1 + 8, L.root).rotation.x = Math.PI / 2;               // engine bell
    for (let z = HZ0 + 4; z < HZ1; z += 8) { const r = new THREE.Mesh(new THREE.TorusGeometry(HR + .05, .08, 4, 24), dark); r.position.set(0, -HR, z); L.root.add(r); }
    for (const s of [-1, 1]) { J.box(.08, .08, HZ1 - HZ0 - 4, J.col(0xd4a41e), s * 1.4, Math.sqrt(HR * HR - 1.96) - HR + .35, (HZ0 + HZ1) / 2, L.root); }
    for (const s of [-1, 1]) for (let i = 0; i < 3; i++) { J.box(16, .1, 5, J.M('solar', { color: 0x1c2a5a, spec: 0x8899ff, shin: 60 }), s * 14, -HR, -10 + i * 12, L.root); J.cyl(.2, .2, 6, 5, dark, s * 6, -HR, -10 + i * 12, L.root).rotation.z = Math.PI / 2; }
    // the high-gain dish at the bow, the relay at mid-ship, the stern beacon
    const dish = new THREE.Group(); L.root.add(dish); dish.position.set(0, 0, HZ0 + 3);
    J.cyl(.25, .3, 3, 6, dark, 0, 1.5, 0, dish); const d = J.cyl(2.4, .3, .9, 12, J.col(0xe8e6de), 0, 3.3, 0, dish); d.rotation.x = -.7;
    J.addCol(-.4, HZ0 + 2.6, .4, HZ0 + 3.4, -1, 4);
    L.junctions = [[0.9, HZ0 + 6, 'Anten bağlantısı'], [-1.1, -6, 'Röle kutusu'], [1, 26, 'Kıç işaret lambası']].map(([x, z, name], i) => {
      const y = hullY(x, z), g = new THREE.Group(); L.root.add(g); g.position.set(x, y, z);
      J.box(.7, .5, .5, J.col(0x5a6066), 0, .25, 0, g); g.userData.lamp = J.box(.12, .12, .12, J.M('jl' + i, { basic: true, color: 0xff3020 }), 0, .56, 0, g);
      J.addCol(x - .35, z - .25, x + .35, z + .25, y - 1, y + .5);
      L.light(x, y + 1, z, 0xff3020, .6, 5, { always: true });
      return { x, z, y, name, g, i };
    });
    // the airlock hatch (exit and return)
    L.hatch = [0, 10];
    J.cyl(1, 1, .3, 10, dark, 0, .1, 10, L.root); J.cyl(.8, .8, .32, 10, J.col(0x55595c), 0, .12, 10, L.root);
    L.light(0, 1.5, 10, 0x80c0ff, .8, 6, { always: true });
    for (const z of [-26, -14, -2, 4, 14, 22, 30]) L.pickup(z % 4 ? -1.6 : 1.6, z, 'o2', 1, { id: 'eo2' + z });
    L.pickup(2, -30, 'bat', 1, { id: 'eb' });
    // tether: drifting off the hull pulls you back with a jolt
    L.safe = [0, 8];
    L.every(() => {
      if (P.onG && hullY(P.x, P.z) > -10) L.safe = [P.x, P.z];
      if (P.y < -6 && !P.dead) { A.thud(.5); J.ui.toast('Güvenlik halatı seni gövdeye geri çekti', 2.5); G.damage(3); LV.setPos(L.safe[0] * .5, L.safe[1], P.yaw); }
    });
    let br = 2; L.every((dt) => { br -= dt; if (br <= 0) { br = P.st < 40 ? 1.6 : 3.4; A.breath(.035, P.st < 40); } });
  },
  setup(L) { G.give('wrench'); P.useO2 = true; L.o2Drain = ({ easy: .15, normal: .25, hard: .4 })[J.set.diff] || .25; P.speed = .95; },
  resume(L) { P.useO2 = true; L.o2Drain = ({ easy: .15, normal: .25, hard: .4 })[J.set.diff] || .25; P.speed = .95; },
  stages: [
    async (L) => {
      LV.setPos(0, 9, Math.PI);
      await L.say('Forrest Waldron', 'Case, Dünya ile bağlantı üç gündür yok. Anten, röle ve kıçtaki işaret lambası; üçü birden.', 3.5);
      await L.say('Darren Watkins Jr.', 'Kamerada gövdenin üstünde hareket görüyorum. Buz parçası olabilir.', 3);
      await L.say('Case O.', 'Buz parçası şıngırdamaz, Darren.', 2.5);
      J.ui.toast('Manyetik botlar: gövdede yürü · Kenardan düşersen halat seni geri çeker · Oksijeni izle', 6);
    },
    async (L) => {
      const n = () => L.junctions.filter(j => L.flags['j' + j.i]).length;
      L.obj('Gövdedeki üç arızayı onar (' + n() + '/3)', () => { let b = null, bd = 1e9; for (const j of L.junctions) { if (L.flags['j' + j.i]) continue; const d = Math.hypot(j.x - P.x, j.z - P.z); if (d < bd) { bd = d; b = [j.x, j.y + 1, j.z]; } } return b; });
      const spawned = {};
      L.every(() => { for (const j of L.junctions) if (!spawned[j.i] && !L.flags['j' + j.i] && Math.hypot(j.x - P.x, j.z - P.z) < 16) { spawned[j.i] = 1; const nK = ({ easy: 0, normal: 1, hard: 2 })[J.set.diff] ?? 1; for (let k = 0; k < nK + (j.i === 2 ? 1 : 0); k++) L.spawn('kucuk', j.x + J.rnd(-4, 4), j.z + J.rnd(-5, 5), { state: 'chase', sight: 14, spdMul: .7, dmgMul: .5 }); LV.knock(j.x, j.z, 4); } });
      for (const j of L.junctions) {
        if (L.flags['j' + j.i]) { j.g.userData.lamp.material = J.M('jlok', { basic: true, color: 0x40ff60 }); continue; }
        L.interact(j.x, j.y + .5, j.z, j.name + ': onar (basılı tut)', () => {
          L.flags['j' + j.i] = 1; j.g.userData.lamp.material = J.M('jlok', { basic: true, color: 0x40ff60 }); A.beep(1300, .2);
          J.ui.obj('Gövdedeki üç arızayı onar (' + n() + '/3)');
          if (j.i === 0) L.say('Forrest Waldron', 'Anten sinyali geldi! Dünya duyuyor... sanırım.', 3);
        }, { hold: ({ easy: 1, normal: 1.6, hard: 2.4 })[J.set.diff] || 1.6, r: 2.8 });
      }
      await L.until(() => n() >= 3);
    },
    async (L) => {
      await L.say('Forrest Waldron', 'Bağlantı tamam. Mesajımız otuz beş dakikada Houston\'da olur. Case, hemen içeri gel.', 3);
      await L.say('Darren Watkins Jr.', 'Case... kıçta, motorun yanında biri duruyor. Gövdenin üstünde. Kıyafeti yok.', 3.5);
      A.stinger(.6);
      const big = L.spawn('keis', .5, HZ1 - 3, { state: 'stalk', sight: 40, stalkMul: ({ easy: .6, normal: .8, hard: 1.1 })[J.set.diff] || .8, spdMul: .7, drop: false, lightFlee: true, lightDespawn: true, dmgMul: .5 });
      big.yaw = Math.PI;
      A.kiesChant(.7, 0, 3, .9);
      L.obj('Hava kilidine dön!', [L.hatch[0], 1, L.hatch[1]]);
      let ok = false;
      L.interact(L.hatch[0], .8, L.hatch[1], 'Hava kilidine gir', () => { ok = true; }, { once: true, r: 2.4 });
      await L.until(() => ok);
      A.door(.6);
      await L.say('Case O.', 'İçerideyim. Kapak kapalı.', 2.2);
      LV.knock(0, 10, 5);
      await L.say('Case O.', 'Kapağa vuruyor. Dışarıdan. Uzayda.', 3);
      await J.ui.fade(1, 1.5);
    }
  ]
};
J.TAPES.push({ n: 2, title: 'Yolculuk', date: '14.10 – 01.11.2011', place: 'Odyssey 9 → Europa İstasyonu', parts: [T2A, T2E, T2B] });
// the station arrival comes after the demo (full game)
J.LATER = J.LATER || []; J.LATER.push({ n: 'station', parts: [T2C] });
})();
