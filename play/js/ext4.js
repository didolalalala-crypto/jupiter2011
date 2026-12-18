'use strict';
/* The Jupiter route · tapes 13–16 · 28–29 August 2011.
   After Callisto (end of tape 12) Case chooses: Europa as planned (the station route, tapes 17–24, everyone dies at the station
   at 07:30), or back down to the hull under Jupiter's clouds that Darren's belly camera saw on 26 August (this route).
   On Jupiter: follow the lights down and Mateo falls (jDeep); knock back seven times and Darren and Forrest walk into the light
   (jAnswer); Joe always stays in the hull. The survivors reach the empty Europa station, where some of them die.
   Eight endings, from jDeep, jAnswer and the last decision (jFinal: LOCK / LEAVE / STAY). */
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
const fadeCard = async (k, en, tr, sub) => { await J.ui.fade(1, .5); await J.ui.card(k, T(en, tr), sub ? T(...sub) : '', '', J.auto ? .2 : 2.6); await J.ui.fade(0, .6); };
const choose = (title, opts) => G.choose(T(...title), opts.map(o => T(...o)));
const inspect = async (L, list, en, tr) => {
  const n = () => list.filter(s => s.done).length, lab = () => T(en, tr) + ' (' + n() + '/' + list.length + ')';
  L.obj(lab(), () => { const s = list.find(q => !q.done); return s ? [s.x, s.y, s.z] : null; });
  await new Promise(res => { for (const s of list) L.interact(s.x, s.y, s.z, () => T(...s.label), async () => { if (s.busy) return; s.busy = true; if (s.fn) await s.fn(); s.done = true; J.ui.obj(lab()); if (n() >= list.length) res(); }, { once: true, r: 2.3, hold: s.hold || 0 }); });
  L.obj('', null);
};
const dead = (id) => !!RT.f('dead_' + id);
const kill = (id, where) => RT.flag('dead_' + id, where);
const CREW5 = ['forrest', 'darren', 'joe', 'mateo', 'parappa'];

/* ---------------- endings ---------------- */
Object.assign(J.ENDINGS, {
  KEY: ['The Key', 'Anahtar'], NORETURN: ['No Return', 'Dönüş Yok'], FORTYONE: ['Forty-One', 'Kırk Bir'], NEWCREW: ['The New Crew', 'Yeni Mürettebat'],
  STATION: ['The Station', 'İstasyon'], CLOUDS: ['Beneath the Clouds', 'Bulutların Altında'], SEVENBACK: ['Seven Came Back', 'Yedi Döndü'], SILENT: ['The Silent Tape', 'Sessiz Kayıt']
});
J.ending2 = () => {
  const D = RT.f('jDeep') === true, An = RT.f('jAnswer') === true, F = RT.f('jFinal') || 'LEAVE';
  if (F === 'LOCK') return An ? 'NORETURN' : 'KEY';
  if (F === 'STAY') return An ? 'FORTYONE' : (D ? 'NEWCREW' : 'STATION');
  return An ? 'CLOUDS' : (D ? 'SEVENBACK' : 'SILENT');
};
J.route = () => RT.f('route') || 'S';

/* ---------------- the branch, at the end of the Callisto cave (tape 12) ---------------- */
if (J.P_CAVE && !J.P_CAVE.branchAdded) {
  J.P_CAVE.branchAdded = true;
  J.P_CAVE.stages.push(async (L) => {
    await J.ui.fade(1, .6); await J.ui.card('', T('Back on the Odyssey', 'Odyssey\'ye dönüş'), T('28 August 2011 · 20:40', '28 Ağustos 2011 · 20:40'), '', J.auto ? .2 : 2.2);
    await J.ui.fade(0, .5);
    await radio(L, 'forrest', 'Europa station expects us at 21:47. Two hundred and thirty-eight people and nobody answering the radio.', 'Europa İstasyonu bizi 21:47\'de bekliyor. İki yüz otuz sekiz kişi ve telsize cevap veren yok.');
    await radio(L, 'darren', 'Two days ago my camera saw windows under Jupiter\'s clouds. We\'re over the same spot again tonight. One pass. Then it\'s gone for a month.', 'İki gün önce kameram Jüpiter\'in bulutlarının altında pencereler gördü. Bu gece yine aynı noktanın üstündeyiz. Tek geçiş. Sonra bir ay yok.');
    await radio(L, 'joe', 'Go down, Case. Whatever is down there has been waiting a long time.', 'İn, Case. Aşağıdaki her neyse çok uzun zamandır bekliyor.');
    const k = await choose(['Where does Odyssey 9 go tonight?', 'Odyssey 9 bu gece nereye gidiyor?'], [['Europa station, as planned', 'Plandaki gibi Europa İstasyonu'], ['Down into Jupiter, to the hull', 'Jüpiter\'in içine, gövdeye']]);
    RT.flag('route', k === 1 ? 'J' : 'S');
    if (k === 1) await radio(L, 'forrest', 'Then Europa waits a day. Lander checks in one hour.', 'O zaman Europa bir gün bekler. Bir saate iniş aracı kontrolleri.');
    else await radio(L, 'forrest', 'Europa it is. Docking at 21:47.', 'Europa o zaman. 21:47\'de kenetleniyoruz.');
    await L.wait(.5);
  });
}

