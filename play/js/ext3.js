'use strict';
/* Every tape gets at least two chapters, and there are two more endings:
   SEVENTH (you let the third signature in at Ganymede, and Pod 2 carries a second trace) and
   WITNESS (Case comes home alone and tells the press everything). */
(() => {
const G = J.G, P = G.P, A = J.A, RT = J.RT, LV = J.LV, T = J.tx, $ = J.$, CS = J.CS;
const NM = (id) => (J.CREW[id] ? J.CREW[id].name : id);
const say = (L, id, en, tr, d) => L.say(NM(id), T(en, tr), d);
const radio = (L, id, en, tr, d) => { A.radio(); return L.say(NM(id), T(en, tr), d); };
const near = (x, z, r = 2) => Math.hypot(P.x - x, P.z - z) < r;
const toast = (en, tr, d) => J.ui.toast(T(en, tr), d);
const use = (L, x, y, z, en, tr, o = {}) => new Promise(res => L.interact(x, y, z, () => T(en, tr), () => res(), Object.assign({ once: true, r: 2.4 }, o)));
const walkTo = async (L, en, tr, x, z, r = 2.2) => { L.obj(T(en, tr), [x, 1.2, z]); await L.until(() => near(x, z, r)); L.obj('', null); };
const note = async (L, en, tr, lines) => { toast(en, tr, 2.5); for (const [e, t] of lines) await L.say(T('Log', 'Kayıt'), T(e, t)); };
const fadeCard = async (k, en, tr, sub) => { await J.ui.fade(1, .5); await J.ui.card(k, T(en, tr), sub ? T(...sub) : '', '', J.auto ? .2 : 2.4); await J.ui.fade(0, .6); };
const choose = (title, opts) => G.choose(T(...title), opts.map(o => T(...o)));
const unlockAll = (L) => L.doors.forEach((d, i) => { if (d.locked) L.unlock(i); });
const dim = (L, k) => { for (const l of L.lights) if (!l.always) l.i *= k; };
const shipLight = (L, k = 1) => { LV.env({ fog: [0x07080c, 10, 70], hemi: [0x8a94a8, 0x202024, .8 * k] }); for (const l of L.lights) if (!l.always) l.i *= 1.25; };
// several things to look at, in any order, with a counter
const inspect = async (L, list, en, tr) => {
  const n = () => list.filter(s => s.done).length, lab = () => T(en, tr) + ' (' + n() + '/' + list.length + ')';
  L.obj(lab(), () => { const s = list.find(q => !q.done); return s ? [s.x, s.y, s.z] : null; });
  await new Promise(res => { for (const s of list) L.interact(s.x, s.y, s.z, () => T(...s.label), async () => { if (s.busy) return; s.busy = true; await s.fn(); s.done = true; J.ui.obj(lab()); if (n() >= list.length) res(); }, { once: true, r: 2.3 }); });
  L.obj('', null);
};

/* ---------------- endings ---------------- */
J.endingOf = () => {
  const open = RT.f('podLocker') === 'OPEN', ret = RT.f('lastSend') === 'RETURN';
  if (open && ret) return 'NOBODY';
  if ((open || ret) && RT.f('ganyLet') === true) return 'SEVENTH';
  return (open || ret) ? 'ECHO' : 'ALONE';
};
J.ENDINGS.SEVENTH = ['The Seventh', 'Yedinci'];
J.ENDINGS.WITNESS = ['The Witness', 'Tanık'];
J.echoLike = (e) => e === 'ECHO' || e === 'SEVENTH';

/* ---------------- tape 1 · chapter 2 · John B. Lang's room ---------------- */
const BARR = LV.carve(16, 12, (c) => {
  c.rect(1, 4, 14, 5, '.');
  c.rect(2, 7, 6, 10, 'r'); c.set(4, 6, 'D');
  c.rect(9, 7, 13, 10, 's'); c.set(11, 6, 'D');
  c.lights(1, 4, 14, 5, 4, 2); c.lights(2, 7, 6, 10, 3); c.lights(9, 7, 13, 10, 3);
});
J.P_LANG = {
  crew: 'case', cam: 1, date: '22.03.2011', clock: [23, 40], amb: null, place: 'Cape Canaveral',
  cardT: [['Lang\'s Room', 'Lang\'in Odası'], ['Case O. · Commander', 'Case O. · Komutan'], ['22 March 2011 · 23:40 · the barracks behind Hangar 39-B', '22 Mart 2011 · 23:40 · Hangar 39-B\'nin arkasındaki koğuş']],
  helpT: ['John B. Lang\'s room. Look at the radio, the notebook and the keys, then check the storeroom across the corridor.', 'John B. Lang\'in odası. Radyoya, deftere ve anahtarlara bak, sonra koridorun karşısındaki depoya bak.'],
  bridge: ['22 March, 23:40. Three and a half hours to launch. Nobody has told us where John B. Lang went.', '22 Mart, 23:40. Fırlatmaya üç buçuk saat var. John B. Lang\'in nereye gittiğini kimse söylemedi.'],
  build(L) {
    LV.env({ fog: [0x0c0d10, 10, 40], hemi: [0xb0a890, 0x282018, 1.1] });
    L.grid(BARR, {
      '.': { floor: 'floor', wall: 'wall', ceil: 'panel', h: 3, trim: 'dark', li: .8 },
      r: { floor: 'carpet', wall: 'wall', ceil: 'panel', h: 2.8, lc: 0xffe2b8, li: 1.4, ld: 9 },
      s: { floor: 'concrete', wall: 'corr', ceil: 'dark', h: 3, li: .6 }
    }, {});
    L.surf = () => 'floor';
    const at = (a, b) => L.at(a, b);
    // the bed, made with corners; the desk with the radio and the notebook; the hook with seven keys
    const [bx, bz] = at(2, 9);
    J.box(1, .45, 2.1, J.col(0x4a5a3a), bx, .3, bz, L.root); J.box(.9, .1, .4, J.col(0xe8e4da), bx, .58, bz - .8, L.root); J.addCol(bx - .5, bz - 1.05, bx + .5, bz + 1.05, -1, .6);
    const [dx, dz] = at(5, 9); L.solid(J.prop.table(L.root, 1.3, .7), dx + .3, dz, 1.3, .7, .8); L.place(J.prop.chair(L.root), dx + .3, dz - .8, 0);
    L.radioAt = [dx + .65, .95, dz]; J.box(.34, .2, .16, J.col(0x2a2c30), dx + .65, .9, dz, L.root); J.cyl(.02, .02, .3, 4, J.col(0x999999), dx + .8, 1.1, dz, L.root);
    L.bookAt = [dx, .85, dz]; J.box(.22, .03, .3, J.col(0x5a2a1a), dx, .82, dz, L.root);
    const [kx, kz] = at(3, 7); L.keysAt = [kx + .4, 1.8, kz - CS / 2 + .2];
    J.makeHangingKeys(L.root, 7, .5, 2.25, J.seed(7)).position.set(L.keysAt[0], 0, L.keysAt[2] + .05);
    J.box(.5, .9, .08, J.col(0x4a5a3a), kx - .6, 1.6, kz - CS / 2 + .08, L.root);
    RT.label(L, ['J. B. LANG'], dx + .3, 1.85, at(5, 7)[1] - CS / 2 + .02, 0, .5, .1, { tw: 96, th: 20, bg: '#e8e2d0', fg: '#1a1a1a', size: 12 });
    // the storeroom: crates, and a floor hatch to the hangar's sub-level, scratched from below
    for (const [cx, cz] of [[9, 7], [13, 7], [13, 10]]) L.solid(J.prop.crate(L.root, 1.2, 1, 1.2), ...at(cx, cz), 1.2, 1.2, 1);
    L.hatchAt = at(11, 9);
    J.box(1.3, .03, 1.3, J.M('hatchL', { tex: 'hazard' }), L.hatchAt[0], .015, L.hatchAt[1], L.root);
    for (let i = 0; i < 9; i++) { const s = J.box(.03, .005, .35 + Math.random() * .3, J.M('scr2', { basic: true, color: 0x1a1612 }), L.hatchAt[0] - .7 + Math.random() * 1.4, .035, L.hatchAt[1] + (i % 2 ? .72 : -.72), L.root); s.rotation.y = (Math.random() - .5) * .8; }
    L.mp = LV.npc(L, 'soldier', at(4, 5)[0] + 1.4, at(4, 5)[1], Math.PI, { look: true });
  },
  stages: [
    async (L) => {
      LV.setPos(L.at(1, 4)[0] + .4, L.at(1, 4)[1] + 1.2, -Math.PI / 2);
      await say(L, 'soldier', 'Commander. Mr. Lang\'s room is sealed by order of the base. Five minutes, then I take you to the pad.', 'Komutanım. Bay Lang\'in odası üs emriyle mühürlü. Beş dakika, sonra sizi rampaya götürüyorum.');
      await say(L, 'case', 'Five minutes is plenty.', 'Beş dakika yeter.');
      const [x, z] = L.at(4, 8); await walkTo(L, 'Go into Lang\'s room', 'Lang\'in odasına gir', x, z, 1.8);
    },
    async (L) => {
      toast('The bed is made with hospital corners. His boots are still under it.', 'Yatak hastane usulü yapılmış. Botları hâlâ altında.', 4);
      await inspect(L, [
        { x: L.radioAt[0], y: L.radioAt[1], z: L.radioAt[2], label: ['Listen to the radio', 'Radyoyu dinle'], fn: async () => { A.static(2.5, .25); await L.say(T('Radio', 'Radyo'), T('...seven went... ...seven...', '...yedi gitti... ...yedi...'), 3.5); } },
        { x: L.bookAt[0], y: L.bookAt[1], z: L.bookAt[2], label: ['Read the notebook', 'Defteri oku'], fn: () => note(L, 'J. B. Lang · notebook', 'J. B. Lang · defter', [
          ['21 March. They moved a crate onto the pad tonight. B-7. It is not on any manifest.', '21 Mart. Bu gece rampaya bir kasa taşıdılar. B-7. Hiçbir listede yok.'],
          ['Someone knocked on it from the inside. Seven times. I counted.', 'Biri ona içeriden vurdu. Yedi kez. Saydım.'],
          ['I told Joe. Joe said: forget it, John. They promised us we come home.', 'Joe\'ya söyledim. Joe dedi ki: unut gitsin John. Eve döneceğimize söz verdiler.']]) },
        { x: L.keysAt[0], y: L.keysAt[1], z: L.keysAt[2], label: ['Look at the keys on the hook', 'Kancadaki anahtarlara bak'], fn: async () => { A.jingle(.3); toast('Seven old brass keys. None of them fits anything in this building.', 'Yedi eski pirinç anahtar. Hiçbiri bu binadaki bir kilide uymuyor.', 4); await L.wait(2); } }
      ], 'Look around Lang\'s room', 'Lang\'in odasına bak');
    },
    async (L) => {
      for (let i = 0; i < 7; i++) { LV.knock(...L.hatchAt, 1); await L.wait(.5); }
      toast('Seven knocks. From the storeroom across the corridor.', 'Yedi vuruş. Koridorun karşısındaki depodan.', 3.5);
      const [x, z] = L.at(11, 8); await walkTo(L, 'Check the storeroom', 'Depoya bak', x, z, 2);
      toast('A floor hatch down to the hangar\'s sub-level. The scratches around it go outward. From underneath.', 'Hangarın alt katına inen bir yer kapağı. Etrafındaki çizikler dışarı doğru. Alttan.', 5);
      await use(L, L.hatchAt[0], .3, L.hatchAt[1], 'Pull the hatch (hold)', 'Kapağı çek (basılı tut)', { hold: 1.2, r: 2.4 });
      A.thud(.3); toast('It doesn\'t move. It\'s bolted from below.', 'Kıpırdamıyor. Alttan sürgülenmiş.', 3);
      L.mp.go(L.at(11, 5)[0], L.at(11, 5)[1] + .4, 2.4);
      await say(L, 'soldier', 'Commander! Time\'s up. The pad. Now.', 'Komutanım! Süre doldu. Rampa. Hemen.');
      await say(L, 'case', 'Who has the keys to the sub-level?', 'Alt katın anahtarları kimde?');
      await say(L, 'soldier', 'There is no sub-level, sir.', 'Alt kat yok, efendim.');
      await J.ui.fade(1, .8);
    }
  ]
};

/* ---------------- tape 5 · chapter 2 · seven frames ---------------- */
// a hand print left on glass: palm pressure, jointed fingers with ridged pads, frost grown into the fingers
J.handPrintTex = (mirror, seed) => {
  const r = J.seed(seed), W = 128, H = 160;
  const mk = () => { const c = document.createElement('canvas'); c.width = W; c.height = H; const x = c.getContext('2d'); if (mirror) { x.translate(W, 0); x.scale(-1, 1); } return [c, x]; };
  const [c, x] = mk(), [mc, m] = mk(), [hc, h] = mk();
  const ink = (a) => 'rgba(232,238,244,' + a + ')', out = (a) => 'rgba(0,0,0,' + a + ')';
  const fingers = [[45, 82, -.2, [17, 12, 11], 12], [59, 77, -.06, [20, 14, 12], 13], [74, 77, .06, [19, 13, 12], 13], [88, 81, .19, [15, 11, 10], 11], [39, 106, -1.02, [18, 15], 15]];
  const geo = fingers.map(([bx, by, a, segs, w]) => { const dx = Math.sin(a), dy = -Math.cos(a), len = segs.reduce((p, q) => p + q, 0); return { bx, by, a, segs, w, dx, dy, len, tx: bx + dx * len, ty: by + dy * len }; });
  // 1. the whole hand as one solid mask, so overlaps never double up
  m.fillStyle = '#fff'; m.strokeStyle = '#fff'; m.lineCap = 'round';
  m.beginPath(); m.moveTo(38, 82); m.bezierCurveTo(33, 104, 38, 132, 60, 142); m.bezierCurveTo(80, 149, 97, 136, 99, 116); m.bezierCurveTo(101, 98, 99, 87, 95, 79); m.bezierCurveTo(78, 73, 52, 73, 38, 82); m.fill();
  for (const f of geo) {
    m.lineWidth = f.w; m.beginPath(); m.moveTo(f.bx, f.by); m.lineTo(f.bx + f.dx * f.len * .55, f.by + f.dy * f.len * .55); m.stroke();
    m.lineWidth = f.w * .86; m.beginPath(); m.moveTo(f.bx + f.dx * f.len * .4, f.by + f.dy * f.len * .4); m.lineTo(f.tx - f.dx * f.w * .4, f.ty - f.dy * f.w * .4); m.stroke();
  }
  // 2. where it pressed hardest: the heel, the knuckle pads, the fingertips (clipped to the hand)
  for (const [px, py, rr, a] of [[52, 126, 17, .5], [86, 122, 14, .42], [56, 86, 11, .34], [72, 84, 11, .38], [88, 88, 9, .3]]) { const g = h.createRadialGradient(px, py, 1, px, py, rr); g.addColorStop(0, ink(a)); g.addColorStop(1, ink(0)); h.fillStyle = g; h.beginPath(); h.arc(px, py, rr, 0, 7); h.fill(); }
  for (const f of geo) { const pl = f.segs[f.segs.length - 1], px = f.tx - f.dx * pl * .5, py = f.ty - f.dy * pl * .5, g = h.createRadialGradient(px, py, 1, px, py, f.w * .6); g.addColorStop(0, ink(.6)); g.addColorStop(1, ink(0)); h.fillStyle = g; h.beginPath(); h.arc(px, py, f.w * .6, 0, 7); h.fill(); }
  h.setTransform(1, 0, 0, 1, 0, 0); h.globalCompositeOperation = 'destination-in'; h.drawImage(mc, 0, 0);
  // 3. compose: a faint grease halo, the hand at one even opacity, the pressure on top
  x.save(); x.setTransform(1, 0, 0, 1, 0, 0);
  const halo = x.createRadialGradient(64, 96, 8, 64, 90, 76); halo.addColorStop(0, ink(.08)); halo.addColorStop(1, ink(0)); x.fillStyle = halo; x.fillRect(0, 0, W, H);
  x.globalAlpha = .3; x.drawImage(mc, 0, 0); x.globalAlpha = .5; x.drawImage(hc, 0, 0); x.restore();
  // 4. what the glass didn't take: the hollow of the palm, its creases, the finger joints and the ridges of each pad
  x.globalCompositeOperation = 'destination-out';
  { const g = x.createRadialGradient(70, 108, 2, 70, 108, 20); g.addColorStop(0, out(.35)); g.addColorStop(1, out(0)); x.fillStyle = g; x.beginPath(); x.arc(70, 108, 20, 0, 7); x.fill(); }
  x.strokeStyle = out(.4); x.lineWidth = 1; x.beginPath(); x.moveTo(41, 96); x.quadraticCurveTo(66, 91, 94, 99); x.moveTo(45, 110); x.quadraticCurveTo(60, 118, 63, 138); x.moveTo(52, 102); x.quadraticCurveTo(72, 104, 92, 112); x.stroke();
  for (const f of geo) {
    x.strokeStyle = out(.6); x.lineWidth = 1.3; x.lineCap = 'butt';
    let acc = 0; for (let k = 0; k < f.segs.length - 1; k++) { acc += f.segs[k]; const jx = f.bx + f.dx * acc, jy = f.by + f.dy * acc, px = -f.dy * f.w * .45, py = f.dx * f.w * .45; x.beginPath(); x.moveTo(jx - px, jy - py); x.lineTo(jx + px, jy + py); x.stroke(); }
    const pl = f.segs[f.segs.length - 1]; x.save(); x.translate(f.tx - f.dx * pl * .5, f.ty - f.dy * pl * .5); x.rotate(f.a); x.strokeStyle = out(.5); x.lineWidth = .7;
    for (let q = 1; q <= 4; q++) { x.beginPath(); x.ellipse(0, 1, f.w * .1 * q, pl * .12 * q, 0, Math.PI * 1.08, Math.PI * 1.92); x.stroke(); }
    x.restore();
  }
  for (let k = 0; k < 380; k++) { x.fillStyle = out(.25 + r() * .45); x.fillRect(r() * W, r() * H, 1, 1); }
  x.globalCompositeOperation = 'source-over';
  // 5. frost: fine crystals grown down into each finger from its tip
  const fr = (sx, sy, ang, l, d) => { if (d < 0 || l < 1.2) return; const ex = sx + Math.sin(ang) * l, ey = sy - Math.cos(ang) * l; x.strokeStyle = 'rgba(248,252,255,' + (.22 + d * .1) + ')'; x.lineWidth = d > 1 ? .9 : .5; x.lineCap = 'round'; x.beginPath(); x.moveTo(sx, sy); x.lineTo(ex, ey); x.stroke(); fr(ex, ey, ang + .8 + r() * .3, l * .45, d - 1); fr(ex, ey, ang - .8 - r() * .3, l * .45, d - 1); fr(ex, ey, ang + (r() - .5) * .25, l * .65, d - 1); };
  for (const f of geo) fr(f.tx - f.dx * 2, f.ty - f.dy * 2, f.a + Math.PI + (r() - .5) * .3, 6 + r() * 4, 3);
  // 6. a faint drag below the heel, as if the hand slid a little before it froze
  for (let k = 0; k < 4; k++) { const sx = 50 + k * 9 + r() * 3, gr = x.createLinearGradient(0, 138, 0, 156); gr.addColorStop(0, ink(.12)); gr.addColorStop(1, ink(0)); x.fillStyle = gr; x.fillRect(sx, 138, 3, 12 + r() * 8); }
  const t = J.canvasTex(c, false); t.userData = { canvas: c }; return t;
};
J.P_FRAMES = {
  crew: 'case', cam: 5, date: '09.05.2011', clock: [23, 10], amb: 'ship', place: 'Odyssey 9',
  cardT: [['Seven Frames', 'Yedi Kare'], ['Case O. · Commander', 'Case O. · Komutan'], ['9 May 2011 · 23:10 · Darren\'s cameras', '9 Mayıs 2011 · 23:10 · Darren\'ın kameraları']],
  helpT: ['Go to the console in the comms room and step through Darren\'s frames (D or E: next frame). Then go to the observation deck.', 'Haberleşme odasındaki konsola git ve Darren\'ın karelerine tek tek bak (D ya da E: sonraki kare). Sonra gözlem güvertesine git.'],
  bridge: ['9 May, 23:10. Darren hasn\'t slept. He wants me to see the rest of the film.', '9 Mayıs, 23:10. Darren uyumadı. Filmin geri kalanını görmemi istiyor.'],
  build(L) {
    LV.buildShip(L, { calm: true, sky: { jup: [-640, 40, 120, 190] } }); shipLight(L, .6);
    unlockAll(L); dim(L, .7);
    const at = (a, b) => L.at(a, b);
    if (J.makeIo) { const io = J.makeIo(52); io.position.set(at(24, 13)[0] + 60, -10, 230); L.root.add(io); }
    L.darren = LV.npc(L, 'darren', at(18, 8)[0], at(18, 8)[1] + .2, Math.PI, { look: true });
    // two hand prints on the outside of the south window (texture: J.handPrintTex)
    const handTex = J.handPrintTex;
    L.prints = [];
    for (const [dxp, dy, tilt, mir] of [[-.5, 0, .14, false], [.45, .1, -.1, true]]) {
      const m = new THREE.Mesh(new THREE.PlaneGeometry(.27, .34), J.M(mir ? 'handPrR' : 'handPrL', { basic: true, tex: handTex(mir, mir ? 17 : 11), op: .95, dw: false, po: true }));
      m.position.set(at(24, 16)[0] + dxp, 1.55 + dy, at(24, 16)[1] + CS / 2 + .1); m.rotation.set(0, Math.PI, tilt); m.visible = false; L.root.add(m); L.prints.push(m);
    }
  },
  stages: [
    async (L) => {
      LV.setPos(L.at(12, 5)[0], L.at(12, 5)[1], -Math.PI / 2);
      await radio(L, 'darren', 'Case. Comms room. You need to see the rest of the roll.', 'Case. Haberleşme odası. Rulonun geri kalanını görmen lazım.');
      const [x, z] = L.at(19, 8); await walkTo(L, 'Go to Darren in the comms room', 'Haberleşme odasındaki Darren\'a git', x, z, 2.2);
    },
    async (L) => {
      const [cx, cz] = L.at(19, 7);
      await use(L, cx, 1.2, cz - .3, 'Step through the frames', 'Karelere bak', { r: 2.6 });
      let f = 0, hold = 0;
      await RT.overlay((x, st) => {
        x.fillStyle = '#05050a'; x.fillRect(0, 0, 320, 240);
        const k = f / 6;
        if (f < 6) {
          x.fillStyle = '#c8a850'; x.beginPath(); x.arc(160, 330 + k * 120, 210, 0, 7); x.fill();
          x.fillStyle = 'rgba(200,210,255,.22)'; x.beginPath(); x.ellipse(196, 122 + k * 120, 46, 28, 0, Math.PI, 0); x.fill();
          const s = 1 + k * k * 18, fx = 211 - k * 60, fy = 118 - k * 30;
          x.fillStyle = '#0c0c0c'; x.fillRect(fx - s * .5, fy - s * 1.6, s, s * 3); x.beginPath(); x.arc(fx, fy - s * 2.1, s * .6, 0, 7); x.fill();
          if (f >= 4) { x.fillRect(fx - s * 1.6, fy - s * 2.4, s * .45, s * 1.8); x.fillRect(fx + s * 1.15, fy - s * 2.4, s * .45, s * 1.8); }
        } else {
          x.fillStyle = '#16161c'; x.fillRect(0, 0, 320, 240); x.strokeStyle = '#3a3a44'; x.lineWidth = 6; x.strokeRect(20, 20, 280, 200);
          x.fillStyle = '#060606'; x.beginPath(); x.ellipse(160, 150, 70, 90, 0, 0, 7); x.fill(); x.beginPath(); x.arc(160, 60, 40, 0, 7); x.fill();
          x.fillStyle = 'rgba(230,235,240,.5)'; for (const hx of [110, 210]) { x.beginPath(); x.ellipse(hx, 80, 14, 18, 0, 0, 7); x.fill(); }
        }
        for (let i = 0; i < 260; i++) { x.fillStyle = `rgba(255,255,255,${Math.random() * .07})`; x.fillRect(Math.random() * 320, Math.random() * 240, 1, 1); }
        RT.font(x, 9, '#e8e2d0'); x.fillText('CAM 2 · 09.05.2011 · ' + ['16:21:40', '16:58:02', '18:13:55', '19:40:31', '21:02:17', '22:30:48', '23:01:07'][f], 6, 6);
        x.fillText(T('FRAME', 'KARE') + ' ' + (f + 1) + '/7', 6, 18);
        RT.font(x, 9, '#9a948a'); x.fillText(T('D / E: next frame', 'D / E: sonraki kare'), 6, 226);
      }, (dt, st) => {
        hold += dt;
        if ((J.pressed.KeyD || J.pressed.KeyE || J.pressed.ArrowRight || hold > 2.2 || L.autoOn) && st.t > .3 && hold > .25) { hold = 0; if (f < 6) { f++; A.clip(.15); } else st.end(); }
      });
      await say(L, 'darren', 'Every frame, it\'s closer. The last one is from 23:01. Nine minutes ago.', 'Her karede daha yakın. Sonuncusu 23:01\'den. Dokuz dakika önce.');
      await say(L, 'case', 'Where was the camera pointing?', 'Kamera nereye bakıyordu?');
      await say(L, 'darren', 'At the observation deck window. From the inside.', 'Gözlem güvertesinin penceresine. İçeriden.');
    },
    async (L) => {
      for (const p of L.prints) p.visible = true;
      const [x, z] = L.at(24, 15); await walkTo(L, 'Go to the observation deck', 'Gözlem güvertesine git', x, z, 2.2);
      toast('Two hand prints on the south window, at head height. Frost has grown into the fingers.', 'Güney penceresinde, baş hizasında iki el izi. Parmakların içine kırağı dolmuş.', 4.5);
      await use(L, L.prints[0].position.x, 1.5, L.prints[0].position.z - .3, 'Wipe the glass', 'Camı sil', { r: 2.4 });
      A.nz(.6, .05, 3000, 1);
      toast('The prints don\'t smear. They are on the outside of the glass.', 'İzler dağılmıyor. Camın dış tarafındalar.', 4);
      await say(L, 'case', 'Nobody goes in here alone. Not until we\'re past Io.', 'Io\'yu geçene kadar buraya kimse yalnız girmiyor.');
      await L.wait(1);
    }
  ]
};

/* ---------------- tape 7 · the Red Spot becomes two chapters: the launch and the dive ---------------- */
if (J.P_SPOT && J.P_SPOT.stages.length > 3) {
  const SP = J.P_SPOT, dive = SP.stages[3];
  J.P_DIVE = Object.assign({}, SP, {
    cardT: [['The Dive', 'Dalış'], ['Case O. · probe pilot', 'Case O. · sonda pilotu'], ['3 August 2011 · 11:05 · D-3 enters the storm', '3 Ağustos 2011 · 11:05 · D-3 fırtınaya giriyor']],
    helpT: ['Take the probe camera at the comms room console. Keep the camera in the bright eye of the storm with A/D.', 'Haberleşme odasındaki konsoldan sonda kamerasını al. A/D ile kamerayı fırtınanın parlak gözünde tut.'],
    bridge: ['11:05. Ninety seconds of free fall. D-3 is talking to us.', '11:05. Doksan saniyelik serbest düşüş. D-3 bizimle konuşuyor.'],
    clock: [11, 5],
    stages: [async (L) => {
      const [x, z] = L.at(19, 8); LV.setPos(x, z + .6, 0);
      const m = L.crew && L.crew[0]; if (m) { m.x = L.at(18, 8)[0]; m.z = L.at(18, 8)[1] + .3; }
      await say(L, 'mateo', 'Signal\'s up. She\'s yours, Case. Keep her in the eye.', 'Sinyal geldi. Artık senin, Case. Onu gözün içinde tut.');
    }, dive]
  });
  SP.stages = SP.stages.slice(0, 3);
}

/* ---------------- tape 8 · chapter 2 · decontamination: the scanner counts three ---------------- */
J.P_DECON = {
  crew: 'case', cam: 8, date: '07.08.2011', clock: [16, 25], amb: 'ship', place: 'Odyssey 9',
  cardT: [['Decontamination', 'Dekontaminasyon'], ['Case O. · Commander', 'Case O. · Komutan'], ['7 August 2011 · 16:25 · the airlock', '7 Ağustos 2011 · 16:25 · hava kilidi']],
  helpT: ['Run the decontamination scan in the airlock. Then decide: open the inner door, or vent the airlock and scan again.', 'Hava kilidinde dekontaminasyon taramasını çalıştır. Sonra karar ver: iç kapıyı aç ya da hava kilidini boşaltıp tekrar tara.'],
  bridge: ['16:25. Back aboard. The airlock won\'t open the inner door before the scan.', '16:25. Gemiye döndük. Hava kilidi tarama bitmeden iç kapıyı açmıyor.'],
  build(L) {
    LV.buildShip(L, { calm: true, sky: { jup: [-560, -40, 260, 170] } }); shipLight(L);
    const at = (a, b) => L.at(a, b);
    L.mateo = LV.npc(L, 'mateo', at(25, 8)[0], at(25, 8)[1] - .4, Math.PI / 2, { helmet: true, look: true });
    L.scr = J.rtp.screen(L.root, .8, .55, 160, 110); L.scrAt = [at(23, 8)[0] - CS / 2 + .07, 1.6, at(23, 8)[1]];
    L.scr.m.position.set(...L.scrAt); L.scr.m.rotation.y = Math.PI / 2;
    L.count = (n, col) => L.scr.draw((x, w, h) => { x.fillStyle = '#081008'; x.fillRect(0, 0, w, h); RT.font(x, 12, '#9fffb0'); x.fillText(T('DECON · BIO TRACES', 'DEKON · BİYO İZ'), 6, 6); RT.font(x, 44, col || '#9fffb0'); x.fillText(n === null ? '--' : String(n), 62, 36); });
    L.count(null);
  },
  stages: [
    async (L) => {
      LV.setPos(L.at(25, 9)[0], L.at(25, 9)[1], Math.PI / 2);
      await use(L, L.scrAt[0] + .5, 1.4, L.scrAt[2], 'Run the scan (hold)', 'Taramayı çalıştır (basılı tut)', { hold: 1.5, r: 2.4 });
      for (let i = 0; i < 6; i++) { A.beep(900 + i * 120, .06); await L.wait(.25); }
      L.count(3, '#ffb040'); A.beep(500, .4);
      await radio(L, 'joe', 'Airlock, this is Joe. The scanner says three. Who\'s the third?', 'Hava kilidi, burası Joe. Tarayıcı üç diyor. Üçüncü kim?');
      await say(L, 'mateo', 'Two of us, Joe. Just the two of us.', 'İki kişiyiz Joe. Sadece ikimiz.');
      await radio(L, 'joe', 'It says three.', 'Üç diyor.');
    },
    async (L) => {
      const k = await choose(['The inner door:', 'İç kapı:'], [['Open it anyway', 'Yine de aç'], ['Vent the airlock and scan again', 'Hava kilidini boşalt, tekrar tara']]);
      RT.flag('ganyLet', k === 0);
      if (k === 0) {
        A.door(.6); await L.wait(1);
        await radio(L, 'joe', '...Now it says two. On both sides of the door.', '...Şimdi iki diyor. Kapının iki tarafında da.');
        L.count(2);
        toast('Behind you the airlock is empty. The scanner light stays amber for a long time.', 'Arkanda hava kilidi boş. Tarayıcının ışığı uzun süre turuncu kalıyor.', 4.5);
      } else {
        A.nz(2.5, .4, 500, 1, 0, 'lowpass'); P.shake = .6; await L.wait(2.5);
        for (let i = 0; i < 6; i++) { A.beep(900 + i * 120, .06); await L.wait(.25); }
        L.count(2);
        toast('Two. When Mateo turns around, there is a third glove print on the back of his suit, at shoulder height.', 'İki. Mateo arkasını dönünce kıyafetinin sırtında, omuz hizasında üçüncü bir eldiven izi var.', 5);
        await say(L, 'mateo', 'What? What is it?', 'Ne? Ne var?');
        await say(L, 'case', 'Nothing. Get changed.', 'Bir şey yok. Üstünü değiştir.');
      }
      await L.wait(1.5);
    }
  ]
};

/* ---------------- tape 9 · chapter 2 · breakfast ---------------- */
J.P_BREAKFAST = {
  crew: 'case', cam: 9, date: '11.08.2011', clock: [7, 30], amb: 'ship', place: 'Odyssey 9',
  cardT: [['Breakfast', 'Kahvaltı'], ['Case O. · Commander', 'Case O. · Komutan'], ['11 August 2011 · 07:30 · the galley', '11 Ağustos 2011 · 07:30 · mutfak']],
  helpT: ['Breakfast in the galley. Go to the table. Decide whether to ask Joe about the radio in front of everyone.', 'Mutfakta kahvaltı. Masaya git. Joe\'ya telsizi herkesin önünde sorup sormayacağına karar ver.'],
  bridge: ['07:30. Four hours of sleep. Joe is already at the table.', '07:30. Dört saat uyku. Joe çoktan masada.'],
  build(L) {
    LV.buildShip(L, { calm: true, sky: { jup: [-560, -40, 260, 170] } }); shipLight(L, 1.15);
    const at = (a, b) => L.at(a, b), [tx, tz] = at(13, 2);
    L.joe = LV.npc(L, 'joe', tx - .8, tz + .95, Math.PI, { mode: 'sit', y: -.26 });
    L.others = [LV.npc(L, 'forrest', ...at(11, 2), Math.PI / 2, { look: true }), LV.npc(L, 'darren', ...at(15, 2), -Math.PI / 2, { look: true }),
      LV.npc(L, 'mateo', at(11, 3)[0], at(11, 3)[1] + .4, Math.PI / 2, { look: true }), LV.npc(L, 'parappa', at(15, 3)[0], at(15, 3)[1] + .4, -Math.PI / 2, { look: true })];
    for (let i = 0; i < 5; i++) J.rtp.cup(L.root, i === 2 ? 0x6a8ac8 : 0xe8e4da, i === 2).position.set(tx - 1 + i * .5, .82, tz);
  },
  stages: [
    async (L) => {
      LV.setPos(L.at(13, 5)[0], L.at(13, 5)[1], 0);
      await say(L, 'forrest', 'Morning, Commander. The coffee\'s terrible. Have some.', 'Günaydın Komutan. Kahve berbat. Biraz al.');
      const [x, z] = L.at(13, 3); await walkTo(L, 'Go to the table', 'Masaya git', x + .6, z + .3, 1.6);
      await say(L, 'darren', 'Six keys over Joe\'s bunk now. Is that a hobby, Joe?', 'Joe\'nun ranzasının üstünde artık altı anahtar var. Hobi mi bu, Joe?');
      await say(L, 'joe', 'Souvenirs.', 'Hatıra.');
    },
    async (L) => {
      const k = await choose(['Joe and the radio:', 'Joe ve telsiz:'], [['Ask him in front of everyone', 'Herkesin önünde sor'], ['Say nothing', 'Bir şey deme']]);
      RT.flag('joeConfront', k === 0);
      if (k === 0) {
        await say(L, 'case', 'Joe was in the cargo hold at three this morning, talking on a handheld radio.', 'Joe bu sabah saat üçte kargo ambarındaydı, el telsiziyle konuşuyordu.');
        await L.wait(1);
        await say(L, 'joe', 'I was talking to my mother. You want to listen to that too?', 'Annemle konuşuyordum. Onu da mı dinlemek istiyorsun?');
        if (J.bond.heard('joe')) { await say(L, 'joe', 'I told you about her last night, Case. In the dark. I told you.', 'Dün gece sana onu anlattım, Case. Karanlıkta. Sana anlattım.'); J.bond.set('bf_joe', 'joe', -2); }
        await say(L, 'forrest', 'Give me the radio, Joe. Maintenance check.', 'Telsizi bana ver, Joe. Bakım kontrolü.');
        toast('Joe hands it over. The battery compartment is empty. The radio has no battery.', 'Joe telsizi uzatıyor. Pil yuvası boş. Telsizin pili yok.', 4.5);
        await say(L, 'mateo', 'Then what was he talking into?', 'O zaman neyin içine konuşuyordu?');
        await say(L, 'parappa', 'Let\'s just eat. Please.', 'Hadi yemeğimizi yiyelim. Lütfen.');
      } else {
        await L.wait(1);
        L.joe.look = true;
        await say(L, 'joe', 'Thanks, Case.', 'Sağ ol, Case.');
        if (J.bond.heard('joe')) { await say(L, 'joe', 'Soup\'s on me. When we\'re home.', 'Çorba benden. Eve dönünce.'); J.bond.set('bf_joe', 'joe', 1); }
        toast('Joe slides his mug across. Someone has drawn a key on it in marker. Seven teeth.', 'Joe kupasını sana doğru itiyor. Üstüne biri keçeli kalemle bir anahtar çizmiş. Yedi dişli.', 4.5);
      }
      await L.wait(1.5);
    }
  ]
};

/* ---------------- tape 11 · chapter 2 · the lights under the clouds ---------------- */
J.P_LIGHTS = {
  rt: true, crew: 'case', cam: 11, n: 0, amb: null, date: '26.08.2011', clock: [21, 40, 0],
  title: ['The Lights', 'Işıklar'], place: ['Odyssey 9 · the camera room', 'Odyssey 9 · kamera odası'],
  helpT: ['Watch the belly camera footage in the camera room. W/S zoom, A/D move. Zoom in on the rows of lights.', 'Kamera odasında alt kameranın görüntüsünü izle. W/S yaklaştır, A/D kaydır. Sıra sıra ışıklara yaklaş.'],
  bridge: ['21:40. Darren has been in the camera room since the dip. He hasn\'t eaten.', '21:40. Darren dalıştan beri kamera odasında. Bir şey yemedi.'],
  build(L) {
    RT.ship(L, {}); RT.exterior(L, 'jupiter');
    L.darren = RT.npc(L, 'darren', -9.2, 38.6, Math.PI, { look: true });
  },
  stages: [
    async (L) => {
      RT.setPos(-4, 31.25, Math.PI / 2);
      await RT.say(L, 'darren', 'Case. Camera room. You need to see what the belly camera saw.', 'Case. Kamera odası. Alt kameranın gördüğünü görmen lazım.', 'COMMON', 4);
      await walkTo(L, 'Go to the camera room', 'Kamera odasına git', -10.2, 36.8, 1.8);
      await use(L, -10.75, 1.5, 35.4, 'Watch the footage', 'Görüntüyü izle', { r: 2.2 });
    },
    async (L) => {
      let zoom = 1, pan = -.6, found = 0;
      const tx = .45;
      await RT.overlay((x, st) => {
        x.fillStyle = '#0c0806'; x.fillRect(0, 0, 320, 240);
        const sc = zoom, ox = 160 - (pan * 160) * sc;
        // clouds
        for (let i = 0; i < 16; i++) { x.fillStyle = `rgba(90,60,40,${.25 + (i % 3) * .08})`; x.beginPath(); x.ellipse(ox + ((i * 53) % 320 - 160) * sc, 120 + ((i * 37) % 200 - 100) * .6, 70 * sc, 9 * sc, 0, 0, 7); x.fill(); }
        // the rows of lights: at high zoom they are windows in one long dark hull
        const lx = ox + (tx * 160) * sc;
        if (sc > 2.2) { x.fillStyle = `rgba(20,16,14,${Math.min(1, (sc - 2.2) / 1.2)})`; x.fillRect(lx - 120 * sc, 100, 240 * sc, 46); }
        for (let r = 0; r < 3; r++) for (let i = 0; i < 26; i++) { const px = lx + (i - 13) * 9 * sc, py = 110 + r * 12; if (px < -10 || px > 330) continue; const off = found > 0 && i < found * 2 && r === 1; x.fillStyle = off ? '#140e0a' : `rgba(255,${210 - r * 20},140,${.6 + Math.sin(st.t * 3 + i) * .2})`; x.fillRect(px, py, Math.max(1, 1.5 * sc), Math.max(1, 1.2 * sc)); }
        for (let i = 0; i < 400; i++) { x.fillStyle = `rgba(255,255,255,${Math.random() * .06})`; x.fillRect(Math.random() * 320, Math.random() * 240, 1, 1); }
        RT.font(x, 9, '#e8e2d0'); x.fillText('BELLY CAM · 26.08.2011 19:04:51 · ZOOM x' + zoom.toFixed(1), 6, 6);
        RT.font(x, 9, '#9a948a'); x.fillText(T('W/S: zoom · A/D: move · zoom in on the lights', 'W/S: yaklaştır · A/D: kaydır · ışıklara yaklaş'), 6, 226);
      }, (dt, st) => {
        if (J.keys.KeyW || J.keys.ArrowUp) zoom = Math.min(5, zoom + dt * 1.6); if (J.keys.KeyS || J.keys.ArrowDown) zoom = Math.max(1, zoom - dt * 1.6);
        if (J.keys.KeyA || J.keys.ArrowLeft) pan -= dt * .8 / zoom; if (J.keys.KeyD || J.keys.ArrowRight) pan += dt * .8 / zoom;
        if (J.set.diff === 'easy' || L.autoOn) pan += (tx - pan) * dt * (L.autoOn ? 4 : .6);
        if (L.autoOn) zoom = Math.min(5, zoom + dt * 3);
        if (zoom > 3.6 && Math.abs(pan - tx) < .18) { st.f = (st.f || 0) + dt; if (st.f > .9 && found < 7) { st.f = 0; found++; A.tone(70, .3, 'sine', .2, 0, 50, .002); } }
        if (found >= 7) { st.e = (st.e || 0) + dt; if (st.e > 1.5) st.end(); }
      });
      await RT.say(L, 'darren', 'Those aren\'t lights. They\'re windows. One hull, under the clouds. Longer than Florida.', 'Onlar ışık değil. Pencere. Bulutların altında tek bir gövde. Florida\'dan uzun.', 'ROOM', 5);
      await RT.say(L, 'darren', 'And while I watched, seven of them went dark.', 'Ben izlerken yedi tanesi söndü.', 'ROOM', 3.5);
      await RT.say(L, 'joe', 'Delete it, Darren. Houston will think we\'ve lost our minds.', 'Sil onu, Darren. Houston aklımızı kaçırdığımızı düşünecek.', 'COMMON', 4);
      await RT.say(L, 'case', 'No. Copy it. Two copies. One goes in my locker.', 'Hayır. Kopyala. İki kopya. Biri benim dolabıma.', 'ROOM', 3.5);
      await L.wait(1);
    }
  ]
};

/* ---------------- tape 14 · chapter 2 · the lander, flying back with Joe ---------------- */
J.P_LANDER = {
  rt: true, crew: 'case', cam: 14, n: 0, amb: null, date: '29.08.2011', clock: [4, 30, 0],
  title: ['The Lander', 'İniş Aracı'], place: ['Lander L-1 · Europa to the Odyssey', 'İniş aracı L-1 · Europa\'dan Odyssey\'ye'],
  helpT: ['Fly the lander up to the Odyssey and dock: keep the marker in the green box with A/D and W/S. Then decide what to do about Joe.', 'İniş aracını Odyssey\'ye uçur ve kenetlen: A/D ve W/S ile işareti yeşil kutuda tut. Sonra Joe hakkında ne yapacağına karar ver.'],
  bridge: ['04:30. The lander lifts off. Joe hasn\'t said a word since the shaft.', '04:30. İniş aracı kalkıyor. Joe kuyudan beri tek kelime etmedi.'],
  build(L) {
    RT.env({ fog: null, hemi: [0x56607a, 0x101010, .7], sun: [0xfff0e0, .8, [60, 30, -40]] });
    RT.stars(L, 1400);
    RT.room(L, -1.5, -1.4, 1.5, 1.6, 2.1, { win: { side: 'n', a: .3, b: 2.7, y0: .85, y1: 1.8 } });
    L.light(0, 1.9, .3, 0xffe2c0, 1.2, 5, { always: true });
    J.wbox(2.8, .8, .5, 'panel', 0, .4, -1.15, L.root); J.addCol(-1.4, -1.4, 1.4, -.9, -1, .8);
    for (const x of [-.6, .6]) { J.box(.6, .45, .6, J.col(0x2a2c30), x, .25, .4, L.root); J.box(.6, .8, .12, J.col(0x2a2c30), x, .8, .74, L.root); }
    L.joe = RT.npc(L, 'joe', -.6, .45, Math.PI, { mode: 'sit', y: -.26, dress: 'suit', helmet: true, visorUp: true });
    const eu = J.makeEuropa(170); eu.position.set(0, -186, -160); L.root.add(eu); L.eu = eu;
    const j = J.makeJupiter(160); j.position.set(-160, 60, -520); L.root.add(j);
    L.ship = J.makeShip(); L.ship.position.set(8, 4, -150); L.ship.rotation.set(.2, .5, 0); L.root.add(L.ship);
    L.st = J.makeStation(); L.st.scale.setScalar(.6); L.st.position.set(-6, 2, -165); L.root.add(L.st);
    L.light(0, 20, -120, 0xfff0e0, 2.2, 90, { always: true });
    L.noJump = true; L.bounds = [-1.2, -1.1, 1.2, 1.3];
  },
  resume() { if (!P.seat) RT.seat(.6, 0, .45, 0, .9, 1.15); },
  stages: [
    async (L) => {
      RT.seat(.6, 0, .45, 0, .9, 1.15);
      A.nz(3, .3, 300, 1, 0, 'lowpass'); P.shake = .4;
      for (let i = 0; i < 120; i++) { L.eu.position.y -= .25; await L.wait(1 / 60); }
      toast('Europa\'s ice drops away under the window. Up ahead, the Odyssey and the station.', 'Europa\'nın buzu pencerenin altında geride kalıyor. İleride Odyssey ve istasyon.', 4.5);
      await RT.say(L, 'joe', 'You fly. My hands are shaking.', 'Sen uçur. Ellerim titriyor.', 'ROOM', 3);
    },
    async (L) => {
      const s0 = L.ship.position.clone();
      await J.steer(L, { secs: 10, turb: 1, shake: .25, title: ['LANDER L-1 · DOCKING', 'İNİŞ ARACI L-1 · KENETLENME'], onFrame: (k) => {
        L.ship.position.set(s0.x * (1 - k * .8), s0.y * (1 - k * .6), s0.z + k * 125); L.st.position.z = -165 + k * 125;
      } });
      A.thud(.7); P.shake = .7; A.clip(.4);
      toast('Docking latches closed.', 'Kenetlenme mandalları kapandı.', 2.5);
    },
    async (L) => {
      await RT.say(L, 'joe', 'About the key. About the shaft. We don\'t tell Forrest. Not yet.', 'Anahtar hakkında. Kuyu hakkında. Forrest\'a söylemiyoruz. Henüz değil.', 'ROOM', 4);
      const k = await choose(['Joe\'s secret:', 'Joe\'nun sırrı:'], [['I\'m telling Forrest in the morning', 'Sabah Forrest\'a söylüyorum'], ['It stays between us', 'Aramızda kalacak']]);
      RT.flag('drillSecret', k === 1);
      if (k === 0) { await RT.say(L, 'joe', 'Then tell him. By the morning it won\'t matter.', 'O zaman söyle. Sabaha önemi kalmayacak.', 'ROOM', 3.5); }
      else { await RT.say(L, 'joe', 'Thank you, Case. You\'ll see. They keep their promises.', 'Sağ ol, Case. Göreceksin. Sözlerini tutuyorlar.', 'ROOM', 4); await RT.say(L, 'case', 'Who\'s they, Joe?', 'Kim onlar, Joe?', 'ROOM', 2.5); toast('Joe doesn\'t answer. He is counting something on his fingers.', 'Joe cevap vermiyor. Parmaklarıyla bir şey sayıyor.', 4); }
      RT.unseat(.6, -.2, 0);
      await fadeCard('05:02', 'Back on the Odyssey', 'Odyssey\'ye dönüş', ['Nobody sleeps.', 'Kimse uyumuyor.']);
    }
  ]
};

/* ---------------- tape 19 · chapter 2 · the gate: say nothing, or tell them ---------------- */
const pressBuild = (L) => {
  LV.env({ fog: [0x9aa8b8, 40, 220], hemi: [0xd0d8e4, 0x4a4a40, 1.5], sun: [0xfff4e0, 1.0, [40, 60, 30]] });
  LV.ground(L, 'concrete', -120, -120, 120, 120, 0, 24, 6);
  J.box(240, .02, 6, J.col(0x2a2a2c), 0, .01, -6, L.root);
  // the fence, the gate booth, the barrier
  for (let x = -60; x <= 60; x += 3) { if (Math.abs(x) < 4) continue; J.box(.08, 2.4, .08, J.col(0x888888), x, 1.2, 0, L.root); }
  for (const y of [.6, 1.4, 2.3]) for (const s of [-1, 1]) J.box(56, .04, .04, J.col(0x888888), s * 32, y, 0, L.root);
  J.addCol(-62, -.2, -3.5, .2, -1, 3); J.addCol(3.5, -.2, 62, .2, -1, 3);
  J.wbox(3, 2.4, 2.4, 'white', 5.6, 1.2, 1.6, L.root); J.addCol(4.1, .4, 7.1, 2.8, -1, 3);
  J.box(3.4, .15, 2.8, J.col(0x3a3e42), 5.6, 2.48, 1.6, L.root);
  for (const z of [.38, 2.82]) J.box(2, .9, .04, J.M('boothGl', { basic: true, color: 0x1a2430, op: .55, dw: false }), 5.6, 1.5, z + (z < 1 ? -.02 : .02), L.root);
  J.box(.04, .9, 1.6, J.M('boothGl', { basic: true, color: 0x1a2430, op: .55, dw: false }), 4.08, 1.5, 1.6, L.root);
  L.light(5.6, 2.2, 1.6, 0xfff0d0, .8, 6, { always: true });
  RT.label(L, ['JOHNSON SPACE CENTER'], 5.6, 2.3, .38, Math.PI, 2.6, .3, { tw: 220, th: 24, bg: '#2d4f9e', fg: '#fff', size: 14 });
  J.box(.5, 1.0, .5, J.col(0x3a3e42), 3.7, .5, -.2, L.root); const arm = new THREE.Group(); arm.position.set(3.7, 1.05, -.2); arm.rotation.z = .9; L.root.add(arm); J.box(6.4, .12, .12, J.M('barr', { tex: 'hazard' }), -3.2, 0, 0, arm); J.box(.6, .3, .3, J.col(0x2a2c30), .3, 0, 0, arm);
  // the car and the crowd
  { const car = new THREE.Group(); car.position.set(-5, 0, -9); L.root.add(car); const paint = J.col(0x16181c, { spec: 0x9aa0b0, shin: 60 }), glass = J.col(0x1e2a36, { spec: 0xbfd0ff, shin: 90 });
    J.box(1.9, .55, 4.6, paint, 0, .6, 0, car); J.box(1.75, .5, 2.4, paint, 0, 1.12, -.2, car); J.box(1.78, .4, 2.0, glass, 0, 1.13, -.2, car); J.box(1.92, .12, .12, J.col(0x8a8e92), 0, .42, 2.32, car); J.box(1.92, .12, .12, J.col(0x8a8e92), 0, .42, -2.32, car);
    for (const sx of [-1, 1]) for (const sz of [-1, 1]) { const w = J.cyl(.36, .36, .26, 12, J.col(0x0c0c0c), sx * .92, .36, sz * 1.45, car); w.rotation.z = Math.PI / 2; }
    for (const sx of [-1, 1]) { J.box(.3, .12, .04, J.M('carHL', { basic: true, color: 0xfff4d8 }), sx * .65, .66, 2.31, car); J.box(.3, .1, .04, J.M('carTL', { basic: true, color: 0xc01810 }), sx * .7, .7, -2.31, car); } }
  J.addCol(-6, -11.3, -4, -6.7, -1, 2);
  L.crowd = [];
  const ids = ['ctl', 'ctl2', 'chief', 'soldier', 'ctl', 'ctl2', 'chief'];
  ids.forEach((id, i) => { const x = -4.5 + i * 1.5, z = -3.6 - (i % 2) * 1.2; const n = LV.npc(L, id, x, z, 0, { look: true, ghost: true }); L.crowd.push(n); const mic = J.box(.06, .06, .3, J.col(0x1a1a1a), 0, 0, 0, L.root); L.every(() => mic.position.set(n.x + .25, 1.45, n.z + .3)); });
  for (const n of L.crowd.slice(0, 3)) { const cam = J.box(.25, .25, .45, J.col(0x2a2a2a), 0, 0, 0, L.root); L.every(() => cam.position.set(n.x - .25, 1.85, n.z + .1)); }
  L.flashes = false; L.every(() => { if (L.flashes && Math.random() < .08) { J.post.uGl.value = .25; A.tone(3000, .02, 'square', .02); setTimeout(() => { J.post.uGl.value = 0; }, 50); } });
};
const shout = async (L) => {
  L.flashes = true;
  for (const [en, tr] of [['Commander! Where is the rest of the crew?', 'Komutanım! Mürettebatın geri kalanı nerede?'], ['Is it true the station lost pressure?', 'İstasyonun basınç kaybettiği doğru mu?'], ['What happened at 07:30?', '07:30\'da ne oldu?'], ['What is Kies?', 'Kies nedir?']]) { J.ui.say(T('Reporter', 'Muhabir'), T(en, tr), 1.8, 'NEAR'); await L.wait(1.5); }
};
J.P_PRESS = {
  crew: 'case', cam: 19, date: '03.03.2012', clock: [11, 15], amb: null, place: 'Houston',
  cardT: [['The Gate', 'Kapı'], ['Case O.', 'Case O.'], ['3 March 2012 · the main gate, Johnson Space Center', '3 Mart 2012 · Johnson Uzay Merkezi ana kapısı']],
  helpT: ['Walk out of the gate. The press is waiting. Say nothing, or tell them everything.', 'Kapıdan çık. Basın bekliyor. Hiçbir şey söyleme ya da her şeyi anlat.'],
  bridge: ['3 March 2012. They are letting me go. The press found out which gate.', '3 Mart 2012. Beni bırakıyorlar. Basın hangi kapıdan çıkacağımı öğrenmiş.'],
  skipIf: () => (RT.f('ending') || J.endingOf()) === 'NOBODY',
  build(L) { pressBuild(L); L.nick = RT.npc(L, 'nick', 1.4, 8.2, Math.PI, { dress: 'cardigan' }); },
  stages: [
    async (L) => {
      LV.setPos(0, 9, 0);
      await say(L, 'nick', 'There are forty cameras out there. You don\'t have to say anything. The car is on the left.', 'Dışarıda kırk kamera var. Hiçbir şey söylemek zorunda değilsin. Araba solda.');
      L.nick.go(1.4, 1.4, 1.2);
      await walkTo(L, 'Walk out of the gate', 'Kapıdan çık', 0, -.8, 1.6);
      await shout(L);
    },
    async (L) => {
      const k = await choose(['The press:', 'Basın:'], [['No comment', 'Yorum yok'], ['Tell them everything', 'Her şeyi anlat']]);
      const truth = k === 1; RT.flag('pressTruth', truth); L.flashes = false;
      if (truth) {
        await say(L, 'case', 'Six of us went. Something was waiting at Europa. It knocks seven times. It learned our voices.', 'Altı kişi gittik. Europa\'da bir şey bekliyordu. Yedi kez vurur. Seslerimizi öğrendi.');
        await say(L, 'case', 'One of us made a deal with it. And the rescue rocket didn\'t fail by accident.', 'İçimizden biri onunla anlaştı. Kurtarma roketi de kazayla patlamadı.');
        await say(L, 'nick', 'Case...', 'Case...');
        toast('The next morning every channel runs the same headline: ASTRONAUT BREAKS DOWN AT THE GATE.', 'Ertesi sabah bütün kanallar aynı başlığı veriyor: ASTRONOT KAPIDA ÇÖKTÜ.', 5);
        const e = RT.f('ending') || J.endingOf(); if (e === 'ALONE') RT.flag('ending', 'WITNESS');
      } else {
        await say(L, 'case', 'No comment.', 'Yorum yok.');
        toast('Case gets into the car. He never says another word about Jupiter in public.', 'Case arabaya biniyor. Jüpiter hakkında bir daha kimsenin önünde tek kelime etmiyor.', 4.5);
      }
      await walkTo(L, 'Get into the car', 'Arabaya bin', -3.4, -8.2, 1.8);
      A.door(.5); await J.ui.fade(1, .8);
    }
  ]
};
J.P_PRESSN = Object.assign({}, J.P_PRESS, {
  crew: 'nick',
  cardT: [['The Gate', 'Kapı'], ['Nick Stewart · flight director', 'Nick Stewart · uçuş direktörü'], ['3 March 2012 · the main gate, Johnson Space Center', '3 Mart 2012 · Johnson Uzay Merkezi ana kapısı']],
  helpT: ['Walk out of the gate. The press wants the flight director. Say nothing, or tell them everything.', 'Kapıdan çık. Basın uçuş direktörünü istiyor. Hiçbir şey söyleme ya da her şeyi anlat.'],
  bridge: ['3 March 2012. Nobody came back. So the cameras want me.', '3 Mart 2012. Kimse geri dönmedi. O yüzden kameralar beni istiyor.'],
  skipIf: () => (RT.f('ending') || J.endingOf()) !== 'NOBODY',
  build(L) { pressBuild(L); },
  stages: [
    async (L) => {
      LV.setPos(0, 9, 0);
      toast('Johnson Space Center, the main gate. Forty cameras.', 'Johnson Uzay Merkezi, ana kapı. Kırk kamera.', 3.5);
      await walkTo(L, 'Walk out of the gate', 'Kapıdan çık', 0, -.8, 1.6);
      await shout(L);
    },
    async (L) => {
      const k = await choose(['The press:', 'Basın:'], [['NASA will issue a statement', 'NASA bir açıklama yapacak'], ['Tell them everything', 'Her şeyi anlat']]);
      const truth = k === 1; RT.flag('pressTruth', truth); L.flashes = false;
      if (truth) {
        await say(L, 'nick', 'Six people went to Jupiter. None of them came back. The station did not lose pressure. We sent them there, and we knew something was waiting.', 'Jüpiter\'e altı kişi gitti. Hiçbiri dönmedi. İstasyon basınç kaybetmedi. Onları oraya biz gönderdik ve orada bir şeyin beklediğini biliyorduk.');
        toast('Nick Stewart is dismissed from NASA the same afternoon.', 'Nick Stewart aynı öğleden sonra NASA\'dan çıkarılıyor.', 4);
      } else {
        await say(L, 'nick', 'NASA will issue a statement. That\'s all.', 'NASA bir açıklama yapacak. Bu kadar.');
        toast('He goes back inside. Behind the glass door he stands for a long time and doesn\'t move.', 'İçeri geri giriyor. Cam kapının arkasında uzun süre kıpırdamadan duruyor.', 4.5);
      }
      await J.ui.fade(1, .8);
    }
  ]
});
})();
