'use strict';
/* Jupiter 2011: Room Tone, scenes 07–12. */
(() => {
const G = J.G, P = G.P, A = J.A, RT = J.RT, $ = J.$, T = J.tx;
const say = (L, who, en, tr, ch, dur) => RT.say(L, who, en, tr, ch, dur);
const ix = (L, x, y, z, en, tr, fn, o = {}) => L.interact(x, y, z, () => T(en, tr), fn, Object.assign({ r: 2.2 }, o));
const wp = (o) => { const v = new THREE.Vector3(); o.getWorldPosition(v); return v; };
const near = (x, z, r) => Math.hypot(P.x - x, P.z - z) < r;
RT.yawTo = (x, z, tx, tz) => Math.atan2(x - tx, z - tz);
RT.setClock = (L, h, m, s = 0) => { L.clock = [h, m, s]; G.t0 = J.T; G.drawHud(true); };
RT.off = (L, re) => L.ints.forEach(it => { try { if (re.test(it.label())) it.on = false; } catch (e) { } });
// the recorder rewinds: picture rolls, a falling whine, then the moment again
RT.rewind = async (L) => {
  P.frozen = true; A.tone(1500, .9, 'sawtooth', .07, 0, 140); A.static(.8, .18); J.post.uGl.value = .8; RT.roll();
  await J.ui.fade(1, .35); J.post.uGl.value = 0; P.frozen = false;
};

/* ---------- a Kei: drawn to sound, hears footsteps, never chases what it cannot hear ---------- */
RT.kei = (L, x, z, o = {}) => {
  const m = J.makeKei(o.scale || 1.15); L.root.add(m.root);
  const k = { m, x, z, yaw: o.yaw || 0, state: 'listen', target: null, spd: 0, home: [x, z, o.yaw || 0], sndT: 2.5, huntT: 0, on: true };
  const dif = () => ({ easy: [.85, 2.4], normal: [1.2, 3.4], hard: [1.6, 4.4] })[J.set.diff] || [1.2, 3.4];
  k.place = (x, z, yaw) => { k.x = x; k.z = z; k.yaw = yaw === undefined ? k.yaw : yaw; k.target = null; k.state = 'listen'; k.huntT = 0; };
  k.step = (tx, tz, sp, dt) => {
    let gx = tx, gz = tz;
    if (!J.los(k.x, 1.1, k.z, tx, 1.1, tz)) {
      const f = L.flow(tx, tz);
      if (f) {
        const [cx, cz] = L.cellOf(k.x, k.z), here = f[cz * L.gw + cx]; let best = null, bd = 1e9;
        for (const [a, b] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) { const nx = cx + a, nz = cz + b; if (nx < 0 || nz < 0 || nx >= L.gw || nz >= L.gh) continue; const d = f[nz * L.gw + nx]; if (d >= 0 && d < bd) { bd = d; best = [nx, nz]; } }
        if (best && (here < 0 || bd < here)) { const c = L.at(best[0], best[1]); gx = c[0]; gz = c[1]; }
      }
    }
    const dx = gx - k.x, dz = gz - k.z, d = Math.hypot(dx, dz);
    if (d > .04) { const s = Math.min(d, sp * dt); k.x += dx / d * s; k.z += dz / d * s; k.yaw += J.angDiff(k.yaw, Math.atan2(dx, dz)) * Math.min(1, dt * 6); k.spd = sp; } else k.spd = 0;
    return Math.hypot(tx - k.x, tz - k.z);
  };
  // what it can hear of the player this frame
  k.hears = () => {
    if (L.hidden || P.frozen) return false;
    const d = Math.hypot(P.x - k.x, P.z - k.z), [, hr] = dif(), mv = Math.hypot(P.vx || 0, P.vz || 0), run = mv > 3.2;
    return d < 2.2 || (mv > .4 && d < hr * (run ? 2 : 1));
  };
  L.every((dt) => {
    if (!k.on) { m.root.visible = false; return; }
    m.root.visible = true;
    const [sp] = dif();
    k.spd = 0;
    if (k.state === 'hunt') { k.huntT -= dt; k.step(P.x, P.z, sp * 1.45, dt); if (k.huntT <= 0 && !k.hears()) k.state = k.target ? 'go' : 'listen'; }
    else if (k.target) { const r = k.step(k.target[0], k.target[1], sp, dt); k.state = r < .25 ? 'arrived' : 'go'; }
    else if (k.state === 'return') { if (k.step(k.home[0], k.home[1], sp * .8, dt) < .3) { k.state = 'listen'; } }
    if (k.state !== 'hunt' && k.hears()) { k.state = 'hunt'; k.huntT = 4; A.kies({ seg: 'B', x: k.x, z: k.z, vol: .8, filter: 'none', rate: 1.05, label: T('it heard you', 'seni duydu') }); }
    // doors open for it
    for (const d of L.doors) if (!d.locked && !d.keepShut) d.forceOpen = Math.hypot(d.x - k.x, d.z - k.z) < 2.6;
    m.root.position.set(k.x, 0, k.z); m.root.rotation.y = k.yaw; m.anim(dt, k.spd > .1);
    if (k.state === 'arrived' || k.state === 'listen') m.head.rotation.x = Math.sin(J.T * .8) * .15;
    // its signature: the recording, through the ship
    k.sndT -= dt;
    if (k.sndT <= 0) {
      const c = J.cam.position, see = J.los(c.x, c.y, c.z, k.x, 1.6, k.z);
      A.kies({ seg: Math.random() < .55 ? 'A' : 'B', x: k.x, z: k.z, range: 26, vol: .75, filter: see ? 'none' : 'vent', muffled: !see, rate: J.rnd(.94, 1.04), label: see ? T('the Kei', 'Kei') : T('through the vents', 'menfezlerden') });
      k.sndT = J.rnd(4.5, 7.5);
    }
  });
  return k;
};

/* ---------- the galley CCTV (thumbnail on the forward wall) ---------- */
const camView = (x, t, live) => {   // t: minutes after 07:11
  x.fillStyle = '#0d110d'; x.fillRect(0, 0, 320, 240);
  x.fillStyle = '#2e322e'; x.fillRect(0, 0, 320, 150); x.fillStyle = '#1e221e'; x.fillRect(0, 150, 320, 90);
  x.fillStyle = '#4c5050'; x.fillRect(170, 140, 120, 12); x.fillRect(226, 152, 8, 50);   // table
  x.fillStyle = '#585e62'; x.fillRect(36, 66, 86, 66);                                    // cupboard
  const ajar = t < .6;
  x.fillStyle = '#121212'; x.fillRect(38, 68, 82, ajar ? 9 : 3);
  if (ajar) { x.fillStyle = '#d42018'; x.fillRect(114, 71, 3, 3); }                        // the pinprick of red at the door's edge
  x.fillStyle = '#b8b8b0'; x.fillRect(70, 112, 18, 3);
  const mm = 11 + Math.floor(t), ss = Math.floor((t % 1) * 60);
  RT.font(x, 10, '#e8e2d0'); x.fillText('GALLEY CAM 2   29.08.2011  07:' + String(mm).padStart(2, '0') + ':' + String(ss).padStart(2, '0'), 6, 6);
  x.fillText(live ? T('LIVE', 'CANLI') : T('REVIEW', 'GERİ SARMA'), 6, 20);
};

/* ======================================================================
   SCENE 07 · The second tapping · 29 August · 07:11–07:27 · the lander
   ====================================================================== */
const CUPS = [0, 1, 3, 4];   // the chipped blue one stays with Joe
const CUT = [[7, 13], [7, 15], [7, 17], [7, 20]];
J.SCENES.push({
  n: 7, title: ['07:11', '07:11'], date: '29.08.2011', clock: [7, 11, 0], place: ['Odyssey 9 · docked at Europa Station', 'Odyssey 9 · Europa İstasyonu\'na kenetli'], amb: 'ship',
  build(L) {
    RT.ship(L, {}); RT.exterior(L, 'europa');
    const s = L.s;
    L.joe = RT.npc(L, 'joe', .6, 19.4, Math.PI, { mode: 'sit', y: -.3, dress: 'shirt', redThread: true });
    L.darren = RT.npc(L, 'darren', -.5, 19.4, Math.PI, { mode: 'sit', y: -.3, dress: 'shirt' });
    L.mateo = RT.npc(L, 'mateo', 1.6, 18.4, -Math.PI / 2, { mode: 'sit', y: -.3, dress: 'suit' });
    L.parappa = RT.npc(L, 'parappa', 1.5, 19.35, -Math.PI * .78, { mode: 'sit', y: -.3, dress: 'shirt' });
    for (const [x, z] of [[.6, 19.4], [-.5, 19.4], [1.6, 18.4], [1.5, 19.35]]) J.rtp.galleySeat(L.root).position.set(x, 0, z);
    L.deck = J.rtp.deck(L.root); L.deck.position.set(1.2, .82, 18.6);
    L.spoon = J.box(.02, .012, .14, J.col(0xd8d8d0, { spec: 0xffffff, shin: 60 }), 0, .9, 0, s.cupboard.g);
    L.thumb = J.rtp.screen(L.root, .5, .38, 160, 120); L.thumb.m.position.set(-4.5, 1.72, 12.53);
    L.camT = 0; L.every((dt) => { L.camT = Math.min(15, L.camT + dt / 20); L.thumb.draw((x, w, h) => { x.save(); x.scale(w / 320, h / 240); camView(x, L.flags.clipped ? 15 : 0, true); x.restore(); }); });
    const n = L.flags.clipped || 0;
    for (let i = 0; i < n; i++) s.cups[CUPS[i]].position.set(...s.rackSlots[i]);
    if (n >= 4) { s.chipped.visible = false; s.cups[5].visible = false; L.parappa.hide(); L.deck.position.set(s.stool.position.x, .55, s.stool.position.z); L.mateo.hide(); L.darren.hide(); }
  },
  stages: [
    async (L) => {
      const s = L.s;
      RT.setPos(-2.4, 15.2, Math.PI * .9);
      L.obj(T('Clip the cups into the rack (0/4)', 'Bardakları rafa tak (0/4)'), () => L.carry === undefined ? [0, 1, 18.05] : s.rackSlots[L.flags.clipped || 0]);
      // the galley monitor: one live frame at 07:11 that will matter later
      ix(L, -4.5, 1.72, 12.6, 'Look at the galley monitor', 'Mutfak monitörüne bak', async () => {
        await RT.overlay((x) => { camView(x, (L.flags.clipped || 0) ? 4 : 0, true); RT.font(x, 9); if (!L.flags.clipped) x.fillText(T('E: TAG THIS FRAME   Q: leave', 'E: BU KAREYİ İŞARETLE   Q: çık'), 6, 226); else x.fillText(T('Q: leave', 'Q: çık'), 6, 226); },
          (dt, st) => { if (L.autoOn && J.autoTag === 'EARLY') J.pressed.KeyE = true; if (J.pressed.KeyE && !L.flags.clipped) { RT.flag('tag', 'EARLY'); A.tone(1500, .08, 'square', .1); J.ui.toast(T('Frame 07:11 tagged: something at the cupboard door.', '07:11 karesi işaretlendi: dolap kapağında bir şey var.'), 3.5); st.end(); } if (J.pressed.KeyQ || J.pressed.Escape) st.end(); });
      }, { r: 2.4, cond: () => L.stage === 0 });
      if (!L.flags.tagSet) { L.flags.tagSet = 1; RT.flag('tag', 'REWIND'); }
      RT.cupStage(L, 1);
      await L.until(() => (L.flags.clipped || 0) >= 1);
      // 07:15: Joe's chosen eight seconds come back from Earth as a return receipt
      await say(L, 'joe', 'Receipt. A month late, but they got it.', 'Alındı. Bir ay gecikmeyle, ama ulaşmış.', 'ROOM', 2);
      RT.playback(true); J.ui.toast(T('RETURN RECEIPT · delivered 07:14', 'ALINDI BİLDİRİMİ · 07:14\'te teslim'), 3); await RT.playJoe(L, RT.f('joeCut'), 'TAPE'); RT.playback(false);
      L.joe.pose = (m) => { m.head.rotation.x = .25; };
    },
    async (L) => {
      const s = L.s, cb = s.cupboard;
      L.joe.pose = null;
      RT.cupStage(L, 2);
      await L.until(() => (L.flags.clipped || 0) >= 2);
      L.obj('', null);
      // 07:19: a spoon taps twice inside the shut cupboard
      const tap = (radio) => { const [v, p] = A.at(-7.25, 19.6, 16); A.spoon(.3 * (radio ? .6 : v), radio ? 0 : p, !radio); setTimeout(() => A.spoon(.3 * (radio ? .6 : v), radio ? 0 : p, !radio), 420); if (radio) A.nz(.9, .025, 2400, 1); };
      tap(false); await L.wait(2);
      L.obj(T('Something taps inside the shut cupboard. Open it.', 'Kapalı dolabın içinde bir şey vuruyor. Aç.'), [-7.0, 1.2, 19.6]);
      let st = 0;
      ix(L, -6.95, 1.2, 19.6, 'Open the cupboard', 'Dolabı aç', async () => { for (let i = 0; i <= 20; i++) { cb.door.rotation.x = i / 20 * 1.45; await L.wait(1 / 60); } A.door(.15); st = 1; }, { once: true, r: 2.2 });
      await L.until(() => st === 1);
      L.obj(T('Take the spoon and set it on the table', 'Kaşığı al ve masaya bırak'), [-6.95, 1.0, 19.6]);
      ix(L, -6.95, 1.05, 19.6, 'Take the spoon', 'Kaşığı al', () => { L.spoon.visible = false; RT.hands('object'); st = 2; L.obj(T('Set the spoon on the table', 'Kaşığı masaya bırak'), [0, 1, 18.4]); }, { once: true, r: 2.2 });
      await L.until(() => st === 2);
      ix(L, 0, .9, 18.3, 'Set the spoon on the table', 'Kaşığı masaya bırak', () => { RT.hands(null); const sp = J.box(.02, .012, .14, J.col(0xd8d8d0), -.2, .835, 18.3, L.root); sp.rotation.y = .4; A.spoon(.15); st = 3; }, { once: true, r: 2.4 });
      await L.until(() => st === 3);
      L.obj(T('Close the cupboard', 'Dolabı kapat'), [-6.95, 1.2, 19.6]);
      ix(L, -6.95, 1.2, 19.6, 'Close the cupboard', 'Dolabı kapat', async () => { for (let i = 20; i >= 0; i--) { cb.door.rotation.x = i / 20 * 1.45; await L.wait(1 / 60); } A.thud(.25); st = 4; }, { once: true, r: 2.2 });
      await L.until(() => st === 4);
      await L.wait(1.4);
      // it taps again, although the spoon is on the table
      let common = true, nearOn = false;
      tap(true); J.ui.say('', T('(two spoon taps)', '(iki kaşık vuruşu)'), 2, 'COMMON');
      await L.wait(1.2);
      await say(L, 'darren', 'That\'s not the spoon. The spoon\'s on the table.', 'Bu kaşık değil. Kaşık masada.', 'ROOM', 4);
      const keys = s.radioG.keys; keys[0].set(true);
      let tt = 1;
      L.every((dt) => { if (L.stage !== 1 || !common) return; tt -= dt; if (tt <= 0) { tt = 5.5; tap(true); J.ui.say('', T('(two spoon taps)', '(iki kaşık vuruşu)'), 2, 'COMMON'); } });
      L.obj(T('Galley radio: switch to NEAR, the microphone by the cupboard', 'Mutfak telsizi: YAKIN hattına geç (dolabın yanındaki mikrofon)'), [-3.2, 1.35, 12.7]);
      const kp = keys.map(k => wp(k.key));
      L.interact(kp[0].x, kp[0].y, kp[0].z, () => common ? T('Switch COMMON off', 'ORTAK\'ı kapat') : T('Switch COMMON on', 'ORTAK\'ı aç'), () => {
        common = !common; keys[0].set(common); A.switchK();
        if (!common) J.ui.toast(T('With COMMON off, the second tapping stops.', 'ORTAK kapanınca ikinci tıkırtı da duruyor.'), 3.5);
      }, { r: 1.8 });
      L.interact(kp[1].x, kp[1].y, kp[1].z, () => nearOn ? T('NEAR (on the cupboard pickup)', 'YAKIN (dolap mikrofonu)') : T('Switch NEAR on: the pickup by the cupboard', 'YAKIN\'ı aç: dolabın yanındaki mikrofon'), () => {
        if (nearOn) return; nearOn = true; keys[1].set(true); A.switchK(); common = false; keys[0].set(false);
        A.kies({ seg: 'B', x: -7.25, z: 19.6, range: 14, vol: .6, filter: 'metal', rate: .8, label: T('inside the cupboard, through metal', 'dolabın içi, metalin arkasından') });
        J.ui.toast(T('On NEAR: something metal is scraping inside the cupboard.', 'YAKIN\'da: dolabın içinde metal bir şey sürtünüyor.'), 5);
        let i = 0; const iv = setInterval(() => { i++; cb.handle.scale.x = 1 + i * .06; if (i > 20 || L.dead) clearInterval(iv); }, 50);
      }, { r: 1.8 });
      RT.hint(L, 30, () => !nearOn, () => J.ui.toast(T('The radio has a NEAR switch: the microphone right by the cupboard.', 'Telsizde bir YAKIN düğmesi var: dolabın hemen yanındaki mikrofon.'), 4));
      await L.until(() => !common && nearOn);
      await L.wait(3);
    },
    async (L) => {
      const s = L.s;
      RT.cupStage(L, 4);
      const ev = { c3: false };
      await L.until(() => (L.flags.clipped || 0) >= 3);
      await say(L, 'forrest', 'Everyone on the bridge at seven-thirty. We pack up the mast last.', 'Yedi buçukta herkes köprüde. Direği en son toplarız.', 'PA', 3);
      await L.until(() => (L.flags.clipped || 0) >= 4);
      L.obj('', null);
      // 07:26
      const d = L.darren; d.mode = 'idle'; await d.go(6.4, 16.3, 1.6); d.yaw = Math.PI / 2;
      await say(L, 'darren', 'There\'s something red out by the mast. Like the head of a key.', 'Direğin orada kırmızı bir şey var. Anahtar başı gibi.', 'ROOM', 3.5);
      J.ui.toast(T('Seven shadows cross the galley floor. There are only six of you aboard.', 'Mutfak zemininden yedi gölge geçiyor. Oysa gemide altı kişisiniz.'), 4);
      L.light(6, 2.2, 16.3, 0xff3020, .7, 9, { always: true });
      await L.wait(2.5);
      J.ui.toast(T('Joe quietly pockets his chipped blue mug.', 'Joe çatlak mavi kupasını sessizce cebine koyuyor.'), 4);
      s.chipped.visible = false; A.nz(.05, .12, 3000, 2);
      const m = L.mateo; m.mode = 'idle'; L.deck.position.set(s.stool.position.x, .55, s.stool.position.z); A.clip(.2);
      J.ui.toast(T('Mateo leaves his tape player on the stool and heads out to the mast.', 'Mateo kaset çalarını taburenin üstüne bırakıp direğe çıkıyor.'), 4);
      m.path([[1.2, 22], [0, 26]], 1.6).then(() => m.hide());
      s.cups[5].visible = false; const pp = L.parappa; pp.mode = 'idle'; pp.yOff = 0;
      say(L, 'parappa', 'I\'m taking my cup down to the pod bay. The starters want warming up.', 'Bardağımı kapsül bölmesine götürüyorum. Marş motorlarının ısınması lazım.', 'ROOM', 3.5);
      pp.path([[1.2, 22], [1.2, 31.2], [1.25, 34]], 1.6).then(() => pp.hide());
      d.path([[0, 22], [0, 27]], 1.4).then(() => d.hide());
      await L.wait(2.5);
      if (RT.f('tag') === 'EARLY') await say(L, 'joe', 'You caught the cupboard door moving at 07:11. I\'m pulling that frame.', 'Dolap kapağının 07:11\'de kıpırdadığını yakalamışsın. O kareyi alıyorum.', 'ROOM', 4);
      else {
        L.obj(T('Rewind the galley monitor and find what Joe is looking at', 'Mutfak monitörünü geri sar ve Joe\'nun neye baktığını bul'), [-4.5, 1.72, 12.6]);
        let found = false, t = 15;
        ix(L, -4.5, 1.72, 12.6, 'Rewind the galley monitor', 'Mutfak monitörünü geri sar', async () => {
          await RT.overlay((x) => { camView(x, t, false); RT.font(x, 9); x.fillText(T('A/D: scrub   E: mark the frame   Q: leave', 'A/D: sar   E: kareyi işaretle   Q: çık'), 6, 226); },
            (dt, st) => { if (L.autoOn) { found = true; st.end(); return; } if (J.keys.KeyA) t = Math.max(0, t - dt * 4); if (J.keys.KeyD) t = Math.min(15, t + dt * 4); if (J.pressed.KeyE) { if (t < .6) { found = true; st.end(); } else A.tone(300, .1, 'square', .08); } if (J.pressed.KeyQ || J.pressed.Escape) st.end(); });
        }, { r: 2.4 });
        RT.hint(L, 45, () => !found, () => J.ui.toast(T('All the way back: 07:11.', 'En başa kadar: 07:11.'), 3));
        await L.until(() => found);
        RT.off(L, /monitor|monitörünü/);
        await say(L, 'joe', 'Look at the time on the door. Nine minutes it\'s been in here with us.', 'Kapıdaki saate bak. Dokuz dakikadır burada, bizimle.', 'ROOM', 4);
      }
      L.obj('', null);
      // the speaker, in Joe's own voice
      await L.wait(1);
      const [v, p] = A.at(-1, 15.5, 14); A.radio();
      J.ui.say('JOE', T('I miss the cupboard banging shut.', 'Dolabın çarparak kapanmasını özledim.'), 3, 'PA'); J.ui.scope(p, T('galley speaker', 'mutfak hoparlörü'));
      const j = L.joe; j.pose = (mm) => { mm.shR.rotation.x = -2.3; mm.elR.rotation.x = -1.9; };
      await L.wait(2.4);
      J.ui.toast(T('The real Joe puts a finger to his lips.', 'Gerçek Joe parmağını dudaklarına götürüyor.'), 3);
      await L.wait(1.8);
      const cb = s.cupboard; A.tone(80, 4, 'sawtooth', .03, -.6, 55, .5);
      for (let i = 0; i <= 120; i++) { cb.door.rotation.x = i / 120 * 1.45; cb.bulb.visible = Math.random() > .2; await L.wait(1 / 30); }
      A.kies({ seg: 'A', x: -7.25, z: 19.6, range: 18, vol: .7, filter: 'metal', rate: .92, label: T('the cupboard', 'dolap') });
      await L.wait(1.5);
      await J.ui.fade(1, .5);
      await J.ui.card('', T('CONTINUED', 'DEVAM EDİYOR'), '', '', 1.6);
      await J.ui.fade(0, .4);
    },
    async (L) => {
      const s = L.s, cb = s.cupboard;
      cb.door.rotation.x = 1.45; s.chipped.visible = false; L.mateo.hide(); L.darren.hide();
      L.deck.position.set(s.stool.position.x, .55, s.stool.position.z);
      const j = L.joe; j.pose = null; j.x = .2; j.z = 18.9; j.yaw = 0; j.mode = 'sit'; j.yOff = -.55;
      const start = () => { RT.setPos(-3.2, 13.7, 0); };
      start();
      // a Keis from the station stands in the T. Like every Keis it goes where it HEARS something: the speakers, or your feet.
      const dif = ({ easy: [2.5, .75], normal: [3.5, 1], hard: [5, 1.2] })[J.set.diff] || [3.5, 1];
      const K = L.kei = L.spawn('keis', .6, 31.1, { yaw: Math.PI, sight: dif[0], invuln: true, ttl: 0, patrol: [[.6, 31.1]], spdMul: dif[1] });
      K.state = 'wander';
      L.locker(-7.15, 16.4, Math.PI / 2);   // a crew locker in the galley: E to hide
      const keys = s.radioG.keys; keys.forEach(k => k.set(false));
      let spk = 'OFF', won = false, count = 10, cT = 0, said = false;
      const TGT = { GALLEY: [-2.2, 14.6], COCKPIT: [.4, 6.2] };
      const spkPos = { GALLEY: [-1, 15.5], COCKPIT: [.4, 6.2] };
      J.ui.toast(T('A Keis is standing at the T junction. It hasn\'t seen you yet.', 'T kavşağında bir Keis duruyor. Seni henüz görmedi.'), 4.5);
      await say(L, 'joe', 'Send it somewhere we aren\'t. And kill your lamp, it sees the light.', 'Onu bizim olmadığımız bir yere gönder. Feneri de kapat, ışığı görüyor.', 'ROOM', 4);
      L.obj(T('Get past the T to the camera room. The galley radio can play your countdown through another speaker.', 'T\'yi geçip kamera odasına ulaş. Mutfak telsizi geri sayımını başka bir hoparlörden çalabilir.'), [-3.2, 1.35, 12.7]);
      const kp = wp(keys[2].key);
      L.interact(kp.x, kp.y, kp.z, () => T('Speaker: ', 'Hoparlör: ') + ({ OFF: T('OFF', 'KAPALI'), GALLEY: T('GALLEY', 'MUTFAK'), COCKPIT: T('COCKPIT', 'KOKPİT') })[spk] + T('  (next)', '  (sonraki)'), () => {
        spk = spk === 'OFF' ? 'GALLEY' : spk === 'GALLEY' ? 'COCKPIT' : 'OFF'; keys[2].set(spk !== 'OFF'); A.switchK(); count = 10; cT = .3;
        L.goal(spk === 'COCKPIT' ? null : [-3.2, 1.35, 12.7]);
      }, { r: 1.9 });
      // the speaker counts in your own voice, and the Keis hears it
      L.every((dt) => {
        if (spk === 'OFF' || won) return; cT -= dt; if (cT > 0) return; cT = 1.15;
        const words = [['Ten.', 'On.'], ['Nine.', 'Dokuz.'], ['Eight.', 'Sekiz.'], ['Seven.', 'Yedi.'], ['Six.', 'Altı.'], ['Five.', 'Beş.'], ['Four.', 'Dört.'], ['Three.', 'Üç.'], ['Two.', 'İki.'], ['One.', 'Bir.']];
        const w = words[10 - count]; count = count <= 1 ? 10 : count - 1;
        const sp = spkPos[spk], [v, p] = A.at(sp[0], sp[1], 22);
        A.nz(.2, .05 * v, 1900, 1.4, p); A.tone(190, .18, 'triangle', .03 * v, p);
        G.noise(TGT[spk][0], TGT[spk][1], 60);
        J.ui.say('CASE', T(...w), 1.1, 'PA'); if (count === 9) J.ui.scope(p, spk === 'GALLEY' ? T('galley speaker', 'mutfak hoparlörü') : T('cockpit speaker', 'kokpit hoparlörü'));
      });
      let crossed = false;
      L.every(() => {
        if (won || !K.alive) return;
        if (!crossed && K.z < 10.4) { crossed = true; J.ui.toast(T('It has gone through the round hatch, toward your voice.', 'Yuvarlak kapaktan geçti, senin sesine doğru.'), 3.5); L.goal([-8.75, 1.2, 33.6]); }
        if (crossed && K.z > 11.5) crossed = false;
        if (!said && spk === 'GALLEY' && Math.hypot(K.x - TGT.GALLEY[0], K.z - TGT.GALLEY[1]) < 2.5 && Math.hypot(P.x - K.x, P.z - K.z) < 4.5 && !P.hidden) { said = true; say(L, 'case', 'It went to the speaker, even with me standing here.', 'Ben burada dururken bile hoparlöre gitti.', 'ROOM', 3.5); }
      });
      RT.hint(L, 45, () => spk === 'OFF' && !won, () => say(L, 'joe', 'It listens. Give it your voice somewhere else.', 'Dinliyor. Sesini ona başka bir yerde ver.', 'ROOM', 3.5));
      RT.hint(L, 90, () => !won, () => say(L, 'joe', 'Put your count in the cockpit, stand still and let it go through. Or hide in the locker while it comes to the galley.', 'Sayımını kokpite ver, kıpırdama, geçip gitsin. Ya da mutfağa gelirken dolaba saklan.', 'ROOM', 5));
      // test hook (autoplay)
      L.auto = () => { if (spk !== 'COCKPIT') { spk = 'COCKPIT'; keys[2].set(true); return true; } if (crossed) { RT.setPos(-8.75, 32.4, 0); } return true; };
      // out: the camera room door, off the T
      await L.until(() => near(-8.75, 32.6, 1.5) && Math.hypot(K.x - P.x, K.z - P.z) > 2.5);
      won = true;
      A.setAmb(null); keys[2].set(false);
      K.state = 'script'; K.alive = false; K.m.root.visible = false; G.clearFear();
      await L.wait(1.2);
      J.ui.say('CASE', T('Here.', 'Burada.'), 2.4, 'ROOM'); J.ui.scope(0, T('behind you · your own voice', 'arkanda · kendi sesin'));
      A.tone(140, .25, 'triangle', .05, 0);
      await L.wait(2.6);
    }
  ]
});
// cups → rack; each clip is a cut forward in time
RT.cupStage = (L, upto) => {
  const s = L.s; L.cupMax = upto;
  const upd = () => L.obj(T('Clip the cups into the rack (', 'Bardakları rafa tak (') + (L.flags.clipped || 0) + '/4)', () => L.carry !== undefined ? s.rackSlots[L.flags.clipped || 0] : (() => { if ((L.flags.clipped || 0) >= L.cupMax) return null; const c = CUPS.find(ci => s.cups[ci].visible && s.cups[ci].position.z > 17.9); return c !== undefined ? [s.cups[c].position.x, 1, s.cups[c].position.z] : null; })());
  upd();
  if (L._cupInts) return; L._cupInts = true;
  CUPS.forEach((ci) => {
    const c = s.cups[ci];
    L.interact(c.position.x, .9, c.position.z, () => T('Take the cup', 'Bardağı al'), () => { L.carry = ci; c.visible = false; RT.hands('object'); upd(); }, { r: 2.2, cond: () => L.carry === undefined && c.visible && c.position.z > 17.9 && (L.flags.clipped || 0) < L.cupMax });
  });
  const rp = s.rackSlots;
  L.interact(rp[2][0], rp[2][1], rp[2][2], () => T('Clip the cup into the rack', 'Bardağı rafa tak'), async () => {
    const i = L.flags.clipped || 0, c = s.cups[L.carry]; c.visible = true; c.position.set(...rp[i]); L.carry = undefined; RT.hands(null); A.clip(.35);
    L.flags.clipped = i + 1; RT.roll(); RT.setClock(L, CUT[i][0], CUT[i][1], 0); upd();
  }, { r: 2.6, cond: () => L.carry !== undefined });
};
J.SCENES[6].resume = (L, stage) => { if (stage >= 1) { const n = L.flags.clipped || 0; RT.setClock(L, n ? CUT[n - 1][0] : 7, n ? CUT[n - 1][1] : 11, 0); } };

/* ======================================================================
   SCENE 08 · Both sides · 29 August · 07:27 · camera room and lab
   ====================================================================== */
const drawMon = (scr, kind, st) => scr.draw((x, w, h) => {
  x.fillStyle = kind === 'A' ? '#cfd2cc' : '#05070a'; x.fillRect(0, 0, w, h);
  if (kind === 'B') { x.fillStyle = '#d4a41e'; x.fillRect(0, h * .72, w, 3); for (let i = 0; i < 6; i++) x.fillRect(i * 30 + 6, h * .72, 2, 24); }
  const cx = w * .5, cy = h * .45;
  x.fillStyle = '#d9d5c9'; x.fillRect(cx - 18, cy - 10, 36, 50);                  // suit
  x.fillStyle = '#d9b52a'; x.fillRect(cx - 26, cy - 10, 10, 12); x.fillRect(cx + 16, cy - 10, 10, 12);   // yellow gussets
  x.fillStyle = '#e4e1d8'; x.fillRect(cx - 13, cy - 38, 26, 28); x.fillStyle = kind === 'A' ? '#5a3a26' : '#2a2620'; x.fillRect(cx - 8, cy - 30, 16, 12);
  if (kind === 'A' && st.resp === 'PENCIL') { x.fillStyle = '#f0eee6'; x.fillRect(cx - 20, cy - 4, 40, 28); x.fillStyle = '#000'; x.beginPath(); x.arc(cx, cy + 10, 8, 0, 7); x.fill(); x.strokeStyle = '#d4a41e'; x.lineWidth = 3; x.beginPath(); x.moveTo(cx - 14, cy - 2); x.lineTo(cx + 14, cy + 22); x.stroke(); }
  if (kind === 'A' && st.resp === 'LENS') { x.fillStyle = '#000'; x.fillRect(0, 0, w * .5, h); x.fillStyle = '#f4f2ea'; x.beginPath(); x.arc(w * .5, h * .5, h * .45, -1.2, 1.2); x.lineTo(w * .5, h * .5); x.fill(); }
  if (kind === 'B' && st.tap) { x.fillStyle = '#e8e2d0'; x.font = '12px monospace'; x.fillText('tap tap', cx + 22, cy); }
  x.fillStyle = '#e8e2d0'; x.font = '10px monospace'; x.fillText(kind === 'A' ? 'LAB CAM 1  07:21' : 'RAIL CAM 3  07:21', 4, 4 + 8);
  if (st.fog && kind === 'A') { x.fillStyle = 'rgba(220,226,230,.85)'; x.fillRect(0, 0, w, h); }
});
J.SCENES.push({
  n: 8, title: ['Two Darrens', 'İki Darren'], date: '29.08.2011', clock: [7, 21, 0], place: ['Odyssey 9 · the camera room and the lab', 'Odyssey 9 · kamera odası ve laboratuvar'], amb: 'ship',
  build(L) {
    RT.ship(L, {}); RT.exterior(L, 'europa');
    L.joe = RT.npc(L, 'joe', -8.0, 38.4, Math.PI * .8, { helmet: true, visorUp: false, redThread: true });
    L.dIn = RT.npc(L, 'darren', -8.75, 47.6, Math.PI, { helmet: true, visorUp: true });
    L.dOut = RT.npc(L, 'darren', -13.7, 48.6, -Math.PI / 2, { helmet: true, ghost: true });
    L.hatch = L.doors.find(d => d.cx === 2 && d.cz === 17); if (L.hatch) { L.hatch.target = .55; L.hatch.keepShut = true; }
    const fm = new THREE.MeshBasicMaterial({ color: 0xdde4e8, transparent: true, opacity: 0, depthWrite: false });
    L.fogM = fm;
    for (const x of [-11.25, -6.25]) { const p = new THREE.Mesh(new THREE.PlaneGeometry(2.5, 1.6), fm); p.position.set(x, 1.7, 43.75); L.root.add(p); }
    L.pencilM = J.box(.03, .4, .02, J.col(0xd4a41e), 0, 0, 0, L.root); L.pencilM.visible = false;
    L.ms = { resp: null, tap: false, fog: false };
    L.every(() => { drawMon(L.s.monA, 'A', L.ms); drawMon(L.s.monB, 'B', L.ms); });
  },
  stages: [
    async (L) => {
      const S = L.s, ms = L.ms;
      RT.setPos(-10.7, 37.6, 0);
      await L.wait(.6);
      await say(L, 'darren', 'I\'ve got you. ...I\'ve got you.', 'Seni duyuyorum. ...Seni duyuyorum.', 'COMMON', 3);
      J.ui.toast(T('Monitor A: Darren inside the lab. Monitor B: a yellow suit on the outer rail. The hatch between you is drifting shut.', 'Monitör A: Darren laboratuvarın içinde. Monitör B: dış rayda sarı bir kıyafet. Aradaki kapak yavaşça kapanıyor.'), 6);
      L.obj(T('Two Darrens. Find the live one: hold the BOTH SIDES still to the lab window', 'İki Darren. Canlı olanı bul: BOTH SIDES karesini laboratuvar penceresine tut'), [-6.25, 1.6, 42.4]);
      let asked = false, sill = false;
      L.every((dt) => { if (L.hatch && L.stage === 0) L.hatch.target = Math.max(.32, L.hatch.target - dt * .004); });
      for (const wx of [-11.25, -6.25]) {
        ix(L, wx, 1.6, 42.4, 'Hold the BOTH SIDES still to the window', 'BOTH SIDES karesini cama tut', async () => {
          if (asked) return;
          RT.hands('object');
          const k = await G.choose(T('Ask for a new movement:', 'Yeni bir hareket iste:'), [T('SHOW THE PENCIL', 'KALEMİ GÖSTER'), T('COVER HALF THE LENS', 'MERCEĞİN YARISINI KAPAT')]);
          RT.hands(null); asked = true;
          J.ui.say('CASE', k === 0 ? T('Show the pencil.', 'Kalemi göster.') : T('Cover half the lens.', 'Merceğin yarısını kapat.'), 2, 'COMMON');
          await L.wait(1.2);
          ms.resp = k === 0 ? 'PENCIL' : 'LENS';
          L.dIn.pose = (m) => { m.shR.rotation.x = -1.6; m.elR.rotation.x = -.3; };
          if (k === 0) { L.pencilM.visible = true; L.pencilM.position.set(-8.6, 1.5, 47.25); L.pencilM.rotation.z = .8; }
          ms.tap = true; const [v, p] = A.at(-10.3, 35.1, 8); A.knuckle(.3, p, 2); setTimeout(() => ms.tap = false, 1600);
          J.ui.toast(T('Behind the glass, Darren does what you asked. The suit on monitor B just knocks twice again.', 'Camın ardında Darren istediğini yapıyor. B monitöründeki kıyafet ise yine sadece iki kez vuruyor.'), 6);
        }, { r: 2.6 });
      }
      ix(L, -8.75, 1.0, 42.4, 'Listen on NEAR at the sill', 'Pervazda YAKIN\'dan dinle', () => { sill = true; A.switchK(); A.nz(1.6, .12, 900, 3, 0, 'bandpass'); A.nz(1.2, .08, 2400, 2, 0, 'bandpass', .5); J.ui.toast(T('On NEAR you hear the hatch scraping shut, in sync with what you see.', 'YAKIN\'da kapağın kapanma sesi geliyor, gördüğünle aynı anda.'), 4); }, { r: 2.4, once: true });
      RT.hint(L, 30, () => !asked, () => { L.joe.pose = (m) => { m.shR.rotation.x = -1.5; m.elR.rotation.x = 0; }; L.joe.yaw = Math.PI; J.ui.toast(T('Joe points at the window.', 'Joe pencereyi gösteriyor.'), 3); });
      RT.hint(L, 60, () => !asked, () => L.obj(T('ASK FOR A NEW MOVEMENT (at the lab window)', 'YENİ BİR HAREKET İSTE (laboratuvar penceresinde)'), [-6.25, 1.6, 42.4]));
      await L.until(() => asked);
      await L.wait(3);
      L.joe.pose = null;
      await say(L, 'joe', 'There\'s seven. Case? Right here by my boots.', 'Yedi tane. Case? Tam botlarımın dibinde.', 'COMMON', 3.6);
      J.ui.toast(T('Seven red rings reflect in Joe\'s visor.', 'Joe\'nun vizöründe yedi kırmızı halka yansıyor.'), 4);
      const j = L.joe; j.mode = 'idle'; await j.go(-10.2, 36.2, 1.6); j.mode = 'sit'; j.yOff = -.5; j.yaw = Math.PI;
    },
    async (L) => {
      const ms = L.ms, d = L.dIn, h = L.hatch;
      L.obj('', null);
      if (L.joe.yOff > -.4) { L.joe.x = -10.2; L.joe.z = 36.2; L.joe.mode = 'sit'; L.joe.yOff = -.5; }
      await say(L, 'darren', 'Which way, Case?', 'Hangi yoldan, Case?', 'COMMON', 2);
      const k = await G.choose(T('How does Darren cross?', 'Darren nasıl geçsin?'), [T('INNER DOOR: through the drifting hatch', 'İÇ KAPI: kapanan kapaktan'), T('OUTER RAIL: out along the service rail', 'DIŞ RAY: dışarıdan, servis rayı boyunca')]);
      const cross = k === 0 ? 'INNER' : 'OUTER'; RT.flag('crossing', cross);
      if (cross === 'INNER') {
        d.pose = null; await d.go(-8.75, 45.3, 1.4);
        J.ui.toast(T('Darren jams half a pencil into the hatch track.', 'Darren kalemin yarısını kapı rayına sıkıştırıyor.'), 3.5);
        if (h) h.target = .2; await L.wait(1.8);
        A.pencilSnap(); if (h) h.target = 0; L.pencilM.visible = false;
        J.ui.toast(T('It holds for a second, then snaps. The hatch shuts.', 'Bir saniye dayanıyor, sonra kırılıyor. Kapak kapanıyor.'), 4.5);
        await L.wait(1.5);
        await say(L, 'darren', 'Tell Forrest I owe him a pencil.', 'Forrest\'a söyle, ona bir kalem borçluyum.', 'COMMON', 3.5);
      } else {
        d.pose = null; await d.go(-11.8, 49.2, 1.4); d.hide(); if (h) h.target = 0;
        J.ui.toast(T('Darren goes out along the rail. Joe\'s mug on his sleeve smashes against a post.', 'Darren dış raydan çıkıyor. Koluna taktığı Joe\'nun kupası bir direğe çarpıp kırılıyor.'), 5);
        A.nz(.3, .25, 3500, 2); A.tone(2200, .3, 'triangle', .08, -.3, 900);
        await L.wait(2);
        await say(L, 'darren', 'Sorry, Joe. Your mug\'s gone. Tea everywhere.', 'Kusura bakma Joe. Kupan gitti, her yer çay oldu.', 'COMMON', 3.5);
      }
      // fog over the window
      ms.fog = true;
      for (let i = 0; i <= 90; i++) { L.fogM.opacity = i / 90 * .88; await L.wait(1 / 30); }
      d.hide(); L.dOut.hide();
      await L.wait(1);
      const j = L.joe; j.mode = 'idle'; j.yOff = 0;
      J.ui.toast(cross === 'INNER' ? T('Joe takes his mug and heads for the station\'s pod hangar.', 'Joe kupasını alıp istasyonun kapsül hangarına gidiyor.') : T('Joe takes the pencil and heads for the station\'s pod hangar.', 'Joe kalemi alıp istasyonun kapsül hangarına gidiyor.'), 3.5);
      await j.path([[-8.75, 34.2], [-8.75, 31.4], [1.25, 31.4], [1.25, 34.6]], 2.0);
      J.ui.toast(T('He has kept Pod 2 for himself. It goes under the strap.', 'Kapsül 2\'yi kendine ayırmış. Onu kayışın altına bırakacak.'), 3);
      await L.wait(1);
      await say(L, 'darren', 'I\'m going across to the station camera room. Those monitors see everything.', 'İstasyonun kamera odasına geçiyorum. Oradaki monitörler her yeri görüyor.', 'COMMON', 3.5);
      await say(L, 'joe', 'I\'m right behind you. I\'ll hold the dock.', 'Hemen arkandayım. İskeleyi ben tutarım.', 'COMMON', 2.5);
      j.path([[1.25, 31.4], [-8.75, 31.4], [-8.75, 36]], 2.0).then(() => j.hide());
      L.obj(T('Go to the cockpit', 'Kokpite git'), [1.25, 1.2, 9]);
      await L.until(() => P.z < 28);
      await L.wait(.5);
    }
  ]
});

/* ======================================================================
   SCENE 09 · A chair facing the wall · 07:29 · cockpit and galley
   ====================================================================== */
const drawScr = (scr, lines, col = '#3cff7a', bg = '#04100a', size = 16) => scr.draw((x, w, h) => { x.fillStyle = bg; x.fillRect(0, 0, w, h); RT.font(x, size, col); lines.forEach((l, i) => x.fillText(l, 6, 4 + i * (size + 2))); });
J.SCENES.push({
  n: 9, title: ['A chair facing the wall', 'Duvara dönük bir koltuk'], date: '29.08.2011', clock: [7, 29, 0], place: ['The cockpit, undocking from the station', 'Kokpit, istasyondan ayrılış'], amb: 'ship',
  build(L) {
    RT.ship(L, {}); RT.exterior(L, 'europa');
    L.forrest = RT.npc(L, 'forrest', 1.3, 4.25, Math.PI, { mode: 'sit', y: -.26, helmet: true, visorUp: true });
    L.photo = RT.label(L, ['', '  ___/\\__   ', ' ~~~~~~~~~~ ', '  (dad)'], 1.0, 1.35, 3.25, 0, .22, .16, { tw: 96, th: 72, bg: '#c8b890', fg: '#2a2010', size: 12 }); L.photo.rotation.x = -.35; L.photo.rotation.z = -.12;
    L.deck = J.rtp.deck(L.root); L.deck.position.set(L.s.stool.position.x, .55, L.s.stool.position.z);
    L.mateo = RT.npc(L, 'mateo', 9.9, 16.3, -Math.PI / 2, { helmet: true }); L.mateo.yOff = .3;
    L.mateo.pose = (m) => { m.shR.rotation.x = -1.6; m.elR.rotation.x = -.2; };
    L.hatchLid = J.box(.9, .05, .9, J.col(0x3a3e42), L.s.hatch[0], .03, L.s.hatch[1], L.root);
    L.lift = 0;
    L.every((dt) => { if (L.lifting) { L.lift += dt; L.ext.position.y -= dt * Math.min(3, L.lift * .6); } });
  },
  stages: [
    async (L) => {
      const S = L.s, f = L.forrest;
      RT.setPos(-.3, 7.2, 0);
      drawScr(S.belts, [T('LIFT', 'KALKIŞ')], '#ffc040');
      L.lifting = true; const stop = A.loopOn('motor', .07); L.stopM = stop; P.shake = .3;
      await say(L, 'forrest', 'My dad still puts a ruler on every picture I send him. I used to tilt them just to give him a job.', 'Babam hâlâ yolladığım her fotoğrafa cetvel koyar. Ona iş çıksın diye onları eğri çekerdim.', 'CABIN', 5.5);
      await L.wait(.6);
      drawScr(S.belts, ['POD ARM FAILED', 'COCKPIT RELEASE REQUIRED'], '#ff4030', '#1a0404', 12);
      let al = true; const iv = setInterval(() => { if (!al || L.dead) return clearInterval(iv); A.beep(1100, .08); }, 700); L.alarm = () => { al = false; };
      await say(L, 'parappa', 'Pod bay to cockpit! The arm\'s jammed on my side. I need the cockpit release, now!', 'Kapsül bölmesinden kokpite! Kol benim tarafta sıkıştı. Kokpitten salmanız lazım, hemen!', 'SUIT', 4);
      await say(L, 'forrest', 'Pod arm. It wants a hand on the release in here.', 'Kapsül kolu. Burada salmaya bir el istiyor.', 'CABIN', 3);
      const k = await G.choose(T('Forrest is flying. The pod arm needs the cockpit release.', 'Forrest uçuyor. Kapsül kolu kokpitten salınmalı.'), [T('TAKE HELM', 'DÜMENİ AL'), T('WHAT DO YOU NEED?', 'NE LAZIM?')]);
      RT.flag('helm', k === 0 ? 'HELM' : 'ASK');
      if (k === 0) {
        // you hold the ship level; Forrest reaches over for the release
        RT.seat(-1.3, 0, 4.3, 0, .5, 1.18);
        J.ui.toast(T('A / D: hold the horizon level. The pod light only stays on while the ship is steady.', 'A / D: ufku düz tut. Kapsül ışığı yalnızca gemi sabitken yanık kalır.'), 5);
        let roll = .25, v = 0, steady = 0; const need = 4 * ({ easy: .6, normal: 1, hard: 1.5 })[J.set.diff], tol = .09 * RT.tol();
        await new Promise(res => {
          L.every((dt) => {
            if (steady >= need) return;
            v += (Math.sin(J.T * 1.3) * .25 + (Math.random() - .5) * .9) * dt; if (J.keys.KeyA) v += .9 * dt; if (J.keys.KeyD) v -= .9 * dt; v *= .97; roll = J.clamp(roll + v * dt * 2, -.6, .6);
            P.roll = roll * .6; L.ext.rotation.z = -roll;
            const ok = Math.abs(roll) < tol; if (ok) steady += dt; else steady = Math.max(0, steady - dt * .5);
            drawScr(S.belts, [ok ? T('POD LIGHT  ●', 'KAPSÜL IŞIĞI  ●') : T('POD LIGHT  ○', 'KAPSÜL IŞIĞI  ○'), '▮'.repeat(Math.round(steady / need * 12))], ok ? '#5fe08a' : '#ff4030', '#04100a', 14);
            if (L.autoOn) steady = need;
            if (steady >= need) { P.roll = 0; L.ext.rotation.z = 0; res(); }
          });
        });
        f.pose = (m) => { m.shL.rotation.x = -1.4; }; A.clip(.4); J.ui.toast(T('Forrest pulls the release.', 'Forrest salmayı çekiyor.'), 3);
        RT.unseat(-.3, 6.8, 0);
      } else {
        await say(L, 'forrest', 'The release. Console on my right. Pull and hold till it clunks.', 'Salma kolu. Sağımdaki konsol. Tık edene kadar çekip tut.', 'CABIN', 3.5);
        L.obj(T('Pull the release at the neighbouring console (hold E)', 'Yandaki konsolda salma kolunu çek (E basılı)'), [2.6, 1.05, 3.2]);
        let ok = false;
        ix(L, 2.6, 1.05, 3.2, 'Pull the pod release', 'Kapsül salma kolunu çek', () => { ok = true; A.thud(.4); }, { r: 2.2, hold: ({ easy: 1.2, normal: 2, hard: 3 })[J.set.diff] || 2 });
        L.every(() => { if (!ok && L.stage === 0) P.shake = Math.max(P.shake, .12); });
        await L.until(() => ok);
      }
      L.alarm(); drawScr(S.belts, [T('POD ARM: READY', 'KAPSÜL KOLU: HAZIR')], '#5fe08a');
      L.obj('', null);
      await say(L, 'forrest', 'Get that chair turned round. It\'s facing the wall. A fellow could get all the way home looking at a wall.', 'O koltuğu çevir. Duvara bakıyor. Adam eve kadar duvara bakarak gidebilir.', 'CABIN', 5.5);
      await say(L, 'case', 'Want me to send somebody back?', 'Birini geri göndereyim mi?', 'CABIN', 2.4);
      await say(L, 'forrest', 'I\'d like that. Go anyway.', 'Çok isterim. Yine de git.', 'CABIN', 3);
    },
    async (L) => {
      const S = L.s;
      L.lifting = true; if (!L.stopM) L.stopM = A.loopOn('motor', .06);
      const done = { stool: false, deck: false, mast: false, hatch: false };
      const upd = () => {
        const list = [[done.stool, T('pull the stool aside', 'tabureyi çek')], [done.deck, T('clip Mateo\'s deck to your suit', 'Mateo\'nun kayıt cihazını kıyafetine tak')], [done.mast, T('see Mateo at the mast blister (port)', 'direk kabarcığındaki Mateo\'yu gör (lomboz)')], [done.hatch, T('lift the lower hatch', 'alt kapağı kaldır')]];
        const rest = list.filter(l => !l[0]).map(l => l[1]);
        L.obj(rest.length ? T('Galley: ', 'Mutfak: ') + rest.join(' · ') : T('Take the white plug from its cradle', 'Beyaz fişi beşiğinden al'), rest.length ? null : [-1.7, 1.12, 12.66]);
      };
      upd();
      ix(L, S.stool.position.x, .6, S.stool.position.z, 'Pull the stool aside', 'Tabureyi kenara çek', async () => {
        if (!done.deck) { done.deck = true; L.deck.visible = false; A.clip(.3); J.ui.toast(T('You clip Mateo\'s deck to your suit.', 'Mateo\'nun kayıt cihazını kıyafetine takıyorsun.'), 3); }
        for (let i = 0; i < 30; i++) { S.stool.position.x += .02; S.stool.position.z += .01; await L.wait(1 / 60); }
        A.hinge(.4, false, -.3); done.stool = true; upd();
      }, { once: true, r: 2.2 });
      ix(L, S.port[0] - .2, S.port[1], S.port[2], 'Look out of the port', 'Lombozdan bak', async () => {
        done.mast = true; upd();
        J.ui.toast(T('Mateo is in the mast blister, his palm flat on the pod guide. He shows you: while his hand is there, the guide holds.', 'Mateo direk kabarcığında, avucu kapsül kılavuzuna yaslı. Gösteriyor: eli orada durdukça kılavuz sabit kalıyor.'), 6);
        await say(L, 'mateo', 'I\'ve got the guide. Go.', 'Kılavuz bende. Git.', 'SUIT', 2.4);
      }, { once: true, r: 3 });
      ix(L, S.hatch[0], .2, S.hatch[1], 'Lift the lower hatch', 'Alt kapağı kaldır', async () => {
        if (!done.stool) { J.ui.toast(T('The stool\'s feet are on it.', 'Taburenin ayakları üstünde.'), 2); return; }
        for (let i = 0; i < 30; i++) { L.hatchLid.rotation.x = -i / 30 * 1.5; L.hatchLid.position.y = .03 + i / 30 * .45; await L.wait(1 / 60); }
        A.door(.3); done.hatch = true; upd();
      }, { r: 2.4, cond: () => !done.hatch });
      await L.until(() => done.stool && done.deck && done.mast && done.hatch);
      // the plug, at 07:29:59
      RT.setClock(L, 7, 29, 52);
      let took = false;
      ix(L, -1.7, 1.12, 12.66, 'Take the white plug', 'Beyaz fişi al', () => { took = true; S.plug.visible = false; RT.hands('plug'); A.clip(.4); }, { once: true, r: 2.2 });
      await L.until(() => took);
      RT.setClock(L, 7, 29, 59);
      L.stopM && L.stopM();
      J.ui.toast(T('07:29:59. Down through the hatch.', '07:29:59. Kapaktan aşağı.'), 2.5);
      await L.wait(1.2);
    }
  ]
});

/* ======================================================================
   SCENE 10 · Thirty-nine seconds · 07:30:00 · the crawlway
   ====================================================================== */
const CRAWL = [
  '##########',
  '#s....####',
  '#####.####',
  '#####.####',
  '#####....#',
  '########.#',
  '########.#',
  '########e#',
  '##########'];
const PORTRAITS = [['mateo', 'MATEO', '#7a1a1a'], ['darren', 'DARREN', '#d9b52a'], ['joe', 'JOE', '#4c7a3a']];
J.SCENES.push({
  n: 10, title: ['Thirty-nine seconds', 'Otuz dokuz saniye'], date: '29.08.2011', clock: [7, 30, 0], place: ['The crawlway to the pod hangar', 'Kapsül hangarına giden sürünme tüneli'], amb: null,
  build(L) {
    const rows = CRAWL.map(r => r.replace(/[se]/g, '.'));
    rows[1] = rows[1].slice(0, 3) + '*' + rows[1].slice(4); rows[4] = rows[4].slice(0, 7) + '*' + rows[4].slice(8); rows[6] = rows[6].slice(0, 8) + '*' + rows[6].slice(9);
    L.grid(rows, { '.': { floor: 'grate', wall: 'hull', ceil: 'panel', h: 1.15, lc: 0xffd8a8, li: .55, ld: 6 } }, { ox: 0, oz: 0 });
    RT.env({ fog: [0x020203, 2, 18], hemi: [0x403830, 0x080808, .25] });
    L.surf = () => 'metal';
    L.vent = new THREE.Group(); L.root.add(L.vent);
    const [vx, vz] = L.at(6, 4); L.vent.position.set(vx, .6, 10.04);
    for (let i = 0; i < 5; i++) J.box(.7, .04, .03, J.col(0x9a9a92), 0, -.25 + i * .12, 0, L.vent);
    J.box(.74, .74, .02, J.col(0x1a1a1a), 0, 0, -.02, L.vent);
    const [ex, ez] = L.at(8, 7); L.podDoor = J.box(1.4, .9, .1, J.M('podd', { tex: 'hazard' }), ex, .5, ez + 1.2, L.root);
    L.endP = [ex, ez + .8];
    L.noJump = true;
  },
  stages: [
    async (L) => {
      const [sx, sz] = L.at(1, 1); RT.setPos(sx, sz, -Math.PI / 2); P.eye = .78;
      RT.hands('plug');
      const crt = $('crt'), cx = crt.getContext('2d'); J.show('crt', true);
      let t = 0, ch = 'COMMON', lost = [false, false, false], flick = [0, 0, 0], logOpen = false, ended = false;
      const log = [];
      const draw = () => {
        cx.fillStyle = '#031006'; cx.fillRect(0, 0, 240, 150);
        PORTRAITS.forEach(([id, name, col], i) => {
          const x0 = 6 + i * 78;
          if (lost[i] || flick[i] > 0) { for (let k = 0; k < 140; k++) { cx.fillStyle = Math.random() < .5 ? '#2a3a2e' : '#0a140c'; cx.fillRect(x0 + Math.random() * 72, 8 + Math.random() * 70, 3, 2); } }
          else { cx.fillStyle = '#16241a'; cx.fillRect(x0, 8, 72, 70); cx.fillStyle = '#d9d5c9'; cx.fillRect(x0 + 22, 40, 28, 38); cx.fillStyle = col; cx.fillRect(x0 + 22, 46, 28, 6); cx.fillStyle = '#e4e1d8'; cx.fillRect(x0 + 26, 18, 20, 22); }
          cx.fillStyle = '#9fffb0'; cx.font = '11px monospace'; cx.fillText(lost[i] ? '..., ...' : name, x0 + 4, 92);
        });
        cx.fillStyle = '#9fffb0'; cx.font = '14px monospace';
        cx.fillText((ended ? '■ ' : '▶ ') + '07:30:' + String(Math.min(39, Math.floor(t))).padStart(2, '0') + '  ' + (ch === 'COMMON' ? T('COMMON', 'ORTAK') : T('NEAR', 'YAKIN')), 8, 114);
        cx.font = '11px monospace'; cx.fillText(T('1 COMMON · 2 NEAR · L log', '1 ORTAK · 2 YAKIN · L kayıt'), 8, 134);
      };
      const cue = (who, en, tr, chn = 'COMMON', dur = 2.6) => { J.ui.say(who, T(en, tr), dur, chn); log.push([Math.floor(t), who, T(en, tr)]); };
      const CUES = [
        [0, () => cue('MATEO', 'Case, the Kies are after me.', 'Case, Kies\'ler peşimde.')],
        [3, () => { cue('???', 'Kies... Kies... O Algo...', 'Kies... Kies... O Algo...'); A.kies({ seg: 'FULL', vol: .75, filter: 'radio', label: T('suit radio · unknown voice', 'kıyafet telsizi · bilinmeyen ses') }); }],
        [7, () => { cue('MATEO', 'Ne...', 'Ne...', 'COMMON', 1.4); A.static(.6, .2); flick[0] = 1.5; }],
        [9, () => cue('DARREN', 'What just happened?', 'Az önce ne oldu?')],
        [11, () => cue('JOE', 'Hello? ... Hello?', 'Alo? ... Alo?')],
        [15, () => {
          cue('FORREST', 'Was that a Gubby? ...In the vent...', 'O bir Gubby miydi? ...Havalandırmada...');
          let i = 0; const iv = setInterval(() => { i++; L.vent.scale.z = 1 + Math.sin(i / 10 * Math.PI) * 2.5; L.vent.position.z += (i < 10 ? -.004 : .004); if (i >= 20 || L.dead) clearInterval(iv); }, 50);
          A.thud(.35); A.kies({ seg: 'B', x: L.vent.position.x, z: L.vent.position.z, range: 14, vol: .7, filter: 'vent', rate: .9, label: T('the square vent', 'kare menfez') });
        }],
        [19, () => { cue('DARREN', 'There\'s something dark, it looks like...', 'Karanlık bir şey var, şeye benziyor...', 'COMMON', 2); flick[1] = 1.2; }],
        [24, () => cue('JOE', 'Case. The gun.', 'Case. Silah.', 'COMMON', 1.6)],
        [25, () => { cue('CASE', 'I got the gun!', 'Silah bende!', 'COMMON', 1.8); A.burst(.45); J.ui.toast(T('Your hands are holding the white plug.', 'Ellerinde beyaz fiş var.'), 3); }],
        [29, () => { A.nz(.5, .06, 3200, 3, .6); A.tone(2400, .05, 'square', .03, .6, null, .002, .2); J.ui.toast(T('Somewhere a vent cover is being unscrewed. Nobody on the circuit says anything.', 'Bir yerde bir havalandırma kapağının vidaları sökülüyor. Hatta kimse bir şey söylemiyor.'), 3.5); log.push([29, '', T('(a vent cover, unscrewed)', '(bir havalandırma kapağı sökülüyor)')]); }],
        [33, () => { cue('CASE', 'Reloading.', 'Şarjör değiştiriyorum.', 'COMMON', 1.8); A.burst(.45); if (ch === 'NEAR') setTimeout(() => cue('', 'Those aren\'t my hands.', 'Bunlar benim ellerim değil.', 'NEAR', 3), 700); }],
        [39, () => { ended = true; lost = [true, true, true]; A.tone(300, .4, 'square', .05, 0, 120); RT.playback(false); J.ui.toast(T('The reel stops. The three portraits are gone.', 'Makara duruyor. Üç portre de gitti.'), 4); log.push([39, '', T('reel stops', 'makara durur')]); }]
      ];
      let ci = 0;
      RT.playback(true);
      L.t39 = () => t;
      L.every((dt) => {
        if (!ended) t += dt;
        while (ci < CUES.length && t >= CUES[ci][0]) { CUES[ci][1](); ci++; }
        for (let i = 0; i < 3; i++) flick[i] = Math.max(0, flick[i] - dt);
        if (J.pressed.Digit1) { ch = 'COMMON'; A.switchK(); } if (J.pressed.Digit2) { ch = 'NEAR'; A.switchK(); }
        draw();
      });
      // the event log: opening it pauses everything
      L.onKey = (e) => {
        if (e.code !== 'KeyL') return false;
        logOpen = !logOpen; J.show('log', logOpen); G.paused = logOpen;
        if (logOpen) { $('logB').innerHTML = ''; log.forEach(([s, w, txt]) => { const d = document.createElement('div'); d.textContent = '07:30:' + String(s).padStart(2, '0') + '  ' + (w ? w + ': ' : '') + txt; $('logB').appendChild(d); }); }
        return true;
      };
      L.obj(T('Crawl to the pod hatch', 'Kapsül kapağına sürün'), [L.endP[0], .6, L.endP[1]]);
      let open = false;
      ix(L, L.endP[0], .5, L.endP[1] + .4, 'Turn the pod hatch wheel', 'Kapsül kapağının çarkını çevir', () => { open = true; A.door(.4); }, { r: 2, hold: 2.5 });
      await L.until(() => open && ended);
      await L.wait(1);
      J.show('crt', false); L.onKey = null;
    }
  ]
});
J.SCENES[9].resume = () => { RT.hands('plug'); };

/* ======================================================================
   SCENE 11 · Past your hand · the pod
   ====================================================================== */
RT.room = (L, x0, z0, x1, z1, h, o = {}) => {
  const gb = new J.GB(), f = o.floor || 'grate', w = o.wall || 'hull', c = o.ceil || 'panel', open = o.open || '';
  gb.quadS(f, [x0, 0, z1], [x1, 0, z1], [x1, 0, z0], [x0, 0, z0], [0, 1, 0], 2, 2);
  gb.quadS(c, [x0, h, z0], [x1, h, z0], [x1, h, z1], [x0, h, z1], [0, -1, 0], 2, 2);
  const wall = (a, b, n, side) => {
    if (open.includes(side)) return;
    const win = o.win && o.win.side === side ? o.win : null;
    if (!win) { gb.quadS(w, [a[0], 0, a[1]], [b[0], 0, b[1]], [b[0], h, b[1]], [a[0], h, a[1]], n, 2, 2); return; }
    const L2 = (p, q, t) => [p[0] + (q[0] - p[0]) * t, p[1] + (q[1] - p[1]) * t];
    const len = Math.hypot(b[0] - a[0], b[1] - a[1]), t0 = win.a / len, t1 = win.b / len, wa = L2(a, b, t0), wb = L2(a, b, t1);
    gb.quad(w, [a[0], 0, a[1]], [wa[0], 0, wa[1]], [wa[0], h, wa[1]], [a[0], h, a[1]], n);
    gb.quad(w, [wb[0], 0, wb[1]], [b[0], 0, b[1]], [b[0], h, b[1]], [wb[0], h, wb[1]], n);
    gb.quad(w, [wa[0], 0, wa[1]], [wb[0], 0, wb[1]], [wb[0], win.y0, wb[1]], [wa[0], win.y0, wa[1]], n);
    gb.quad(w, [wa[0], win.y1, wa[1]], [wb[0], win.y1, wb[1]], [wb[0], h, wb[1]], [wa[0], h, wa[1]], n);
    if (!win.open) gb.quad(J.M('glassR', { basic: true, color: 0x101820, op: .25, dw: false }), [wa[0], win.y0, wa[1]], [wb[0], win.y0, wb[1]], [wb[0], win.y1, wb[1]], [wa[0], win.y1, wa[1]], n);
  };
  wall([x0, z0], [x1, z0], [0, 0, 1], 'n'); wall([x1, z1], [x0, z1], [0, 0, -1], 's'); wall([x0, z1], [x0, z0], [1, 0, 0], 'w'); wall([x1, z0], [x1, z1], [-1, 0, 0], 'e');
  gb.build(L.root);
  J.addCol(x0 - .2, z0 - .2, x1 + .2, z0); J.addCol(x0 - .2, z1, x1 + .2, z1 + .2); J.addCol(x0 - .2, z0, x0, z1); J.addCol(x1, z0, x1 + .2, z1);
};
J.SCENES.push({
  n: 11, title: ['The last send', 'Son gönderim'], date: '29.08.2011', clock: [7, 31, 40], place: ['Pod 2, still in the station\'s pod hangar', 'Kapsül 2, istasyonun kapsül hangarında'], amb: null,
  build(L) {
    RT.env({ fog: null, hemi: [0x50586a, 0x101010, .45], sun: [0xfff6e8, .9, [60, 40, -60]] });
    RT.stars(L, 1400);
    RT.room(L, -1.4, -1.5, 1.4, 1.6, 2.2, { win: { side: 'n', a: .8, b: 2.0, y0: .95, y1: 1.75 } });
    L.light(0, 2.0, .2, 0xffe2c0, .9, 6, { always: true });
    // the couch, turned toward the wall; the stand-offs; the strap
    L.couch = new THREE.Group(); L.root.add(L.couch); L.couch.position.set(0, 0, .5); L.couch.rotation.y = Math.PI;
    J.box(.8, .35, 1.0, J.col(0x3a3e42), 0, .35, 0, L.couch); J.box(.8, .7, .12, J.col(0x3a3e42), 0, .85, .5, L.couch);
    L.so = [J.box(.06, .06, .12, J.col(0xd4a41e), -.45, .3, -.4, L.couch), J.box(.06, .06, .12, J.col(0xd4a41e), .45, .3, -.4, L.couch)];
    J.box(.06, .5, .02, J.col(0x1a1a1a), 1.37, 1.2, -.6, L.root);
    const obj = RT.f('crossing') === 'OUTER' ? 'pencil' : 'mug';
    L.objM = obj === 'mug' ? J.rtp.cup(L.root, 0x6a8ac8, true) : J.box(.012, .16, .012, J.col(0xd4a41e), 0, 0, 0, L.root);
    L.objM.position.set(1.32, obj === 'mug' ? 1.0 : 1.1, -.6); L.obj2 = obj;
    // the socket panel
    L.panel = new THREE.Group(); L.root.add(L.panel); L.panel.position.set(-1.37, 1.25, .2); L.panel.rotation.y = Math.PI / 2;
    J.box(.8, .4, .04, J.col(0x2a2c30), 0, 0, 0, L.panel);
    L.sockB = J.box(.1, .1, .04, J.col(0x111111), -.2, -.02, .03, L.panel); L.sockR = J.box(.1, .1, .04, J.col(0x111111), .2, -.02, .03, L.panel);
    RT.label(L, ['BEARING      RETURN'], 0, .13, .025, 0, .7, .07, { tw: 200, th: 20, bg: '#1a1a1a', fg: '#e8e2d0', size: 12, parent: L.panel });
    L.clearL = J.box(.08, .05, .03, J.M('clrOff', { basic: true, color: 0x203020 }), 0, -.14, .03, L.panel);
    // outside: the hull, the mast blister and the figure holding the guide
    L.out = new THREE.Group(); L.root.add(L.out);
    J.wbox(30, 6, 4, 'hull', 0, -2, -9, L.out);
    J.sph(1.1, 8, 6, J.M('blis2', { color: 0x9fb8c8, op: .35, dw: false, spec: 0xffffff, shin: 60 }), .3, 1.5, -6.2, L.out); L.light(.3, 2.6, -5.2, 0xfff0d8, 1.2, 6, { always: true });
    L.fig = J.makeCrew('mateo', { helmet: true }); L.fig.root.position.set(.3, .45, -6.2); L.fig.root.rotation.y = Math.PI * .85; L.out.add(L.fig.root);

    L.buoy = J.rtp.buoy(L.out); L.buoy.position.set(-14, 6, -40); L.buoyL = J.sph(.2, 6, 4, J.M('buoyL', { basic: true, color: 0xff8030 }), -14, 6.6, -40, L.out); L.buoyL.visible = false;
    L.glove = J.box(.1, .08, .12, J.col(0xcfcac0), .05, 1.55, -5.5, L.out);
    L.figArm = -1.7; L.every((dt) => { J.animHuman(L.fig, dt, 0, 'float'); L.fig.shR.rotation.x = L.figArm; });
    P.lowG = true; L.noJump = true; L.bounds = [-1.1, -1.2, 1.1, 1.3];
  },
  stages: [
    async (L) => {
      RT.setPos(0, 1.0, 0); P.eye = 1.5;
      L.obj(T('Ready the pod: turn the couch round', 'Kapsülü hazırla: koltuğu çevir'), [0, .6, .5]);
      let ok = false;
      ix(L, 0, .6, .5, 'Turn the couch round', 'Koltuğu çevir', async () => { A.hinge(.35, true); for (let i = 0; i <= 40; i++) { L.couch.rotation.y = Math.PI * (1 - i / 40); await L.wait(1 / 60); } ok = true; }, { r: 2.2, hold: .8 });
      await L.until(() => ok);
      let n = 0;
      L.so.forEach((s, i) => { const p = wp(s); ix(L, p.x, p.y, p.z, 'Click the stand-off', 'Destek pimini oturt', () => { n++; A.clip(.4); s.position.z = -.3; }, { r: 2, once: true }); });
      L.obj(T('Click both stand-offs into place', 'İki destek pimini de oturt'), null);
      await L.until(() => n >= 2);
      L.obj(L.obj2 === 'mug' ? T('Joe\'s mug is under the strap', 'Joe\'nun kupası kayışın altında') : T('The pencil is under the strap', 'Kalem kayışın altında'), [1.32, 1.05, -.6]);
      let seen = false; ix(L, 1.32, 1.05, -.6, L.obj2 === 'mug' ? 'Check the mug under the strap' : 'Check the pencil under the strap', L.obj2 === 'mug' ? 'Kayışın altındaki kupayı yokla' : 'Kayışın altındaki kalemi yokla', () => { seen = true; A.clip(.15); }, { once: true, r: 2 });
      await L.until(() => seen);
      L.obj('', null);
    },
    async (L) => {
      J.ui.toast(T('Through the window: the mast blister. Mateo\'s suit, three studs on the left sleeve, holds the pod guide. Mateo\'s helmet is at your feet.', 'Pencereden: direk kabarcığı. Mateo\'nun kıyafeti, sol kolunda üç çıtçıt, kapsül kılavuzunu tutuyor. Oysa Mateo\'nun kaskı ayağının dibinde.'), 5);
      await say(L, '', 'Are you past my hand? I can\'t see the end of the rail.', 'Elimi geçtin mi? Rayın sonunu göremiyorum.', 'SUIT', 4);
      await say(L, 'case', 'Yeah. I\'m past you.', 'Evet. Seni geçtim.', 'SUIT', 2.2);
      await say(L, 'case', 'I heard Joe\'s helmet, Parappa. He pulled the Odyssey\'s starters. He kept this pod for himself.', 'Joe\'nun kaskını dinledim, Parappa. Odyssey\'nin marşlarını o sökmüş. Bu kapsülü de kendine ayırmış.', 'SUIT', 3.2);
      await say(L, 'parappa', 'I know. It doesn\'t matter now. The starter\'s primed from out here. The moment you send, I fire it. You get home, Case.', 'Biliyorum. Artık önemi yok. Marş buradan hazır. Gönderdiğin an ateşlerim. Sen eve dön, Case.', 'SUIT', 5);
      let mem = false, prev = null, commit = null;
      const memory = async () => {
        if (mem) return; mem = true; L.memPlaying = true;
        await say(L, 'case', 'Nick, if this reaches you: we tried. Tell their families we tried.', 'Nick, bu sana ulaşırsa: denedik. Ailelerine denediğimizi söyle.', 'ROOM', 5);
        await say(L, 'case', 'Case out.', 'Case, tamam.', 'ROOM', 2);
        L.memPlaying = false;
      };
      ix(L, 0, 1.1, .6, 'Record a message for Houston', 'Houston\'a mesaj kaydet', () => memory(), { once: true, r: 3 });
      L.obj(T('One send: BEARING (a trail for rescuers) or RETURN (answer the voice)', 'Tek gönderim: BEARING (kurtarıcılara iz) ya da RETURN (sese cevap)'), [-1.3, 1.25, .2]);
      for (const [k, sk] of [['BEARING', L.sockB], ['RETURN', L.sockR]]) {
        const p = wp(sk);
        L.interact(p.x, p.y, p.z, () => k === 'BEARING' ? T('Send BEARING: the mast\'s sightline to the buoy (hold)', 'BEARING gönder: direğin görüş hattı şamandıraya (basılı tut)') : T('Send RETURN: answer the voice (hold)', 'RETURN gönder: sese cevap ver (basılı tut)'), () => { prev = k; memory(); commit = k; }, { r: 2, hold: ({ easy: .8, normal: 1.2, hard: 1.6 })[J.set.diff] || 1.2 });
      }
      await L.until(() => commit);
      L.auto = null;
      await L.until(() => !L.memPlaying);
      RT.off(L, /plug|Fiş|thumb|yüzüğüne/);
      RT.flag('lastSend', commit); A.plug(.4);
      L.obj('', null);
      if (commit === 'BEARING') {
        for (let i = 0; i < 6; i++) { L.buoyL.visible = i % 2 === 0; await L.wait(.35); } L.buoyL.visible = true;
        J.ui.say(T('BUOY', 'ŞAMANDIRA'), T('Packet received.', 'Paket alındı.'), 2.5, 'GROUND'); await L.wait(2.2);
        L.clearL.material = J.M('clrOn', { basic: true, color: 0x40ff60 }); A.beep(1600, .1);
        await L.wait(.8);
        J.ui.toast(T('The green light comes on. The figure lets go of the guide.', 'Yeşil ışık yanıyor. Figür kılavuzu bırakıyor.'), 4);
        L.figArm = -.3;
      } else {
        await say(L, 'case', 'I\'m past your hand. You can let it go.', 'Elini geçtim. Bırakabilirsin.', 'SUIT', 3);
        A.gloveSlide(.2);
        for (let i = 0; i < 40; i++) { L.glove.position.y -= .01; L.figArm += .03; await L.wait(1 / 30); }
        await say(L, '', 'Good. I got so tired.', 'İyi. Çok yoruldum.', 'SUIT', 3);
      }
      await L.wait(1.5);
    },
    async (L) => {
      // Parappa fires the engine starter; the pod catches; he stays on the hangar side of the hatch
      await say(L, 'parappa', 'Firing!', 'Ateşliyorum!', 'SUIT', 1.4);
      A.boom(.6); P.shake = .6;
      // the flash of the starter: when it clears, the figure at the mast is gone (it was never Parappa; he is inside, at the starter)
      J.post.uGl.value = .7; await L.wait(.15); J.post.uGl.value = 0; L.fig.root.visible = false;
      await L.wait(1.05);
      await say(L, 'parappa', 'It\'s catching... it\'s catching! Go, Case.', 'Tutuyor... tutuyor! Git, Case.', 'SUIT', 3);
      J.ui.toast(T('Through the hatch window Parappa stays behind, his hand still on the starter.', 'Kapak penceresinden Parappa geride kalıyor, eli hâlâ marşın üstünde.'), 4.5);
      // separation: the spine windows pass, the bent stool in the last one, an empty glove in the light
      A.thud(.6); P.shake = .4; RT.roll();
      const pass = new THREE.Group(); L.root.add(pass);
      for (let i = 0; i < 6; i++) { const w = J.box(1.4, .8, .1, J.M('litw', { basic: true, color: 0xffe2b0 }), 0, 1.35, 0, pass); w.position.set(8 + i * 3.2, 1.35, -3.2); }
      const st = J.rtp.stool(pass); st.position.set(8 + 5 * 3.2, .9, -3.4); st.scale.setScalar(1.3);
      L.glove.position.set(-6, 1.4, -4); L.glove.material = J.M('gloveLit', { basic: true, color: 0xf0ece0 });
      for (let i = 0; i < 300; i++) { pass.position.x -= .12; L.out.position.z -= .02; L.glove.position.x += .02; await L.wait(1 / 60); }
      await L.wait(1);
      // free of the hangar: the station and Europa fall away behind the window while Case talks
      L.out.visible = false; L.glove.visible = false; pass.visible = false;
      const away = new THREE.Group(); L.root.add(away); away.position.set(0, -1, -26);
      const st2 = J.makeStation(); st2.scale.setScalar(.5); st2.rotation.y = .4; away.add(st2);
      const eu2 = J.makeEuropa(70); eu2.position.set(-30, -95, -120); away.add(eu2);
      L.light(0, 6, -18, 0xfff0e0, 2, 40, { always: true });
      L.every((dt) => { if (away.visible) { away.position.z -= dt * 7; away.position.y -= dt * .6; } });
      await J.ui.card('29.08.2011 · 07:32', T('Pod 2', 'Kapsül 2'), 'Case O.', '', 2.5);
      await say(L, 'case', 'This is Case. Odyssey 9 crew. I\'m in the pod. Moving away from Europa.', 'Burası Case. Odyssey 9 mürettebatından. Kapsüldeyim. Europa\'dan uzaklaşıyorum.', 'SUIT', 4);
      await say(L, 'case', 'Mateo, Darren, Joe, Forrest, Parappa... nobody answers.', 'Mateo, Darren, Joe, Forrest, Parappa... kimseden ses yok.', 'SUIT', 3.5);
      await say(L, 'case', 'Nothing on the glass. No rattling. Just quiet.', 'Camda bir şey yok. Şıngırtı da yok. Sadece sessizlik.', 'SUIT', 3.5);
      await J.ui.fade(1, 1.4);
    }
  ]
});
J.SCENES[10].resume = (L, st) => { if (st >= 1) L.couch.rotation.y = 0; };

/* ======================================================================
   SCENE 12 · Room tone · 2016 · the listening room
   ====================================================================== */
RT.listeningRoom = (L) => {
  RT.env({ fog: null, hemi: [0xb0a898, 0x302820, .65], sun: [0xfff0d0, .5, [40, 30, 10]], tint: [1.02, 1, .96] });
  RT.room(L, -3, -2.5, 3, 2.5, 2.7, { floor: 'carpet', wall: 'wall', ceil: 'white', win: { side: 'e', a: 1.4, b: 3.4, y0: 1.0, y1: 2.2 } });
  const s = L.r = {};
  // window light and the blind
  J.box(.02, 1.2, 2.0, J.M('sky16', { basic: true, color: 0xfff2d8 }), 3.12, 1.6, -.1, L.root);
  s.blind = new THREE.Group(); L.root.add(s.blind); for (let i = 0; i < 9; i++) J.box(.02, .06, 2.0, J.col(0xe8e2d0), 2.95, 2.15 - i * .13, -.1, s.blind);
  const sun = new THREE.Mesh(new THREE.PlaneGeometry(1.4, 1.0), J.M('sunp', { basic: true, color: 0xffe8b0, op: .28, dw: false, po: true })); sun.rotation.x = -Math.PI / 2; sun.position.set(1.7, .012, .1); L.root.add(sun);
  L.light(2.4, 2.1, -.1, 0xfff0d0, 1.2, 9, { always: true }); L.light(-1.5, 2.4, 0, 0xffe8c8, .7, 8, { always: true });
  // folding table, the player, the tapes, four envelopes
  J.box(1.4, .04, .7, J.col(0xb8b2a2), 0, .74, 0, L.root); for (const [x, z] of [[-.6, -.3], [.6, -.3], [-.6, .3], [.6, .3]]) J.box(.03, .74, .03, J.col(0x777777), x, .37, z, L.root);
  J.addCol(-.7, -.35, .7, .35, -1, .76);
  s.deck = J.rtp.deck(L.root); s.deck.position.set(.1, .76, 0); s.deck.scale.setScalar(1.6);
  RT.label(L, ['OFFICIAL · 39 s'], -.45, .765, -.1, 0, .2, .06, { tw: 96, th: 28, bg: '#e8e2d0', fg: '#1a1a1a', size: 12 }).rotation.x = -Math.PI / 2;
  RT.label(L, ['JOE · ANNE'], -.45, .765, .1, 0, .2, .06, { tw: 96, th: 28, bg: '#c8a060', fg: '#2a1a0a', size: 12 }).rotation.x = -Math.PI / 2;
  for (let i = 0; i < 4; i++) { const e = J.box(.22, .005, .11, J.col(0xf0ece4), .5, .765 + i * .006, -.2 + i * .02, L.root); e.rotation.y = i * .1; }
  // two chairs, one a different blue; the different one is crooked
  const chair = (col, x, z, ry) => { const g = new THREE.Group(); L.root.add(g); J.box(.45, .05, .45, J.col(col), 0, .46, 0, g); J.box(.45, .5, .05, J.col(col), 0, .74, -.2, g); for (const [a, b] of [[-.2, -.2], [.2, -.2], [-.2, .2], [.2, .2]]) J.box(.03, .46, .03, J.col(0x666666), a, .23, b, g); g.position.set(x, 0, z); g.rotation.y = ry; return g; };
  s.chairA = chair(0x2c3a52, -.2, -.8, 0); s.chairB = chair(0x3a5aa0, 1.05, 0, -Math.PI / 2);
  // the door, its sign, frosted glass with a coat and a bag behind it
  J.box(.06, 2.1, 1.0, J.col(0x8a7a62), -2.97, 1.05, 1.4, L.root);
  s.frost = J.box(.02, .7, .5, J.M('frost', { basic: true, color: 0xd8dde0, op: .7, dw: false }), -2.93, 1.5, 1.4, L.root);
  s.coat = J.box(.05, .8, .35, J.col(0x4a3a32), -3.15, 1.3, 1.35, L.root); s.bag = J.box(.05, .3, .25, J.col(0x2a2a2a), -3.15, .8, 1.55, L.root); s.coat.visible = s.bag.visible = false;
  RT.label(L, ['LISTENING ROOM 3'], -2.93, 1.98, 1.4, Math.PI / 2, .5, .1, { tw: 160, th: 32, bg: '#1a1a1a', fg: '#e8e2d0', size: 14 });
  s.doorP = [-2.6, 1.4];
  return s;
};
J.SCENES.push({
  n: 12, title: ['The listening room', 'Dinleme odası'], date: '2016', clock: [10, 40, 0], place: ['Houston · listening room 3', 'Houston · dinleme odası 3'], amb: null,
  build(L) {
    const s = RT.listeningRoom(L);
    L.nick = RT.npc(L, 'nick', -.2, -.8, 0, { mode: 'sit', y: -.03, dress: 'cardigan' });
    L.mum = RT.npc(L, 'mum', -3.6, 1.4, Math.PI / 2, { dress: 'cardigan' }); L.mum.hide();
    J.addCol(-.5, -1.15, .1, -.5, -1, 1.4);   // Nick in his chair
    L.noJump = true; L.bounds = [-2.7, -2.2, 2.7, 2.2];
  },
  stages: [
    async (L) => {
      const s = L.r;
      RT.setPos(.6, 1.6, RT.yawTo(.6, 1.6, 0, 0));
      J.ui.toast(T('Five years later.', 'Beş yıl sonra.'), 3);
      await L.wait(1.5);
      await say(L, 'nick', 'We pulled the black box out of the Pacific. And the probe we sent this year went quiet before it reached Mateo\'s mast.', 'Kara kutuyu Pasifik\'ten çıkardık. Bu yıl gönderdiğimiz sonda ise Mateo\'nun direğine varmadan sustu.', 'ROOM', 5);
      await say(L, 'nick', 'The army never found John B. Lang. And the voice analysis came back: the "hello" at the end of the tape is Joe. We know who he was calling now.', 'Ordu John B. Lang\'i hiç bulamadı. Ses analizi de geldi: kasetin sonundaki "Alo" Joe\'nun sesi. Kime seslendiğini artık biliyoruz.', 'ROOM', 5);
      await say(L, 'nick', 'One more thing. Darren\'s voice is on the tape at 07:30:09. His camera stopped at 07:28:51. And your pod had a second set of biosignatures. Darren\'s.', 'Bir şey daha. Kayıtta 07:30:09\'da Darren\'ın sesi var. Kamerası 07:28:51\'de kesilmişti. Kapsülünde de ikinci bir biyolojik iz bulduk: Darren\'ınki.', 'ROOM', 6);
      await say(L, 'case', 'Don\'t play anyone his helmet.', 'Onun kaskını kimseye dinletmeyin.', 'ROOM', 2.6);
      await say(L, 'nick', 'We don\'t. Only the tape he sent his mother.', 'Dinletmiyoruz. Sadece annesine yolladığı kaseti.', 'ROOM', 2.6);
      if (RT.f('lastSend') === 'BEARING') {
        RT.label(L, ['', '     .', '    /', '___/  ← BUOY', ''], .35, .77, .15, 0, .36, .26, { tw: 128, th: 96, bg: '#e8e8e0', fg: '#1a3a8a', size: 14 }).rotation.x = -Math.PI / 2;
        let ok = false; ix(L, .35, .8, .15, 'Look at the chart', 'Haritaya bak', () => { ok = true; }, { once: true, r: 2.2 });
        L.obj(T('Nick has a chart on the table', 'Nick\'in masada bir haritası var'), [.35, .8, .15]);
        await L.until(() => ok); L.obj('', null);
        await say(L, 'nick', 'They got as far as this line because of what you sent.', 'Bu çizgiye kadar gelebildiler, senin gönderdiğin şey sayesinde.', 'ROOM', 4);
        await say(L, 'case', 'Then it was worth it.', 'O zaman değdi.', 'ROOM', 3);
      } else {
        const card = RT.label(L, [T('TESTIMONY', 'İFADE'), T('After the tape ends:', 'Kayıt bittikten sonra:'), '______________'], .35, .77, .15, 0, .36, .26, { tw: 160, th: 110, bg: '#f0ece4', fg: '#1a1a1a', size: 13 }); card.rotation.x = -Math.PI / 2;
        await say(L, 'nick', 'Did anything answer after you sent it?', 'Gönderdikten sonra cevap veren oldu mu?', 'ROOM', 3.5);
        let ok = false; ix(L, .35, .8, .15, 'Write: TIRED', 'Yaz: YORGUN', () => { ok = true; A.nz(.6, .05, 3000, 2); }, { once: true, r: 2.2 });
        L.obj(T('Write on the testimony card', 'İfade kartına yaz'), [.35, .8, .15]);
        await L.until(() => ok); L.obj('', null);
        card.material = J.M('lblT' + J.set.lang, { basic: true, po: true, tex: RT.texLines([T('TESTIMONY', 'İFADE'), T('After the tape ends:', 'Kayıt bittikten sonra:'), T('TIRED', 'YORGUN')], 160, 110, '#f0ece4', '#1a1a1a', 13) });
        await say(L, 'nick', 'Something with Mateo\'s voice. That stays in this room.', 'Mateo\'nun sesiyle konuşan bir şey. Bu, bu odada kalacak.', 'ROOM', 3.5);
      }
      // what became of the people you got close to; if you never let anyone in, Nick notices that too
      const B = J.bond, ep = [];
      if (B.is('forrest_promise')) ep.push(['nick', 'They found a folded drawing in Forrest\'s suit pocket. We sent it to his daughter, like you asked in your statement.', 'Forrest\'ın kıyafetinin cebinde katlanmış bir çizim buldular. İfadende istediğin gibi kızına gönderdik.'], ['case', 'He made me promise.', 'Bana söz verdirmişti.']);
      else if (B.heard('forrest')) ep.push(['nick', 'Forrest\'s daughter writes to us every fourth of October. Every year.', 'Forrest\'ın kızı her 4 Ekim\'de bize yazıyor. Her yıl.'], ['case', 'Write back.', 'Cevap yazın.']);
      if (B.heard('mateo')) ep.push(['nick', 'Mateo\'s grandmother\'s care home asked for a copy of his street tape. They play it at lunch. At two-fourteen she looks up.', 'Mateo\'nun büyükannesinin kaldığı bakımevi sokak kasetinin bir kopyasını istedi. Öğle yemeğinde çalıyorlar. İki on dörtte başını kaldırıyormuş.'], ['case', B.is('mateo_tell') ? 'Tell her it was orange. He wanted her to know.' : 'She remembers him.', B.is('mateo_tell') ? 'Ona turuncu olduğunu söyleyin. Bilmesini istiyordu.' : 'Onu hatırlıyor.']);
      if (B.is('darren_shot')) ep.push(['nick', 'There\'s one picture on Darren\'s memory card we never released. You and him on the bridge, three in the morning. You\'re both in it.', 'Darren\'ın hafıza kartında hiç yayınlamadığımız bir fotoğraf var. Sen ve o, köprüde, sabahın üçünde. İkiniz de içindesiniz.'], ['case', 'Release it. He\'d want to be in one.', 'Yayınlayın. Birinde olmak isterdi.']);
      else if (B.heard('darren')) ep.push(['nick', 'Darren\'s mother asked if there\'s any footage with him in it. There isn\'t.', 'Darren\'ın annesi içinde onun olduğu bir görüntü var mı diye sordu. Yok.'], ['case', 'There should have been.', 'Olmalıydı.']);
      if (B.is('parappa_vow')) ep.push(['nick', 'Parappa\'s last pod log: "Checked them twice. Nobody gets left behind." It\'s the first line of the review now.', 'Parappa\'nın son kapsül kaydı: "İki kez kontrol ettim. Kimse geride kalmaz." Artık incelemenin ilk satırı bu.'], ['case', 'He meant it.', 'Ciddiydi.']);
      else if (B.heard('parappa')) ep.push(['nick', 'We checked Parappa\'s phone records, the night before launch. A forty-second call from Lang\'s number. Lang\'s phone was already in an evidence bag.', 'Parappa\'nın fırlatmadan önceki geceye ait telefon kayıtlarına baktık. Lang\'in numarasından kırk saniyelik bir arama. Lang\'in telefonu o saatte çoktan delil torbasındaymış.'], ['case', '...', '...']);
      if (!ep.length && !B.heard('joe')) ep.push(['nick', 'Five years, and I know more about the keys than about the people on that ship. You never told me much about them.', 'Beş yıl oldu ve o gemideki insanlardan çok anahtarlar hakkında bilgim var. Bana onlar hakkında pek bir şey anlatmadın.'], ['case', 'I didn\'t know much.', 'Pek bir şey bilmiyordum.']);
      for (const [w, en, tr] of ep) await say(L, w, en, tr, 'ROOM', 4);
    },
    async (L) => {
      const s = L.r;
      s.coat.visible = s.bag.visible = true; A.knuckle(.25, -.6, 2);
      J.ui.toast(T('A knock. Joe\'s mother is at the door.', 'Kapı çalıyor. Joe\'nun annesi geldi.'), 3.5);
      await L.wait(2); A.door(.4); s.coat.visible = s.bag.visible = false;
      const m = L.mum; m.show(); await m.go(-1.6, 1.4, 1.0);
      await say(L, 'mum', 'Is it really his voice? Can I hear it?', 'Gerçekten onun sesi mi? Dinleyebilir miyim?', 'ROOM', 4);
      if (J.bond.heard('joe')) {
        await say(L, 'mum', 'You\'re Case. He wrote that you sat with him in the cargo hold until four in the morning.', 'Sen Case\'sin. Kargo ambarında sabahın dördüne kadar yanında oturduğunu yazmıştı.', 'ROOM', 4);
        await say(L, 'case', J.bond.is('joe_proud') ? 'He was trying to earn what you told him every month.' : 'He told me about the soup.', J.bond.is('joe_proud') ? 'Her ay ona söylediğin şeyi hak etmeye çalışıyordu.' : 'Bana çorbayı anlattı.', 'ROOM', 3.2);
        await say(L, 'mum', 'Eleven years now. I kept going because of his messages. I\'m still going.', 'On bir yıl oldu. Onun mesajları yüzünden devam ettim. Hâlâ ediyorum.', 'ROOM', 4);
      }
      await m.go(1.7, 1.5, 1.0); await m.go(1.45, 0, 1.0);
      m.mode = 'sit'; m.yaw = -Math.PI / 2; m.yOff = -.03; m.x = 1.1; m.z = 0; J.addCol(.8, -.35, 1.45, .35, -1, 1.4);
    },
    async (L) => {
      const s = L.r, take = RT.f('joeCut');
      if (L.mum.mode !== 'sit') { const m = L.mum; m.show(); m.x = 1.1; m.z = 0; m.mode = 'sit'; m.yaw = -Math.PI / 2; m.yOff = -.03; J.addCol(.8, -.35, 1.45, .35, -1, 1.4); }
      const playOnce = async () => {
        L.obj(T('PLAY Joe\'s message', 'Joe\'nun mesajını ÇAL'), [.1, .85, 0]);
        let go = false; ix(L, .1, .85, 0, 'PLAY', 'ÇAL', () => { go = true; A.clip(.3); }, { once: true, r: 2.4 });
        await L.until(() => go); L.obj('', null);
        RT.playback(true); await RT.playJoe(L, take, 'TAPE'); RT.playback(false);
      };
      await playOnce();
      RT.flag('played', take);
      await say(L, 'mum', take === 'GOODBYE' ? 'He said it. He never says it.' : 'Always the spoon.', take === 'GOODBYE' ? 'Söylemiş. Hiç söylemezdi.' : 'Hep o kaşık.', 'ROOM', 3);
      await say(L, 'mum', 'Again, please.', 'Bir daha, lütfen.', 'ROOM', 3);
      for (let i = 0; i < 12; i++) A.tone(900 + Math.random() * 200, .1, 'sawtooth', .02, 0, undefined, .005, i * .1);
      await L.wait(1.3); A.clip(.3);
      L.obj(T('PLAY it again', 'Bir daha ÇAL'), [.1, .85, 0]);
      let go2 = false; ix(L, .1, .85, 0, 'PLAY', 'ÇAL', () => { go2 = true; A.clip(.3); }, { once: true, r: 2.4 });
      await L.until(() => go2); L.obj('', null);
      RT.playback(true); await RT.playJoe(L, take, 'TAPE');
      // credits on the eighth second; the blind under the first one
      RT.playback(false); A.blind(.2);
      L.credits = true;
    }
  ]
});
})();