/* ---------------- shared pictures ---------------- */
const hullFrame = (x, st) => {
  x.fillStyle = '#0c0806'; x.fillRect(0, 0, 320, 240);
  for (let i = 0; i < 14; i++) { x.fillStyle = `rgba(90,60,40,${.25 + (i % 3) * .08})`; x.beginPath(); x.ellipse(((i * 53) % 320), 120 + ((i * 37) % 200 - 100) * .6, 70, 9, 0, 0, 7); x.fill(); }
  x.fillStyle = 'rgba(20,16,14,.95)'; x.fillRect(0, 98, 320, 50);
  for (let r = 0; r < 3; r++) for (let i = 0; i < 30; i++) { x.fillStyle = `rgba(255,${210 - r * 20},140,${.6 + Math.sin(st.t * 3 + i) * .2})`; x.fillRect(6 + i * 10.5, 106 + r * 12, 2, 2); }
  RT.font(x, 9, '#e8e2d0'); x.fillText('ODYSSEY 9 · BELLY CAM · 26.08.2011 19:04:51', 6, 6);
};
const cloudTex = () => {
  if (J._tex.jcloud) return J._tex.jcloud;
  const c = document.createElement('canvas'); c.width = c.height = 512; const x = c.getContext('2d'), r = J.seed(2027);
  for (let i = 0; i < 260; i++) {
    const cx = r() * 512, cy = r() * 512, w = 30 + r() * 120, h = 8 + r() * 30, col = [[214, 176, 132], [190, 140, 96], [232, 206, 170], [160, 110, 76]][i % 4];
    for (const [ox, oy] of [[0, 0], [512, 0], [-512, 0], [0, 512], [0, -512]]) { const g = x.createRadialGradient(0, 0, 1, 0, 0, w); g.addColorStop(0, `rgba(${col[0]},${col[1]},${col[2]},${.35 + r() * .3})`); g.addColorStop(1, 'rgba(0,0,0,0)'); x.fillStyle = g; x.save(); x.translate(cx + ox, cy + oy); x.scale(1, h / w); x.beginPath(); x.arc(0, 0, w, 0, 7); x.fill(); x.restore(); }
  }
  const t = J.smoothTex(c); t.wrapS = t.wrapT = THREE.RepeatWrapping; return (J._tex.jcloud = t);
};
// fade a cloud plane out towards its rim so no straight edge or corner ever shows
const softEdge = (mat) => {
  mat.onBeforeCompile = (sh) => {
    sh.vertexShader = 'varying vec2 vEdge;\n' + sh.vertexShader.replace('#include <begin_vertex>', '#include <begin_vertex>\nvEdge = uv * 2.0 - 1.0;');
    sh.fragmentShader = 'varying vec2 vEdge;\n' + sh.fragmentShader.replace('#include <alphamap_fragment>', '#include <alphamap_fragment>\ndiffuseColor.a *= 1.0 - smoothstep(.35, 1.0, length(vEdge));');
  };
  mat.customProgramCacheKey = () => 'softEdge'; return mat;
};
const jupiterAir = (L, o = {}) => {
  LV.env({ fog: [0x5c3e28, o.near || 30, o.far || 230], hemi: [0xe0b888, 0x3a2414, 1.25], sun: [0xffd8a0, .7, [40, 80, 20]] });
  L.clouds = [];
  for (const [y, s, op, sp] of [[-14, 900, .85, .004], [-34, 1200, .9, .0025], [-70, 1600, 1, .0015], [60, 1400, .55, .002]]) {
    const t = cloudTex().clone(); t.needsUpdate = true; t.repeat.set(s / 160, s / 160);
    const m = new THREE.Mesh(new THREE.PlaneGeometry(s, s), softEdge(new THREE.MeshBasicMaterial({ map: t, transparent: true, opacity: op, depthWrite: false, side: THREE.DoubleSide })));
    m.rotation.x = -Math.PI / 2; m.position.set(0, y, -40); L.root.add(m); L.clouds.push({ m, t, sp });
  }
  const hz = new THREE.Mesh(new THREE.PlaneGeometry(3000, 3000), new THREE.MeshBasicMaterial({ color: 0x3a2212, fog: false })); hz.rotation.x = -Math.PI / 2; hz.position.y = -120; L.root.add(hz);
  L.bolt = L.light(120, 40, -260, 0xfff0e0, 0, 400, { always: true });
  let nextBolt = 4 + Math.random() * 5;
  L.every((dt) => {
    for (const c of L.clouds) { c.t.offset.x += dt * c.sp; c.t.offset.y += dt * c.sp * .3; }
    nextBolt -= dt;
    if (nextBolt <= 0) { nextBolt = 5 + Math.random() * 8; L.bolt.x = (Math.random() - .5) * 500; L.bolt.z = -100 - Math.random() * 300; L.bolt.i = 6; J.post.uGl.value = .18; setTimeout(() => { if (G.L === L) { L.bolt.i = 0; J.post.uGl.value = 0; } }, 90); setTimeout(() => { if (G.L === L) A.boom(.35); }, 900 + Math.random() * 1200); }
  });
};
const windowTex = () => {
  if (J._tex.hullwin) return J._tex.hullwin;
  const c = document.createElement('canvas'); c.width = c.height = 256; const x = c.getContext('2d'), r = J.seed(41);
  x.fillStyle = '#1a1612'; x.fillRect(0, 0, 256, 256);
  x.fillStyle = '#262019'; for (let y = 0; y < 256; y += 32) x.fillRect(0, y, 256, 2);
  for (let row = 0; row < 8; row++) for (let i = 0; i < 16; i++) { const on = r() < .7; x.fillStyle = on ? `rgb(${230 + r() * 25 | 0},${170 + r() * 40 | 0},${100 + r() * 30 | 0})` : '#0c0a08'; x.fillRect(i * 16 + 5, row * 32 + 12, 6, 8); }
  return (J._tex.hullwin = J.canvasTex(c));
};
// a small lander cabin, shared by the descent and the climb out
const landerCabin = (L, seated) => {
  RT.room(L, -1.6, -1.4, 1.6, 1.8, 2.2, { win: { side: 'n', a: .3, b: 2.9, y0: .85, y1: 1.85 } });
  L.light(0, 1.9, .3, 0xffe2c0, 1.2, 5, { always: true });
  J.wbox(3, .8, .5, 'panel', 0, .4, -1.15, L.root); J.addCol(-1.5, -1.4, 1.5, -.9, -1, .8);
  for (const [x, z] of [[-.65, .45], [.65, .45], [-1.1, 1.45], [1.1, 1.45]]) { J.box(.6, .45, .6, J.col(0x2a2c30), x, .25, z, L.root); J.box(.6, .8, .12, J.col(0x2a2c30), x, .8, z + .34, L.root); }
  for (const [id, x, z] of seated) LV.npc(L, id, x, z, Math.PI, { mode: 'sit', y: -.26, helmet: true });
  { const c = document.createElement('canvas'); c.width = 8; c.height = 256; const x = c.getContext('2d'), g = x.createLinearGradient(0, 0, 0, 256); g.addColorStop(0, '#e8c898'); g.addColorStop(.45, '#b08058'); g.addColorStop(.75, '#5a3a22'); g.addColorStop(1, '#22140a'); x.fillStyle = g; x.fillRect(0, 0, 8, 256);
    const sky = new THREE.Mesh(new THREE.PlaneGeometry(900, 500), new THREE.MeshBasicMaterial({ map: J.smoothTex(c), fog: false, depthWrite: false })); sky.position.set(0, 0, -300); L.root.add(sky); }
  L.puffs = []; const pm = softEdge(new THREE.MeshBasicMaterial({ map: cloudTex(), transparent: true, opacity: .8, depthWrite: false, fog: false, side: THREE.DoubleSide }));
  for (let i = 0; i < 26; i++) { const s = 8 + Math.random() * 22, m = new THREE.Mesh(new THREE.PlaneGeometry(s * 2.2, s), pm); m.position.set((Math.random() - .5) * 120, -40 + Math.random() * 80, -18 - Math.random() * 90); L.root.add(m); L.puffs.push({ m, v: .6 + Math.random() }); }
  L.sink = 2; L.every((dt) => { for (const p of L.puffs) { p.m.position.y += dt * L.sink * p.v * 6; if (p.m.position.y > 45) { p.m.position.y = -45; p.m.position.x = (Math.random() - .5) * 120; } if (p.m.position.y < -45) { p.m.position.y = 45; p.m.position.x = (Math.random() - .5) * 120; } p.m.lookAt(J.cam.position.x, p.m.position.y, J.cam.position.z); } });
  L.noJump = true; L.bounds = [-1.3, -1.1, 1.3, 1.5];
};

/* =====================================================================
   TAPE 13 · 1 · THE LANDER · Odyssey 9, 28 August, 21:30
   ===================================================================== */
J.P_JPREP = {
  crew: 'case', cam: 13, date: '28.08.2011', clock: [21, 30], amb: 'ship', place: 'Odyssey 9',
  cardT: [['Back to Jupiter', 'Jüpiter\'e Dönüş'], ['Case O. · Commander', 'Case O. · Komutan'], ['28 August 2011 · 21:30 · Europa can wait', '28 Ağustos 2011 · 21:30 · Europa bekleyebilir']],
  helpT: ['Watch Darren\'s footage again in the camera room, then run the three lander checks in the cargo hold: heat shield, ballast, beacon.', 'Kamera odasında Darren\'ın görüntüsünü bir daha izle, sonra kargo ambarında iniş aracının üç kontrolünü yap: ısı kalkanı, safra, işaret vericisi.'],
  bridge: ['28 August, 21:30. We are over the same patch of cloud as two days ago. Darren hasn\'t blinked since.', '28 Ağustos, 21:30. İki gün önceki bulut parçasının tam üstündeyiz. Darren o günden beri gözünü kırpmadı.'],
  build(L) {
    RT.ship(L, {}); RT.exterior(L, 'jupiter');
    L.forrest = LV.npc(L, 'forrest', 1.3, 4.25, Math.PI, { mode: 'sit', y: -.26 });
    L.darren = LV.npc(L, 'darren', -9.2, 38.6, Math.PI, { look: true });
    L.joe = LV.npc(L, 'joe', -2.4, 5.8, Math.PI * .8, { look: true });
    L.mateo = LV.npc(L, 'mateo', 2.2, 18, -Math.PI / 2, { look: true });
    L.parappa = LV.npc(L, 'parappa', 12.4, 47, Math.PI, { look: true });
    const at = (a, b) => L.at(a, b);
    L.checks = [[7, 20, 'Heat shield', 'Isı kalkanı'], [10, 20, 'Ballast', 'Safra'], [12, 18, 'Beacon', 'İşaret vericisi']].map(([cx, cz, en, tr]) => { const [x, z] = at(cx, cz); const g = new THREE.Group(); g.position.set(x, 0, z); L.root.add(g); J.box(.6, 1.2, .3, J.col(0x3a3e42), 0, .9, 0, g); const lamp = J.box(.12, .12, .05, J.M('chkR', { basic: true, color: 0xff3020 }), 0, 1.35, .16, g); return { x, z, en, tr, lamp, done: false }; });
    const [cx, cz] = at(9, 21); J.cyl(1.1, 1.1, .3, 18, J.col(0x5a5e62), cx, .15, cz + .1, L.root); RT.label(L, ['L-1'], cx, 2.2, cz + 1.2, Math.PI, .6, .2, { tw: 64, th: 22, bg: '#d4a41e', fg: '#111', size: 14 });
  },
  stages: [
    async (L) => {
      RT.setPos(-.6, 9.4, 0);
      toast('Jupiter fills the cockpit glass. Somewhere under those clouds are the windows Darren filmed.', 'Jüpiter kokpit camını dolduruyor. O bulutların altında bir yerde Darren\'ın çektiği pencereler var.', 5);
      await say(L, 'forrest', 'Thirty-one kilometres of cloud between us and it. One pass. Then it\'s on the far side for a month.', 'Onunla aramızda otuz bir kilometre bulut var. Tek geçiş. Sonra bir ay boyunca öbür tarafta.');
      await walkTo(L, 'Go to Darren in the camera room', 'Kamera odasındaki Darren\'ın yanına git', -10.2, 36.8, 1.8);
      await use(L, -10.75, 1.5, 35.4, 'Watch the footage again', 'Görüntüyü bir daha izle', { r: 2.2 });
      await RT.overlay((x, st) => hullFrame(x, st), (dt, st) => { if ((J.pressed.KeyQ || J.pressed.KeyE || J.pressed.Escape) && st.t > .8) st.end(); if (st.t > 5) st.end(); });
      await say(L, 'darren', 'One hull. Longer than Florida. It hasn\'t moved since Friday. Nothing floats in Jupiter, Case. This does.', 'Tek bir gövde. Florida\'dan uzun. Cumadan beri kıpırdamadı. Jüpiter\'de hiçbir şey yüzmez, Case. Bu yüzüyor.');
    },
    async (L) => {
      const n = () => L.checks.filter(c => c.done).length;
      L.obj(T('Run the lander checks in the cargo hold (0/3)', 'Kargo ambarında iniş aracı kontrollerini yap (0/3)'), () => { const c = L.checks.find(q => !q.done); return c ? [c.x, 1.3, c.z] : null; });
      for (const c of L.checks) L.interact(c.x, 1.3, c.z, () => T(c.en + ' check (hold)', c.tr + ' kontrolü (basılı tut)'), () => { c.done = true; c.lamp.material = J.M('chkG', { basic: true, color: 0x40ff60 }); A.beep(1100, .08); J.ui.obj(T('Run the lander checks (' + n() + '/3)', 'İniş aracı kontrollerini yap (' + n() + '/3)')); }, { once: true, hold: 1, r: 2.4 });
      await L.until(() => n() >= 3); L.obj('', null);
      await say(L, 'parappa', 'Shield, ballast, beacon. She\'ll go down. I stay up here with the ship and the radio. Nobody gets left behind.', 'Kalkan, safra, işaret. İner. Ben burada gemiyle ve telsizle kalıyorum. Kimse geride kalmaz.');
      await say(L, 'joe', 'I\'ve wanted to see this since launch night.', 'Fırlatma gecesinden beri bunu görmek istiyordum.');
      await say(L, 'mateo', 'That\'s what worries me, Joe.', 'Beni endişelendiren de bu, Joe.');
      await fadeCard('22:30', 'L-1 separates', 'L-1 ayrılıyor', ['Five of us, into Jupiter. Pip stays with the ship.', 'Beş kişi, Jüpiter\'in içine. Pip gemide kalıyor.']);
    }
  ]
};

/* =====================================================================
   TAPE 13 · 2 · THE DESCENT
   ===================================================================== */
J.P_DESC = {
  rt: true, crew: 'case', cam: 13, n: 0, amb: 'europa', date: '28.08.2011', clock: [22, 32, 0],
  title: ['The Descent', 'İniş'], place: ['Lander L-1 · Jupiter\'s atmosphere', 'İniş aracı L-1 · Jüpiter atmosferi'],
  helpT: ['Steer L-1 down the descent corridor (A/D, W/S: keep the marker in the green box).', 'L-1\'i iniş koridorunda yönlendir (A/D, W/S: işareti yeşil kutuda tut).'],
  bridge: ['22:32. L-1 enters the cloud tops.', '22:32. L-1 bulutların tepesine giriyor.'],
  build(L) {
    jupiterAir(L, { near: 20, far: 160 });
    landerCabin(L, [['forrest', -.65, .45], ['mateo', -1.1, 1.45], ['darren', 1.1, 1.45]]);
    L.hull = new THREE.Group(); L.hull.position.set(-30, -240, -140); L.root.add(L.hull);
    const wm = new THREE.MeshBasicMaterial({ map: windowTex().clone(), fog: true }); wm.map.needsUpdate = true; wm.map.repeat.set(12, 6);
    const face = new THREE.Mesh(new THREE.PlaneGeometry(400, 120), wm); face.position.set(0, 0, 40); L.hull.add(face);
    J.box(400, 120, 80, J.col(0x1a1612), 0, 0, 0, L.hull);
  },
  resume() { if (!P.seat) RT.seat(.65, 0, .45, 0, .9, 1.15); },
  stages: [
    async (L) => {
      RT.seat(.65, 0, .45, 0, .9, 1.15);
      await say(L, 'forrest', 'Cloud tops. You have the descent, I have the engines. Keep us in the corridor.', 'Bulut tepeleri. İniş sende, motorlar bende. Bizi koridorda tut.');
      A.nz(18, .28, 380, 1, 0, 'lowpass');
      await J.steer(L, { secs: 12, turb: 1.1, shake: .3, title: ['L-1 · DESCENT CORRIDOR', 'L-1 · İNİŞ KORİDORU'], onFrame: (k) => { L.sink = 2 + k * 4; L.hull.position.y = -240 + k * 236; L.hull.position.z = -140 + k * 60; } });
      L.hull.position.set(-30, -4, -80); L.sink = .4;
    },
    async (L) => {
      toast('Out of the cloud, a wall. Windows, thousands of them, lit from inside. It goes down further than the light does.', 'Bulutun içinden bir duvar çıkıyor. Pencereler, binlercesi, içeriden yanıyor. Işığın ulaştığından daha aşağı iniyor.', 5.5);
      await say(L, 'darren', 'There. Exactly there. I told you.', 'İşte. Tam orada. Size söylemiştim.');
      await say(L, 'mateo', 'Something built this to hold itself up. In this.', 'Bir şey bunu, bunun içinde, kendini taşısın diye yapmış.');
      await say(L, 'forrest', 'There\'s a platform along the side. Docking.', 'Yanında bir platform var. Kenetleniyorum.');
      for (let i = 0; i < 90; i++) { L.hull.position.z += .25; await L.wait(1 / 60); }
      A.thud(.7); P.shake = .6; A.clip(.4);
      RT.unseat(.65, -.2, 0);
      await J.ui.fade(1, .8);
    }
  ]
};

/* =====================================================================
   TAPE 14 · 1 · THE OUTER DECKS · wind, lightning, three strobes, the lights below
   ===================================================================== */
const DECK = { plats: [[-6, 4, 6, 14], [-6, -50, -3, 4], [-3, -30, 14, -27], [14, -34, 22, -23], [-6, -58, 2, -50]], lower: [8, -62, 18, -46] };
J.P_DECK = {
  crew: 'case', cam: 14, date: '28.08.2011', clock: [23, 40], amb: 'cave', place: 'Jupiter',
  cardT: [['Beneath the Clouds', 'Bulutların Altında'], ['The outer decks of the hull', 'Gövdenin dış güverteleri'], ['28 August 2011 · 23:40 · 0.6 bar, 31 km below the cloud tops', '28 Ağustos 2011 · 23:40 · 0,6 bar, bulut tepelerinin 31 km altı']],
  helpT: ['Walk the outer decks. Plant the three strobes (the yellow markers), then decide at the far platform whether to follow the lights down. Mind the wind.', 'Dış güvertelerde yürü. Üç flaşı yerleştir (sarı işaretler), sonra en uçtaki platformda ışıkları takip edip aşağı inip inmeyeceğine karar ver. Rüzgâra dikkat et.'],
  bridge: ['23:40. We step out onto Jupiter. There is no ground. There never was.', '23:40. Jüpiter\'e adım atıyoruz. Zemin yok. Hiç olmadı.'],
  build(L) {
    jupiterAir(L, { near: 30, far: 220 });
    const deck = J.M('deckG', { tex: 'grate' }), beam = J.col(0x2a241e), rail = J.col(0xb89a52), dk = J.col(0x1a1612);
    const wm = new THREE.MeshBasicMaterial({ map: windowTex().clone(), fog: true }); wm.map.needsUpdate = true; wm.map.repeat.set(10, 10);
    J.box(1, 140, 160, dk, -6.5, 10, -20, L.root);
    const face = new THREE.Mesh(new THREE.PlaneGeometry(160, 140), wm); face.rotation.y = Math.PI / 2; face.position.set(-5.98, 10, -20); L.root.add(face);
    J.addCol(-8, -100, -6, 60, -10, 80);
    J.box(14, 3, 160, dk, -2, 26, -20, L.root);
    for (const [x, z, s] of [[90, -180, 1], [-140, -220, 1.4], [40, -320, 2]]) { const g = new THREE.Group(); g.position.set(x, -20, z); g.scale.setScalar(s); L.root.add(g); J.box(6, 120, 6, dk, 0, 60, 0, g); const t = new THREE.Mesh(new THREE.TorusGeometry(16, 3, 6, 18), dk); t.position.y = 136; g.add(t); for (const a of [-.95, .95]) { const lb = new THREE.Mesh(new THREE.TorusGeometry(7, 2, 6, 14), dk); lb.position.set(Math.sin(a) * 20, 136 + Math.cos(a) * 20, 0); g.add(lb); } }
    const slab = ([x0, z0, x1, z1], y = 0) => { J.box(x1 - x0, .3, z1 - z0, deck, (x0 + x1) / 2, y - .15, (z0 + z1) / 2, L.root); for (let x = x0 + 1; x < x1; x += 4) for (let z = z0 + 1; z < z1; z += 8) J.box(.3, 30, .3, beam, x, y - 15.3, z, L.root); };
    DECK.plats.forEach(p => slab(p)); slab(DECK.lower, -6);
    for (let i = 0; i < 12; i++) J.box(.5, .2, 4, deck, 2.25 + i * .5, -i * .5 - .1, -54, L.root);
    const railSeg = (x0, z0, x1, z1, y = 0) => {
      const len = Math.hypot(x1 - x0, z1 - z0), ang = Math.atan2(x1 - x0, z1 - z0);
      const r = J.box(.08, .08, len, rail, (x0 + x1) / 2, y + 1.05, (z0 + z1) / 2, L.root); r.rotation.y = ang;
      const r2 = J.box(.06, .06, len, rail, (x0 + x1) / 2, y + .55, (z0 + z1) / 2, L.root); r2.rotation.y = ang;
      for (let k = 0; k <= len; k += 2) J.box(.08, 1.1, .08, rail, x0 + (x1 - x0) * k / len, y + .55, z0 + (z1 - z0) * k / len, L.root);
      return J.addCol(Math.min(x0, x1) - .12, Math.min(z0, z1) - .12, Math.max(x0, x1) + .12, Math.max(z0, z1) + .12, -20, 3);
    };
    railSeg(6, 4, 6, 14); railSeg(-6, 14, 6, 14); railSeg(-3, 4, 6, 4);
    railSeg(-3, -27, -3, 4); railSeg(-3, -50, -3, -30);
    railSeg(-3, -30, 14, -30); railSeg(-3, -27, 14, -27);
    railSeg(22, -34, 22, -23); railSeg(14, -34, 22, -34); railSeg(14, -23, 22, -23); railSeg(14, -34, 14, -30); railSeg(14, -27, 14, -23);
    railSeg(-6, -58, 2, -58); railSeg(2, -58, 2, -56); railSeg(2, -52, 2, -50); railSeg(-3, -50, 2, -50);
    railSeg(2, -56, 8, -56, -3); railSeg(2, -52, 8, -52, -3);
    railSeg(18, -62, 18, -46, -6); railSeg(8, -62, 18, -62, -6); railSeg(8, -46, 18, -46, -6); railSeg(8, -62, 8, -56, -6); railSeg(8, -52, 8, -46, -6);
    L.gate = J.addCol(2.05, -56, 2.4, -52, -20, 3); J.box(.1, 1.2, 4, J.M('gateHz', { tex: 'hazard' }), 2.2, .6, -54, L.root);
    J.groundFn = (x, z) => { if (x >= 2 && x < 8 && z >= -56 && z <= -52) return -Math.min(6, (x - 2)); if (x >= 8 && x <= 18 && z >= -62 && z <= -46) return -6; return 0; };
    L.bounds = [-6, -62, 22, 14];
    const ld = J.makeShuttle(); ld.position.set(1.5, 0, 11.2); ld.rotation.y = Math.PI / 2; ld.scale.setScalar(.8); ld.userData.noCol = true; L.root.add(ld); J.addCol(-2.5, 9.5, 5.5, 12.9, -1, 4);   // parked at the back of the platform, not against your shoulder
    L.anchors = [[-5.7, 1.4, -14, 'On the hull wall', 'Gövde duvarında'], [18, 1, -28.5, 'On platform B', 'B platformunda'], [-1, 1, -57.3, 'At the far platform', 'En uç platformda']].map(([x, y, z, en, tr]) => { J.box(.4, .3, .4, J.col(0xd4a41e), x, y - .3, z, L.root); const s = J.box(.18, .18, .18, J.M('strobeOff', { basic: true, color: 0x333333 }), x, y, z, L.root); return { x, y, z, en, tr, s, done: false }; });
    L.every(() => { for (const a of L.anchors) if (a.done) { const on = Math.sin(J.T * 9 + a.x) > .6; a.s.material = J.M(on ? 'strobeOn' : 'strobeOff', { basic: true, color: on ? 0xffffff : 0x333333 }); } });
    { const h = new THREE.Mesh(new THREE.CylinderGeometry(1.4, 1.4, .3, 18), J.M('hatchK', { tex: 'rust' })); h.rotation.z = Math.PI / 2; h.position.set(-5.85, 1.5, -54); L.root.add(h); J.box(.05, .7, .3, J.M('hatchKey', { basic: true, color: 0xd01810 }), -5.68, 1.5, -54, L.root); }
    L.lightsBelow = []; { const hm = J.M('helmB', { color: 0xe4e1d8, flat: true }), vm = J.M('visB', { basic: true, color: 0xffc070 }), led = J.M('ledB', { basic: true, color: 0xff3020 });
      for (let i = 0; i < 41; i++) { const g = new THREE.Group(); g.position.set(9.5 + (i % 7) * 1.3, -5.78, -60 + Math.floor(i / 7) * 2.3); g.rotation.y = -Math.PI / 2 + (Math.random() - .5) * .3; L.root.add(g); const h = new THREE.Mesh(new THREE.OctahedronGeometry(.2, 0), hm); h.scale.set(1, 1.18, 1.08); g.add(h); J.box(.2, .12, .03, vm, 0, 0, .19, g); J.box(.03, .03, .02, led, .1, -.1, .2, g); L.lightsBelow.push(g); } }
    L.light(13, -4.6, -54, 0xffc080, 1.2, 14, { always: true });
    L.light(0, 3, 8, 0xffe0b0, 1.2, 14, { always: true }); L.light(-3.5, 3, -14, 0xffe0b0, .9, 12, { always: true }); L.light(18, 3, -28, 0xffe0b0, .9, 12, { always: true }); L.light(-2, 3, -54, 0xffe0b0, 1, 12, { always: true });
    L.crew = {}; for (const [id, x, z] of [['mateo', 3, 6], ['darren', -1, 6.5], ['forrest', 2, 12], ['joe', 4.5, 11.5]]) L.crew[id] = LV.npc(L, id, x, z, Math.PI, { helmet: true, look: true });
    L.windOn = true; let gust = 6;
    L.every((dt) => { if (!L.windOn) return; gust -= dt; if (gust <= 0) { gust = 7 + Math.random() * 6; A.nz(2.5, .25, 500, .8, .4, 'lowpass'); L.push = .9; } if (L.push > 0) { L.push -= dt; P.vx += dt * 5.5; P.shake = Math.max(P.shake || 0, .25); } });
  },
  setup(L) { P.fl = true; },
  stages: [
    async (L) => {
      LV.setPos(0, 5.4, 0);
      toast('No ground, only cloud. The deck hums. Far off, lightning lights up the inside of a storm.', 'Zemin yok, sadece bulut. Güverte uğulduyor. Uzakta şimşek bir fırtınanın içini aydınlatıyor.', 5);
      await radio(L, 'parappa', 'I have your beacon. Plant three strobes so I can find the deck again if the clouds close.', 'İşaretinizi alıyorum. Bulutlar kapanırsa güverteyi bulabilmem için üç flaş yerleştirin.');
      for (const id in L.crew) L.crew[id].look = false;
      L.crew.mateo.go(-4.4, -2, 1.4); L.crew.darren.go(-4.6, -6, 1.3); L.crew.joe.go(-4.2, -10, 1.5);
    },
    async (L) => {
      await inspect(L, L.anchors.map(a => ({ x: a.x, y: a.y, z: a.z, hold: 1.1, label: ['Plant the strobe (hold) · ' + a.en, 'Flaşı yerleştir (basılı tut) · ' + a.tr], fn: async () => { a.done = true; A.clip(.4); if (a === L.anchors[0]) { L.crew.mateo.go(-4.5, -40, 1.6); L.crew.darren.go(-4.6, -44, 1.5); L.crew.joe.go(-4.4, -48, 1.6); } } })), 'Plant the strobes', 'Flaşları yerleştir');
      await radio(L, 'parappa', 'Three strobes. I see you. All of you.', 'Üç flaş. Sizi görüyorum. Hepinizi.');
    },
    async (L) => {
      await walkTo(L, 'Go to the far platform', 'En uç platforma git', -1, -54, 3);
      L.crew.mateo.look = true; L.crew.joe.look = true;
      await say(L, 'mateo', 'Lights. Down the stairs. Rows of them.', 'Işıklar. Merdivenin aşağısında. Sıra sıra.');
      await say(L, 'darren', 'Forty-one. I counted twice. Forty-one helmets.', 'Kırk bir. İki kez saydım. Kırk bir kask.');
      await say(L, 'forrest', 'The hatch is right here. We go in, or we go down. Not both.', 'Kapak tam burada. Ya içeri gireriz ya aşağı ineriz. İkisi birden değil.');
      const k = await choose(['The lights below:', 'Aşağıdaki ışıklar:'], [['Follow the lights down', 'Işıkları takip et, aşağı in'], ['Stay at the hatch', 'Kapakta kal']]);
      RT.flag('jDeep', k === 0);
      if (k === 0) {
        L.gate.on = false; A.hinge(.4);
        const m = L.crew.mateo; m.look = false; m.path([[-4.5, -51], [-1, -54], [2.5, -54], [8, -54], [12, -50]], 1.8);
        await walkTo(L, 'Go down to the lights', 'Aşağı, ışıklara in', 12, -52, 3);
        toast('Forty-one helmets, set in rows, each with a recorder blinking inside it. The visors are frosted from the inside.', 'Sıra sıra dizilmiş kırk bir kask, her birinin içinde yanıp sönen bir kayıt cihazı. Siperlikler içeriden buğulu.', 5.5);
        await L.wait(2);
        for (let i = 0; i < 7; i++) { LV.knock(13, -60, 1); await L.wait(.45); }
        await say(L, 'mateo', 'Something\'s knocking under the deck. Right under my—', 'Güvertenin altından bir şey vuruyor. Tam ayağımın—');
        A.nz(2, .4, 400, 1, 0, 'lowpass'); L.push = 1.2;
        m.ghost = true; await m.go(15, -63.5, 4); for (let i = 0; i < 60; i++) { m.yOff -= .2 + i * .02; await L.wait(1 / 60); } m.hide(); kill('mateo', 'J'); A.shriek(.3, .4);
        toast('The wind takes Mateo over the rail. He falls into the cloud without a sound.', 'Rüzgâr Mateo\'yu korkuluğun üstünden alıyor. Ses çıkarmadan buluta düşüyor.', 5);
        await say(L, 'darren', 'Mateo! MATEO!', 'Mateo! MATEO!');
        await say(L, 'joe', 'They have him now. Come on.', 'Onu aldılar artık. Hadi.');
        await walkTo(L, 'Back up to the hatch', 'Yukarı, kapağa dön', -3, -54, 2.4);
      } else {
        await say(L, 'mateo', 'Good. I didn\'t like the look of them.', 'İyi. Işıkların görünüşü hiç hoşuma gitmemişti.');
        toast('One by one the lights below go out. Seven of them stay lit.', 'Aşağıdaki ışıklar teker teker sönüyor. Yedisi yanık kalıyor.', 4);
        for (let i = 0; i < 34; i++) { L.lightsBelow[i].visible = false; await L.wait(.06); }
      }
    },
    async (L) => {
      await use(L, -5.2, 1.5, -54, 'Open the hatch (hold)', 'Kapağı aç (basılı tut)', { hold: 1.6, r: 2.6 });
      A.door(.7); A.nz(1.5, .2, 300, 1, 0, 'lowpass'); L.windOn = false;
      await J.ui.fade(1, .8);
    }
  ]
};

/* =====================================================================
   TAPE 14 · 2 and TAPE 15 · 1 · THE HULL and THE KEY CHAMBER
   ===================================================================== */
const HULL = LV.carve(34, 24, (c) => {
  c.rect(1, 11, 10, 12, 'a');
  c.rect(4, 3, 14, 7, 'w'); c.set(6, 8, 'a'); c.set(6, 9, 'a'); c.set(6, 10, 'a');
  for (let x = 5; x <= 13; x++) { c.set(x, 2, 'W'); c.set(x, 1, ' '); c.set(x, 0, ' '); }
  c.rect(11, 9, 20, 17, 'h');
  c.rect(4, 15, 9, 20, 'r'); c.set(6, 13, 'a'); c.set(6, 14, 'a');
  c.rect(21, 12, 25, 13, 'a');
  c.rect(23, 2, 32, 10, 'k'); c.set(24, 11, 'a');
  c.lights(1, 11, 10, 12, 3, 1); c.lights(4, 3, 14, 7, 3, 3); c.lights(11, 9, 20, 17, 3, 3); c.lights(4, 15, 9, 20, 3, 3); c.lights(23, 2, 32, 10, 3, 3);
});
const hullZones = {
  a: { floor: 'grate', wall: 'corr', ceil: 'dark', h: 4.4, lc: 0xffc890, li: .9, ld: 9 },
  w: { floor: 'grate', wall: 'hull', ceil: 'dark', h: 5.5, lc: 0xe8c8a0, li: .9, ld: 10 },
  h: { floor: 'concrete', wall: 'keywall', ceil: 'dark', h: 6.5, lc: 0xff7a50, li: .9, ld: 11 },
  r: { floor: 'carpet', wall: 'panel', ceil: 'panel', h: 3.2, lc: 0xffe2b8, li: 1, ld: 8 },
  k: { floor: 'concrete', wall: 'keywall', ceil: 'dark', h: 10, lc: 0xff4030, li: 1.1, ld: 16 }
};
const buildHull = (L) => {
  jupiterAir(L, { near: 14, far: 140 });
  L.grid(HULL, hullZones, {}); LV.dress(L, { pipes: 'a', seed: 41 });
  L.surf = () => 'metal';
  const at = (a, b) => L.at(a, b);
  const hm = J.M('helm41', { color: 0xe4e1d8, flat: true }), visor = J.M('visor41', { color: 0x2a2620, spec: 0xffffff, shin: 70, emissive: 0x100804 });
  L.recLeds = [];
  for (let i = 0; i < 41; i++) {
    const row = Math.floor(i / 14), k = i % 14, side = k < 7 ? -1 : 1, j = k % 7;
    const x = side < 0 ? at(11, 9)[0] - CS / 2 + .25 : at(20, 9)[0] + CS / 2 - .25, z = at(11, 10)[1] + j * 2.6, y = 1.3 + row * 1.2;
    const g = new THREE.Group(); g.position.set(x, y, z); g.rotation.y = side < 0 ? Math.PI / 2 : -Math.PI / 2; L.root.add(g);
    const h = new THREE.Mesh(new THREE.OctahedronGeometry(.2, 0), hm); h.scale.set(1, 1.18, 1.08); g.add(h); J.box(.2, .12, .03, visor, 0, 0, .19, g);
    J.box(.03, .2, .03, J.col(0x777777), 0, .25, -.05, g);
    L.recLeds.push(J.box(.03, .03, .02, J.M('rec41', { basic: true, color: 0xff3020 }), .1, -.1, .2, g));
  }
  L.every(() => { const on = Math.sin(J.T * 3) > 0; for (let i = 0; i < L.recLeds.length; i++) L.recLeds[i].visible = on === (i % 2 === 0); });
  for (const z of [at(6, 15)[1] - CS / 2 + .22, at(6, 20)[1] + CS / 2 - .22]) { J.box(CS * 6 - .6, 2.4, .36, J.col(0x3a2e22), at(6, 15)[0] + CS / 2, 1.2, z, L.root); for (const y of [.42, 1.12, 1.82]) J.box(CS * 6 - .6, .04, .44, J.col(0x5a4632), at(6, 15)[0] + CS / 2, y, z, L.root); }
  for (let i = 0; i < 60; i++) { const x = at(4, 15)[0] + .2 + (i % 20) * .7, z = at(6, 15)[1] - CS / 2 + .48, y = .5 + Math.floor(i / 20) * .7; const t = J.prop.tape(L.root); t.position.set(x, y, z); t.rotation.set(Math.PI / 2, 0, (Math.random() - .5) * .3); }
  L.tapeAt = [at(6, 18)[0], at(6, 18)[1]]; L.solid(J.prop.table(L.root, 1.4, .8), L.tapeAt[0], L.tapeAt[1], 1.4, .8, .8);
  { const t = J.prop.tape(L.root); t.position.set(L.tapeAt[0], .8, L.tapeAt[1]); }
  const [kx, kz] = at(28, 2), wallZ = kz - CS / 2 + .05;
  L.keyM = J.M('bigKey', { basic: true, color: 0xd01810 });
  const ring = new THREE.Shape(); ring.absarc(0, .12, .11, 0, Math.PI * 2, false);
  const slot = new THREE.Shape(); slot.moveTo(-.05, .06); slot.lineTo(.05, .06); slot.lineTo(.1, -.22); slot.lineTo(-.1, -.22); slot.closePath();
  for (const s of [ring, slot]) { const m = new THREE.Mesh(new THREE.ExtrudeGeometry(s, { depth: .1, bevelEnabled: false }), L.keyM); m.position.set(kx, 5, wallZ); m.scale.set(18, 18, 2); L.root.add(m); }
  L.keyLight = L.light(kx, 4, wallZ + 3, 0xff3020, 1.4, 18, { always: true });
  L.every(() => { const k = .55 + Math.sin(J.T * 1.4) * .45; L.keyM.color.setRGB(.35 + .55 * k, .03 + .05 * k, .02 + .03 * k); if (!L.sealed) L.keyLight.i = .7 + k * .9; });
  L.keyDoor = [kx, wallZ + 1.6];
  L.sockets = [[kx - 4, kz + .6], [kx, kz + .6], [kx + 4, kz + .6]];
};
J.P_HULL = {
  crew: 'case', cam: 14, date: '29.08.2011', clock: [0, 20], amb: 'station', place: 'Jupiter',
  cardT: [['The Hull', 'Gövde'], ['Inside', 'İçeride'], ['29 August 2011 · 00:20', '29 Ağustos 2011 · 00:20']],
  helpT: ['Inside the hull. Look out of the window gallery, look at the helmets and play the tape in the record room, then follow the knocking east. The pale shapes do not like your flashlight.', 'Gövdenin içi. Pencere galerisinden dışarı bak, kasklara bak ve kayıt odasındaki kaseti çal, sonra vurma sesini doğuya takip et. Soluk şekiller fenerini sevmiyor.'],
  bridge: ['00:20. Inside, the air is breathable. It shouldn\'t be.', '00:20. İçeride hava solunabilir. Olmaması gerekir.'],
  build(L) {
    buildHull(L);
    const at = (a, b) => L.at(a, b);
    L.crew = {}; let k = 0; for (const id of ['forrest', 'darren', 'joe', 'mateo']) if (!dead(id)) { L.crew[id] = LV.npc(L, id, at(2, 12)[0] + k * .9, at(2, 12)[1] - .4, -Math.PI / 2, { helmet: true }); k++; }
  },
  setup(L) { P.fl = true; },
  stages: [
    async (L) => {
      LV.setPos(L.at(1, 11)[0] + .4, L.at(1, 11)[1] + .6, -Math.PI / 2);
      await say(L, 'darren', 'Pressure, oxygen, twenty-one degrees. Someone keeps this place for people.', 'Basınç, oksijen, yirmi bir derece. Biri burayı insanlar için tutuyor.');
      for (const [id, cx, cz] of [['forrest', 8, 11], ['darren', 9, 12], ['joe', 7, 12], ['mateo', 8, 12]]) if (L.crew[id]) L.crew[id].go(...L.at(cx, cz), 1.4);
      await walkTo(L, 'Look out of the window gallery', 'Pencere galerisinden dışarı bak', L.at(9, 4)[0], L.at(9, 4)[1], 2.6);
      toast('Through the windows: cloud, falling away for ever. Somewhere below, the lights of more decks.', 'Pencerelerden: sonsuza kadar aşağı akan bulut. Aşağıda bir yerde başka güvertelerin ışıkları.', 5);
    },
    async (L) => {
      for (const [cx, cz] of [[15, 12], [6, 17], [22, 12]]) { const e = L.spawn('kucuk', ...L.at(cx, cz), { state: 'stalk', sight: 14, stalkMul: .5, spdMul: .55, lightFlee: true, lightDespawn: true, dmgMul: .4, drop: false }); e.ttl = 40; }
      await inspect(L, [
        { x: L.at(15, 13)[0], y: 1.6, z: L.at(15, 13)[1], label: ['Look at the helmets', 'Kasklara bak'], fn: async () => { toast('Forty-one helmets on hooks, all recording. One of them has BARTOLOZZI on the back. Joe is standing right beside you.', 'Kancalarda kırk bir kask, hepsi kayıt yapıyor. Birinin arkasında BARTOLOZZI yazıyor. Joe hemen yanında duruyor.', 5.5); await L.wait(2); if (L.crew.joe) await say(L, 'joe', 'They kept one for me. That\'s all.', 'Bana bir tane ayırmışlar. Bu kadar.'); } },
        { x: L.tapeAt[0], y: 1, z: L.tapeAt[1], label: ['Play the tape on the table', 'Masadaki kaseti çal'], fn: () => note(L, 'Tape · DRILL SITE 7 · 28.08.2011', 'Kaset · SONDAJ SAHASI 7 · 28.08.2011', [
          ['We went down the shaft. It doesn\'t end in water. It ends here.', 'Kuyudan indik. Suda bitmiyor. Burada bitiyor.'],
          ['They count us when we come in. Then they count us again.', 'İçeri girince bizi sayıyorlar. Sonra yine sayıyorlar.'],
          ['There are always more of us the second time.', 'İkinci sayışta hep daha kalabalık oluyoruz.']]) }
      ], 'Search the hull', 'Gövdeyi ara');
    },
    async (L) => {
      for (let i = 0; i < 7; i++) { LV.knock(...L.at(28, 6), 1); await L.wait(.5); }
      toast('Seven knocks, from the east. Patient. Like someone at a door.', 'Doğudan yedi vuruş. Sabırlı. Kapıdaki biri gibi.', 4);
      const [x, z] = L.at(24, 11); await walkTo(L, 'Follow the knocking east', 'Vurma sesini doğuya takip et', x, z, 2);
      await J.ui.fade(1, .6);
    }
  ]
};
J.P_CORE = {
  crew: 'case', cam: 15, date: '29.08.2011', clock: [0, 51], amb: 'cave', place: 'Jupiter',
  cardT: [['The Key Chamber', 'Anahtar Odası'], ['The seventh knock', 'Yedinci vuruş'], ['29 August 2011 · 00:51', '29 Ağustos 2011 · 00:51']],
  helpT: ['Decide: knock back seven times, or seal the keyhole with three charges. Then take Joe\'s key.', 'Karar ver: yedi kez geri vur ya da anahtar deliğini üç şarjla mühürle. Sonra Joe\'nun anahtarını al.'],
  bridge: ['00:51. The chamber is as tall as a church. The keyhole in the wall is breathing light.', '00:51. Oda bir kilise kadar yüksek. Duvardaki anahtar deliği ışık soluyor.'],
  build(L) {
    buildHull(L);
    const at = (a, b) => L.at(a, b);
    L.crew = {}; let k = 0; for (const id of ['forrest', 'darren', 'mateo', 'joe']) if (!dead(id)) { L.crew[id] = LV.npc(L, id, at(26 + k * 2, 8)[0], at(26 + k * 2, 8)[1], Math.PI, { helmet: true, look: true }); k++; }
    L.joeKey = new THREE.Group(); L.root.add(L.joeKey); L.joeKey.visible = false;
    const km = J.M('oldKey2', { color: 0x8a7a52, spec: 0xffeeaa, shin: 30 }); const bow = new THREE.Mesh(new THREE.TorusGeometry(.09, .025, 5, 10), km); bow.position.y = .25; L.joeKey.add(bow); J.box(.035, .25, .035, km, 0, .09, 0, L.joeKey); J.box(.08, .03, .03, km, .05, 0, 0, L.joeKey);
  },
  setup(L) { P.fl = true; },
  stages: [
    async (L) => {
      LV.setPos(L.at(24, 10)[0], L.at(24, 10)[1] + .5, 0);
      for (let i = 0; i < 7; i++) { LV.knock(...L.keyDoor, 1); await L.wait(.48); }
      if (L.crew.joe) { await say(L, 'joe', 'This is where it goes.', 'Yeri burası.'); toast('Joe takes out the key he has carried since launch night. Seven teeth.', 'Joe fırlatma gecesinden beri taşıdığı anahtarı çıkarıyor. Yedi dişli.', 4); }
      if (L.crew.darren) await say(L, 'darren', 'It\'s waiting for an answer. Seven back. That\'s all it wants.', 'Cevap bekliyor. Yedi kez geri. Tek istediği bu.');
      if (L.crew.forrest) await say(L, 'forrest', 'Or we seal it. We brought three cutting charges.', 'Ya da mühürleriz. Yanımızda üç kesme şarjı var.');
      const k = await choose(['The keyhole:', 'Anahtar deliği:'], [['Knock back seven times', 'Yedi kez geri vur'], ['Seal it with the charges', 'Şarjlarla mühürle']]);
      RT.flag('jAnswer', k === 0);
      if (k === 0) {
        let n = 0;
        L.obj(T('Knock on the keyhole (0/7)', 'Anahtar deliğine vur (0/7)'), [L.keyDoor[0], 1.4, L.keyDoor[1]]);
        L.interact(L.keyDoor[0], 1.4, L.keyDoor[1], () => T('Knock', 'Vur'), () => { if (n >= 7) return; n++; LV.knock(...L.keyDoor, 1); J.ui.obj(T('Knock on the keyhole (' + n + '/7)', 'Anahtar deliğine vur (' + n + '/7)')); }, { r: 3 });
        await L.until(() => n >= 7); L.obj('', null);
        A.boom(.6); J.post.uGl.value = .8; await L.wait(.2); J.post.uGl.value = 0; L.keyLight.i = 6;
        toast('The keyhole opens like an eye. White light, and a sound like many people breathing in.', 'Anahtar deliği bir göz gibi açılıyor. Beyaz ışık, ve çok sayıda insanın nefes alışı gibi bir ses.', 5);
        for (const id of ['darren', 'forrest']) { const c = L.crew[id]; if (!c) continue; c.look = false; c.ghost = true; await say(L, id, id === 'darren' ? 'Case... it\'s warm. The station people are all in here.' : 'Darren, come back. Darren!', id === 'darren' ? 'Case... sıcak. İstasyondakilerin hepsi burada.' : 'Darren, geri gel. Darren!'); c.go(L.keyDoor[0], L.keyDoor[1] - 1, 1.2); }
        await L.wait(3); for (const id of ['darren', 'forrest']) if (L.crew[id]) { L.crew[id].hide(); kill(id, 'J'); }
        L.keyLight.i = 1;
        toast('When the light goes down, Darren and Forrest are gone. Two more helmets hang in the hall.', 'Işık sönünce Darren ve Forrest yok. Salonda iki kask daha asılı.', 5);
      } else {
        let n = 0;
        L.obj(T('Place the seal charges (0/3)', 'Mühür şarjlarını yerleştir (0/3)'), () => { const s = L.sockets.find(q => !q.done); return s ? [s[0], .5, s[1]] : null; });
        for (const s of L.sockets) L.interact(s[0], .5, s[1], () => T('Place the charge (hold)', 'Şarjı yerleştir (basılı tut)'), () => { s.done = true; n++; A.clip(.4); J.box(.3, .3, .3, J.col(0xd4a41e), s[0], .15, s[1], L.root); J.ui.obj(T('Place the seal charges (' + n + '/3)', 'Mühür şarjlarını yerleştir (' + n + '/3)')); }, { once: true, hold: 1.2, r: 2.4 });
        await L.until(() => n >= 3); L.obj('', null);
        A.boom(.8); P.shake = .8; L.sealed = true; L.keyLight.i = .3;
        toast('The charges fuse the keyhole shut. The knocking stops in the middle of the fifth knock.', 'Şarjlar anahtar deliğini kaynatıp kapatıyor. Vurma, beşinci vuruşun ortasında kesiliyor.', 5);
        if (L.crew.joe) await say(L, 'joe', 'You don\'t understand what you\'ve done. They promised me.', 'Ne yaptığını anlamıyorsun. Bana söz verdiler.');
      }
    },
    async (L) => {
      const j = L.crew.joe, kp = j ? [j.x + .5, j.z + .6] : [L.keyDoor[0] + 1.5, L.keyDoor[1] + 2.5];
      if (j) { j.look = true; toast('Joe drops the key at your feet.', 'Joe anahtarı ayağının dibine atıyor.', 3); }
      L.joeKey.position.set(kp[0], .05, kp[1]); L.joeKey.rotation.set(-Math.PI / 2, 0, .6); L.joeKey.visible = true; A.jingle(.3);
      await use(L, kp[0], .3, kp[1], 'Pick up Joe\'s key', 'Joe\'nun anahtarını al', { r: 2.4 });
      L.joeKey.visible = false; A.jingle(.4); RT.flag('jKey', true);
      if (j) await say(L, 'joe', 'Keep it. I won\'t need it where I\'m going.', 'Sende kalsın. Gittiğim yerde ona ihtiyacım olmayacak.');
      await J.ui.fade(1, .6);
    }
  ]
};

/* =====================================================================
   TAPE 15 · 2 · THE CLIMB OUT · Joe stays, Case flies
   ===================================================================== */
J.P_ASCENT = {
  rt: true, crew: 'case', cam: 15, n: 0, amb: 'cave', date: '29.08.2011', clock: [1, 40, 0],
  title: ['The Climb', 'Tırmanış'], place: ['Lander L-1 · leaving Jupiter', 'İniş aracı L-1 · Jüpiter\'den çıkış'],
  helpT: ['Steer L-1 back up through the storm (A/D, W/S: keep the marker in the green box).', 'L-1\'i fırtınanın içinden yukarı yönlendir (A/D, W/S: işareti yeşil kutuda tut).'],
  bridge: ['01:40. Back at the lander. One seat stays empty.', '01:40. İniş aracına döndük. Bir koltuk boş kalıyor.'],
  build(L) {
    jupiterAir(L, { near: 20, far: 160 });
    landerCabin(L, [['forrest', -.65, .45], ['mateo', -1.1, 1.45], ['darren', 1.1, 1.45]].filter(([id]) => !dead(id)));
    L.sink = -2;
  },
  resume() { if (!P.seat) RT.seat(.65, 0, .45, 0, .9, 1.15); },
  stages: [
    async (L) => {
      RT.seat(.65, 0, .45, 0, .9, 1.15);
      toast('Joe didn\'t come back to the lander. On the deck camera he is standing at the hatch, helmet off, facing the door.', 'Joe iniş aracına dönmedi. Güverte kamerasında kapağın önünde duruyor, kaskı çıkarmış, kapıya bakıyor.', 5.5);
      await radio(L, 'joe', 'Go home, Case. Tell my mum I went to work. That\'s true, at least.', 'Eve dön, Case. Anneme işe gittiğimi söyle. Hiç değilse bu doğru.');
      kill('joe', 'J');
      if (!dead('forrest')) await say(L, 'forrest', 'Case. I can\'t keep the stick steady. You take her up.', 'Case. Kolu sabit tutamıyorum. Yukarı sen çıkar.');
      else await say(L, 'case', 'Nobody left to fly. Just me.', 'Uçuracak kimse kalmadı. Sadece ben.');
    },
    async (L) => {
      A.nz(16, .3, 400, 1, 0, 'lowpass');
      await J.steer(L, { secs: 12, turb: 1.25, shake: .35, title: ['L-1 · ASCENT', 'L-1 · TIRMANIŞ'], onFrame: (k) => { L.sink = -2 - k * 5; } });
      L.sink = -.6;
      await radio(L, 'parappa', 'I have you! L-1, I have you on the scope. Come home.', 'Sizi görüyorum! L-1, ekranda görüyorum. Eve gelin.');
      const alive = CREW5.filter(id => id !== 'parappa' && !dead(id)).map(id => J.CREW[id].short);
      J.ui.toast(T('In the lander: Case', 'İniş aracında: Case') + (alive.length ? ', ' + alive.join(', ') : ''), 4);
      await L.wait(3);
      RT.unseat(.65, -.2, 0);
      await fadeCard('06:50', 'Europa', 'Europa', ['The lander is iced over. The nearest shelter is the station.', 'İniş aracı buz tutmuş. En yakın sığınak istasyon.']);
    }
  ]
};

/* =====================================================================
   TAPE 16 · EUROPA STATION · the empty station, then the last decision
   ===================================================================== */
const stationJ = (L) => {
  LV.buildStation(L, { clean: true });
  LV.env({ fog: [0x040506, 6, 44], hemi: [0x3a4458, 0x0c0c0c, .55] });
  const at = (a, b) => L.at(a, b);
  for (const l of L.lights) if (!l.always) l.i *= .7;
  L.dust = []; for (let i = 0; i < 70; i++) { const m = J.box(.02, .02, .02, J.M('dust27', { basic: true, color: 0xcfc6ae }), 0, -9, 0, L.root); L.dust.push({ m, x: 4 + Math.random() * 64, z: 14 + Math.random() * 28, y: Math.random() * 3, s: .1 + Math.random() * .2 }); }
  L.every((dt) => { for (const d of L.dust) { d.y -= dt * d.s * .2; if (d.y < 0) d.y = 3; d.m.position.set(d.x + Math.sin(J.T * .3 + d.z) * .3, d.y, d.z); } });
  L.crew = {}; const spots = { forrest: [3.5, 9.9], mateo: [4.6, 10.6], darren: [4.3, 8.1], parappa: [3.4, 8.4] };   // off the line the player looks down at the start
  for (const id in spots) if (!dead(id)) L.crew[id] = LV.npc(L, id, ...at(...spots[id]), -Math.PI / 2, { helmet: id !== 'parappa', look: true });
};
J.P_JST = {
  crew: 'case', cam: 16, date: '29.08.2011', clock: [7, 10], amb: 'station', place: 'Europa',
  cardT: [['Europa Station', 'Europa İstasyonu'], ['Nobody is here', 'Burada kimse yok'], ['29 August 2011 · 07:10', '29 Ağustos 2011 · 07:10']],
  helpT: ['Wake up the camera room, then look at what the cameras are showing.', 'Kamera odasını uyandır, sonra kameraların ne gösterdiğine bak.'],
  bridge: ['29 August, 07:10. We dock at the Europa station. Last roll call on the board: 28.08.2011.', '29 Ağustos, 07:10. Europa İstasyonu\'na kenetleniyoruz. Panodaki son yoklama: 28.08.2011.'],
  build(L) { stationJ(L); },
  setup(L) { P.fl = true; },
  stages: [
    async (L) => {
      LV.setPos(L.at(2, 9)[0], L.at(2, 9)[1], -Math.PI / 2);
      toast('Two hundred and thirty-eight bunks, all made. Trays on the cafeteria tables. Nobody.', 'İki yüz otuz sekiz ranza, hepsi düzgün. Yemekhane masalarında tepsiler. Kimse yok.', 5);
      if (L.crew.parappa) await say(L, 'parappa', 'Power\'s on standby. Wake up the camera room and we can see the whole station.', 'Güç beklemede. Kamera odasını uyandırırsanız bütün istasyonu görebiliriz.');
    },
    async (L) => {
      const [x, z] = L.at(10, 5);
      await use(L, x, 1.2, z - .2, 'Wake up the camera room (hold)', 'Kamera odasını uyandır (basılı tut)', { hold: 1.4, r: 2.6 });
      A.beep(900, .1); for (const l of L.lights) if (!l.always) l.i *= 1.3;
      await RT.overlay((xx, st) => {
        xx.fillStyle = '#05080a'; xx.fillRect(0, 0, 320, 240);
        for (let c = 0; c < 4; c++) { const ox = (c % 2) * 160, oy = Math.floor(c / 2) * 120; xx.fillStyle = '#101614'; xx.fillRect(ox + 2, oy + 2, 156, 116); xx.fillStyle = '#2a3430'; xx.fillRect(ox + 10, oy + 60, 140, 40);
          for (let k = 0; k < (c === 3 ? 7 : 0); k++) { xx.fillStyle = '#0a0a0a'; xx.fillRect(ox + 20 + k * 18, oy + 44, 6, 30); xx.beginPath(); xx.arc(ox + 23 + k * 18, oy + 40, 5, 0, 7); xx.fill(); }
          RT.font(xx, 8, '#9fd0a0'); xx.fillText(['DOCK', 'CAFETERIA', 'LAB B', 'CORRIDOR'][c] + ' · LIVE · 07:14', ox + 6, oy + 6); }
        for (let i = 0; i < 300; i++) { xx.fillStyle = `rgba(255,255,255,${Math.random() * .06})`; xx.fillRect(Math.random() * 320, Math.random() * 240, 1, 1); }
      }, (dt, st) => { if ((J.pressed.KeyQ || J.pressed.KeyE || J.pressed.Escape) && st.t > 1) st.end(); if (st.t > 6) st.end(); });
      toast('In the live corridor feed, seven figures stand in a row, facing the camera. The corridor behind you is empty.', 'Canlı koridor görüntüsünde yedi figür yan yana durmuş, kameraya bakıyor. Arkandaki koridor boş.', 5.5);
      await say(L, 'case', 'Six of us went.', 'Altı kişi gittik.');
      if (L.crew.parappa) await say(L, 'parappa', 'Then who is the seventh?', 'O zaman yedinci kim?');
    }
  ]
};
const EPI = {
  KEY: ['The key turns. The red in the ice goes out. Far below Europa and deep inside Jupiter, the knocking stops. Odyssey 9 leaves Europa with everyone who is still alive.', 'Anahtar dönüyor. Buzdaki kırmızı sönüyor. Europa\'nın çok altında ve Jüpiter\'in derinlerinde vurma kesiliyor. Odyssey 9 hâlâ hayatta olan herkesle Europa\'dan ayrılıyor.'],
  NORETURN: ['The lock needs someone on the inside to hold it. Case stays with the key in his hand. The others fly home. Nobody knocks again.', 'Kilidin içeriden tutulması gerekiyor. Case, anahtar elinde, kalıyor. Diğerleri eve uçuyor. Kimse bir daha vurmuyor.'],
  FORTYONE: ['Darren and Forrest call from the dock, in their own voices. Pip and Mateo take the lander back down into Jupiter to find them. Forty-one helmets become forty-three. Then forty-five.', 'Darren ve Forrest kenetlenme bölmesinden, kendi sesleriyle sesleniyor. Pip ve Mateo onları bulmak için iniş aracıyla Jüpiter\'e geri iniyor. Kırk bir kask kırk üç oluyor. Sonra kırk beş.'],
  NEWCREW: ['Odyssey 9 reports home every day: all crew healthy, morale good. Houston plays the tapes backwards. Every report ends with the same word.', 'Odyssey 9 her gün eve rapor veriyor: mürettebat sağlıklı, moral iyi. Houston kasetleri tersten çalıyor. Her rapor aynı kelimeyle bitiyor.'],
  STATION: ['The lights go out one deck at a time. The crew survived Jupiter. They do not survive the station. In the morning, Case is the only heat signature on Europa.', 'Işıklar güverte güverte sönüyor. Mürettebat Jüpiter\'den sağ çıktı. İstasyondan çıkamıyor. Sabah Europa\'daki tek ısı izi Case.'],
  CLOUDS: ['The pod climbs out of Europa\'s shadow. On the radio, from very deep in Jupiter, Darren and Forrest are still talking to each other. They sound happy.', 'Kapsül Europa\'nın gölgesinden çıkıyor. Telsizde, Jüpiter\'in çok derinlerinden, Darren ve Forrest hâlâ birbirleriyle konuşuyor. Mutlu görünüyorlar.'],
  SEVENBACK: ['Pod 1 comes down in the Pacific with seven heat signatures. Odyssey 9 had a crew of six. The rescue team counts them twice.', 'Kapsül 1 yedi ısı iziyle Pasifik\'e iniyor. Odyssey 9\'un mürettebatı altı kişiydi. Kurtarma ekibi onları iki kez sayıyor.'],
  SILENT: ['The pod is found in 2012, drifting. Its recorder ran for five months. It recorded nothing at all: not breathing, not knocking, not a single word.', 'Kapsül 2012\'de sürüklenirken bulunuyor. Kayıt cihazı beş ay çalışmış. Hiçbir şey kaydetmemiş: ne nefes, ne vuruş, ne tek bir kelime.']
};
J.P_JFIN = {
  crew: 'case', cam: 16, date: '29.08.2011', clock: [7, 25], amb: 'station', place: 'Europa',
  cardT: [['The Last Decision', 'Son Karar'], ['Lab B · the ice core', 'Lab B · buz çekirdeği'], ['29 August 2011 · 07:25', '29 Ağustos 2011 · 07:25']],
  helpT: ['Go to the ice core in Lab B and decide: turn Joe\'s key in its keyhole, leave now in a pod, or stay and look for the voices.', 'Lab B\'deki buz çekirdeğine git ve karar ver: Joe\'nun anahtarını anahtar deliğinde çevir, hemen kapsülle ayrıl ya da kal ve sesleri ara.'],
  bridge: ['07:25. The ice core in Lab B has a red keyhole in it. It is beating like a heart.', '07:25. Lab B\'deki buz çekirdeğinde kırmızı bir anahtar deliği var. Kalp gibi atıyor.'],
  build(L) { stationJ(L); },
  setup(L) { P.fl = true; },
  stages: [
    async (L) => {
      LV.setPos(L.at(22, 9)[0], L.at(22, 9)[1], 0);
      const [x, z] = L.core; await walkTo(L, 'Go to the ice core in Lab B', 'Lab B\'deki buz çekirdeğine git', x, z + 1.6, 2.2);
      for (let i = 0; i < 7; i++) { LV.knock(x, z, 1); await L.wait(.5); }
      const alive = CREW5.filter(id => !dead(id)).map(id => J.CREW[id].short);
      J.ui.toast(T('Still with you: ', 'Hâlâ yanında: ') + (alive.length ? alive.join(', ') : T('nobody', 'kimse')), 4);
      const k = await choose(['The last decision:', 'Son karar:'], [['Turn Joe\'s key in the ice', 'Joe\'nun anahtarını buzda çevir'], ['Leave now, in a pod', 'Hemen bir kapsülle ayrıl'], ['Stay and look for the voices', 'Kal ve sesleri ara']]);
      RT.flag('jFinal', ['LOCK', 'LEAVE', 'STAY'][k]);
    },
    async (L) => {
      const e = J.ending2(), F = RT.f('jFinal'); RT.flag('ending2', e);
      const [x, z] = L.core;
      if (F === 'LOCK') {
        await use(L, x, 1.45, z + .9, 'Turn the key (hold)', 'Anahtarı çevir (basılı tut)', { hold: 2, r: 2.6 });
        A.thud(.8); A.jingle(.5); P.shake = .5; if (L.coreMat) { L.coreMat.color.setRGB(.05, .05, .05); L.coreMat = null; }
      } else if (F === 'LEAVE') {
        const [dx, dz] = L.at(3, 9); await walkTo(L, 'Run for the dock', 'Kenetlenme bölmesine koş', dx, dz, 2.6);
        A.door(.6); A.boom(.5); P.shake = .5;
      } else {
        for (const l of L.lights) if (!l.always) l.i *= .3;
        for (let i = 0; i < 7; i++) { LV.knock(...L.at(10, 9), 1); await L.wait(.6); }
        if (e === 'STATION') for (const id of CREW5) if (!dead(id) && L.crew[id]) { L.crew[id].hide(); kill(id, 'S'); A.shriek(.25, (Math.random() - .5)); await L.wait(1.2); }
      }
      if (e === 'SILENT' || e === 'NEWCREW') for (const id of CREW5) if (!dead(id)) kill(id, 'S');
      if (e === 'FORTYONE') for (const id of ['parappa', 'mateo']) if (!dead(id)) kill(id, 'J');
      if (e === 'CLOUDS') for (const id of ['darren', 'forrest']) if (!dead(id)) kill(id, 'J');
      await L.wait(1.5);
      await J.ui.fade(1, 1.2);
      const byWhere = (w) => CREW5.filter(id => RT.f('dead_' + id) === w).map(id => J.CREW[id].short);
      const dj = byWhere('J'), ds = byWhere('S');
      const tally = (dj.length ? T('Died on Jupiter: ', 'Jüpiter\'de öldü: ') + dj.join(', ') + '. ' : '') + (ds.length ? T('Died on the station: ', 'İstasyonda öldü: ') + ds.join(', ') + '.' : '');
      J.save.endings = J.save.endings || {}; J.save.endings[e] = 1; J.saveNow();
      await J.ui.card(T('ENDING · JUPITER', 'SON · JÜPİTER'), T(...J.ENDINGS[e]), T(...EPI[e]), tally, J.auto ? .4 : 9);
    }
  ]
};
})();
