'use strict';
/* The 14-tape version: new chapters. Radiation belts (26 Mar), JPL-7 (May), the Callisto cave (28 Aug),
   drill site 7 on Europa (29 Aug, night), Houston (29–30 Aug), the drift home (Aug 2011 – Jan 2012),
   the Pacific (Apr 2016). Lore anchors: Atlas V 451, the 72-hour transit, five months at Jupiter, Callisto first
   contact, 07:30:00–07:30:39, JPL-7's last image at 23:47:12 UTC, the rescue flight lost at lift-off on 30 August,
   families told "hospitalised", the black box from the Pacific in April 2016. Everything here is written in both languages. */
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
const card = (k, en, tr, sub, d = 2.4) => J.ui.card(k, T(en, tr), sub ? T(...sub) : '', '', J.auto ? .2 : d);
const setClock = (L, date, h, m) => { L.date = date; L.clock = [h, m, -Math.floor(J.T - (G.t0 || 0))]; };
const fadeCard = async (k, en, tr, sub) => { await J.ui.fade(1, .5); await card(k, en, tr, sub); await J.ui.fade(0, .6); };
J.GOLD_TOTAL = 8;
// extra people
J.CREW.ctl = J.CREW.ctl || { name: 'FLIGHT', short: 'FLIGHT', role: '', skin: 0xd8b090, hair: 0x3a2a1a, hs: 'short', b: 1.04, h: 1, cos: 'blue', bio: '' };
J.CREW.ctl2 = J.CREW.ctl2 || { name: 'CAPCOM', short: 'CAPCOM', role: '', skin: 0x8a5a3a, hair: 0x14100c, hs: 'short', b: .98, h: 1.01, cos: 'night', bio: '' };
J.CREW.chief = J.CREW.chief || { name: 'Salvage chief', short: 'Chief', role: '', skin: 0xc49870, hair: 0x5a5a58, hs: 'beanie', b: 1.12, h: 1, cos: 'orange', bio: '' };

// the ending, from two choices: what you sent from the pod, and the locker in the pod
J.endingOf = () => {
  const open = RT.f('podLocker') === 'OPEN', ret = RT.f('lastSend') === 'RETURN';
  return open && ret ? 'NOBODY' : (open || ret) ? 'ECHO' : 'ALONE';
};
J.ENDINGS = { ALONE: ['The Sole Survivor', 'Tek Kurtulan'], ECHO: ['The Second Trace', 'İkinci İz'], NOBODY: ['Nobody', 'Kimse'], GOLD: ['The True Ending', 'Gerçek Son'] };

// a key shape (bow ring, shaft, teeth) in any material
const keyShape = (parent, mat, s = 1) => {
  const g = new THREE.Group(); parent.add(g);
  const bow = new THREE.Mesh(new THREE.TorusGeometry(.22 * s, .06 * s, 5, 10), mat); bow.position.y = .62 * s; g.add(bow);
  J.box(.09 * s, .62 * s, .09 * s, mat, 0, .22 * s, 0, g);
  J.box(.2 * s, .07 * s, .08 * s, mat, .12 * s, -.02 * s, 0, g); J.box(.14 * s, .06 * s, .08 * s, mat, .09 * s, .1 * s, 0, g);
  return g;
};
const getOld = (n, i) => { const t = J.TAPES.find(x => x.n === n); return t && t.parts[i]; };
const T2E = getOld(2, 1);

/* =====================================================================
   26 MARCH · RADIATION BELT · Jupiter orbit insertion, the storm shelter, Io's radio
   ===================================================================== */
J.P_RAD = {
  crew: 'case', cam: 3, date: '26.03.2011', clock: [6, 40], amb: 'ship', place: 'Odyssey 9',
  cardT: [['Radiation Belt', 'Radyasyon Kuşağı'], ['Case O. · Commander', 'Case O. · Komutan'], ['26 March 2011 · Jupiter orbit insertion', '26 Mart 2011 · Jüpiter yörüngesine giriş']],
  helpT: ['Jupiter\'s radiation belts. Switch off the three unshielded systems (galley, greenhouse, comms room), then get into the storm shelter in the cargo hold before your dose climbs.', 'Jüpiter\'in radyasyon kuşağı. Korumasız üç sistemi kapat (mutfak, sera, haberleşme odası), sonra dozun yükselmeden kargo bölümündeki fırtına sığınağına geç.'],
  build(L) {
    LV.buildShip(L, { sky: { jup: [-560, -40, 260, 170], eur: [300, 90, -520, 9] } });
    const at = (a, b) => L.at(a, b);
    for (const cx of [2, 4, 6, 10, 12]) L.solid(J.prop.barrel(L.root, 0x2f5a8a), ...at(cx, 11), .7, .7, 1);
    LV.panel(L, [T('STORM SHELTER', 'FIRTINA SIĞINAĞI')], at(8, 11)[0] + 1.7, 2.6, at(8, 11)[1] - 1.2, 0, 1.6, .24, { tw: 160, th: 22, bg: '#d4a41e', fg: '#111', size: 14 });
    const bx = (cx, cz, s, en, tr) => {
      const [x, z] = at(cx, cz), wz = z + s * (CS / 2 - .07);
      const g = new THREE.Group(); g.position.set(x, 1.5, wz); L.root.add(g);
      J.box(.6, .8, .12, J.col(0x5a5e62), 0, 0, 0, g); const lamp = J.box(.1, .1, .05, J.M('brkR', { basic: true, color: 0xff3020 }), .18, .28, -s * .08, g);
      J.box(.12, .3, .1, J.col(0x1a1a1a), -.1, -.05, -s * .08, g);
      return { x, z: z + s * (CS / 2 - .6), lamp, en, tr, done: false };
    };
    L.brk = [bx(13, 1, -1, 'Galley breaker', 'Mutfak sigortası'), bx(19, 1, -1, 'Greenhouse breaker', 'Sera sigortası'), bx(20, 9, 1, 'Comms room breaker', 'Haberleşme odası sigortası')];
    L.forrest = LV.npc(L, 'forrest', at(2, 5)[0] + .3, at(2, 5)[1], -Math.PI / 2, { mode: 'sit', y: -.26 });
    L.shelter = [['darren', 5, 13], ['joe', 8, 15], ['mateo', 3, 15], ['parappa', 12, 15]].map(([id, cx, cz]) => LV.npc(L, id, ...at(cx, cz), Math.PI, { look: true }));
    // the dose and the Geiger clicks
    L.dose = 0; L.doseOn = false;
    let tick = 0, objT = 0;
    L.every((dt) => {
      if (!L.doseOn) return;
      const inS = P.z > at(1, 11)[1] - CS / 2 && P.x < at(14, 11)[0] + CS / 2;
      const rate = inS ? .15 : 1.7; L.dose += dt * rate;
      tick -= dt; if (tick <= 0) { tick = J.rnd(.04, .5) / rate; A.tone(2600 + Math.random() * 1200, .012, 'square', .045); }
      objT -= dt; if (objT <= 0 && L.objBase) { objT = .3; $('obj').textContent = T(...L.objBase) + ' · ' + T('dose', 'doz') + ' ' + Math.floor(L.dose) + ' mSv'; }
      if (!inS && Math.random() < dt * .8) { J.post.uGl.value = .18; setTimeout(() => { if (!G.paused) J.post.uGl.value = 0; }, 60); }
    });
  },
  stages: [
    async (L) => {
      LV.setPos(L.at(4, 5)[0], L.at(4, 5)[1], Math.PI / 2);
      for (let i = 0; i < 3; i++) { A.tone(620, .45, 'square', .05, 0, 900, .01, i * 1.1); A.tone(900, .45, 'square', .05, 0, 620, .01, i * 1.1 + .55); }
      await L.wait(1.2);
      await radio(L, 'forrest', 'Seventy-two hours, and there it is. We go through Jupiter\'s radiation belts for the orbit burn. Forty minutes.', 'Yetmiş iki saat ve işte orada. Yörünge yakması için Jüpiter\'in radyasyon kuşağından geçiyoruz. Kırk dakika.');
      await radio(L, 'joe', 'Dosimeters are on. Anything unshielded will fry: the galley, the greenhouse, the comms room.', 'Dozimetreler açık. Korumasız ne varsa yanar: mutfak, sera, haberleşme odası.');
      await say(L, 'case', 'I\'ll shut them down. Everyone else into the storm shelter.', 'Ben kapatırım. Herkes fırtına sığınağına.');
      L.doseOn = true;
    },
    async (L) => {
      const n = () => L.brk.filter(b => b.done).length;
      L.objBase = ['Shut down the unshielded systems (' + n() + '/3)', 'Korumasız sistemleri kapat (' + n() + '/3)'];
      L.goal(() => { const b = L.brk.find(x => !x.done); return b ? [b.x, 1.5, b.z] : null; });
      for (const b of L.brk) L.interact(b.x, 1.5, b.z, () => T(b.en + ' (hold)', b.tr + ' (basılı tut)'), () => {
        b.done = true; b.lamp.material = J.M('brkG', { basic: true, color: 0x40ff60 }); A.clip(.4); A.thud(.2);
        L.objBase = ['Shut down the unshielded systems (' + n() + '/3)', 'Korumasız sistemleri kapat (' + n() + '/3)'];
      }, { once: true, hold: 1.1, r: 2.2 });
      let w1 = false, w2 = false;
      await L.until(() => {
        if (!w1 && L.dose > 150) { w1 = true; toast('The dosimeter is clicking faster.', 'Dozimetre hızlanıyor.', 3); }
        if (!w2 && L.dose > 300) { w2 = true; toast('Get to the shelter. Now.', 'Sığınağa geç. Hemen.', 3); }
        return n() >= 3;
      });
    },
    async (L) => {
      L.objBase = ['Get into the storm shelter (cargo hold)', 'Fırtına sığınağına geç (kargo bölümü)'];
      const [sx, sz] = L.at(7, 13); L.goal([sx, 1, sz]);
      await L.until(() => near(sx, sz, 3));
      L.objBase = null; L.obj('', null);
      A.door(.5);
      await say(L, 'darren', 'Listen. The radio is picking up Jupiter itself.', 'Dinleyin. Telsiz Jüpiter\'in kendisini yakalıyor.');
      for (let i = 0; i < 4; i++) A.tone(1800 - i * 300, 1.4, 'sine', .03, (Math.random() - .5), 400 + i * 120, .3, i * .9);
      A.nz(4, .06, 900, .6, 0, 'bandpass');
      await L.wait(1.5);
      await say(L, 'joe', 'Decametric emission. Io drags it out of Jupiter\'s magnetic field. It\'s in every textbook.', 'Dekametrik yayın. Io, Jüpiter\'in manyetik alanını çekiştirdikçe oluşur. Her ders kitabında var.');
      A.kies({ seg: 'B', vol: .22, filter: 'radio', rate: .8, label: T('the radio, under the noise', 'telsiz, parazitin altında') });
      await L.wait(2);
      await say(L, 'mateo', 'The textbook ones don\'t say a name.', 'Ders kitabındakiler isim söylemiyor.');
      await say(L, 'parappa', 'I didn\'t hear a name.', 'Ben isim duymadım.');
      await say(L, 'mateo', 'Then listen again.', 'O zaman bir daha dinle.');
    },
    async (L) => {
      await L.wait(1.5);
      await radio(L, 'forrest', 'Burn complete. We\'re in orbit. Welcome to Jupiter, everybody.', 'Yakma tamam. Yörüngedeyiz. Jüpiter\'e hoş geldiniz.');
      L.doseOn = false;
      toast('Total dose: ' + Math.floor(L.dose) + ' mSv. Within limits. Just.', 'Toplam doz: ' + Math.floor(L.dose) + ' mSv. Sınırın içinde. Zar zor.', 4);
      await L.wait(3);
    }
  ]
};

/* =====================================================================
   3 MAY · JPL-7 · the relay satellite that will take the last picture
   ===================================================================== */
J.P_JPL7 = {
  crew: 'case', cam: 4, date: '03.05.2011', clock: [11, 20], amb: 'space', place: 'Odyssey 9',
  cardT: [['JPL-7', 'JPL-7'], ['Case O. · spacewalk', 'Case O. · uzay yürüyüşü'], ['3 May 2011 · Jupiter orbit', '3 Mayıs 2011 · Jüpiter yörüngesi']],
  helpT: ['Walk along the hull to the satellite cradle at the bow, release the three clamps, push JPL-7 off and come back to the airlock. Inside, line the amber wave up with the green one using A/D.', 'Gövde boyunca burundaki uydu kızağına yürü, üç kelepçeyi çöz, JPL-7\'yi it ve hava kilidine dön. İçeride A/D ile turuncu dalgayı yeşille hizala.'],
  build(L) {
    if (T2E) T2E.build(L);
    for (const j of (L.junctions || [])) j.g.userData.lamp.material = J.M('jlok', { basic: true, color: 0x40ff60 });
    for (const l of L.lights) if (l.color && l.color.getHex() === 0xff3020) l.color.setHex(0x40ff60);
    const z0 = -30, y0 = J.groundFn(0, z0);
    // the cradle and the satellite
    const cr = new THREE.Group(); cr.position.set(0, y0, z0); L.root.add(cr);
    J.box(2.6, .2, 2.6, J.col(0x4a4e52), 0, .1, 0, cr);
    L.clampM = []; for (const [x, z] of [[-1.15, 0], [1.15, 0], [0, 1.15]]) L.clampM.push(J.box(.3, .5, .3, J.M('hz', { tex: 'hazard' }), x, .45, z, cr));
    const sat = L.sat = new THREE.Group(); sat.position.set(0, y0 + 1.05, z0); L.root.add(sat);
    J.box(1.1, 1.1, 1.5, J.col(0xc89a3a, { spec: 0xffdd88, shin: 40 }), 0, 0, 0, sat);
    for (const s of [-1, 1]) { J.box(3, .04, 1.1, J.M('solar', { color: 0x1c2a5a, spec: 0x8899ff, shin: 60 }), s * 2.1, 0, 0, sat); J.box(.6, .06, .06, J.col(0x777777), s * .85, 0, 0, sat); }
    const dish = J.cyl(.55, .08, .3, 10, J.col(0xe8e6de), 0, .75, .2, sat); dish.rotation.x = -.5;
    L.satLamp = J.sph(.06, 6, 4, J.M('satLamp', { basic: true, color: 0xff3020 }), 0, .62, -.6, sat);
    const lb = new THREE.Mesh(new THREE.PlaneGeometry(.9, .3), J.M('jpl7lbl', { basic: true, po: true, tex: J.textTex('JPL-7', 64, 20, '#c89a3a', '#1a1a1a', 'bold 15px monospace') }));
    lb.position.set(.56, .1, 0); lb.rotation.y = Math.PI / 2; sat.add(lb);
    L.every(() => { if (L.satLamp) L.satLamp.visible = Math.sin(J.T * 5) > 0; });
    // the airlock under the hull hatch: a closed little room inside the hull, so "enter the airlock" really takes you in
    const FY = -3.6, LZ = 10, lk = new THREE.Group(); L.root.add(lk); L.lockFY = FY;
    J.wbox(3.2, .1, 3.4, 'grate', 0, FY - .05, LZ, lk); J.wbox(3.2, .1, 3.4, 'panel', 0, FY + 2.65, LZ, lk);
    for (const s of [-1, 1]) { J.wbox(.1, 2.7, 3.4, 'panel', s * 1.6, FY + 1.35, LZ, lk); J.wbox(3.2, 2.7, .1, 'panel', 0, FY + 1.35, LZ + s * 1.7, lk); }
    const lkDark = J.col(0x2a2c30), lkMet = J.col(0x8a8e92, { spec: 0xcccccc, shin: 30 });
    J.cyl(.62, .62, .06, 12, lkDark, 0, FY + 2.58, LZ, lk); J.cyl(.5, .5, .07, 12, J.col(0x55595c), 0, FY + 2.57, LZ, lk);      // the hatch overhead
    for (const s of [-1, 1]) J.box(.05, 2.5, .05, lkMet, s * .25, FY + 1.25, LZ + .62, lk);                                      // ladder rails
    for (let i = 0; i < 6; i++) J.box(.5, .04, .04, lkMet, 0, FY + .35 + i * .4, LZ + .62, lk);
    for (const z of [LZ - 1.1, LZ - .3]) { J.box(.5, 1.9, .5, J.col(0xe6e3da), -1.25, FY + .95, z, lk); J.box(.5, .02, .02, lkDark, -1.25, FY + 1.6, z + .26, lk); }   // two empty suit racks
    J.box(.5, .9, 1.4, J.col(0x3a3c40), 1.3, FY + .45, LZ - .4, lk);                                                             // the telemetry console
    L.lockScr = J.box(.03, .5, .9, J.M('lockScr', { basic: true, color: 0x2a6a40 }), 1.05, FY + 1.3, LZ - .4, lk);
    J.box(.9, .06, .06, J.M('lockLamp', { basic: true, color: 0x40ff60 }), 0, FY + 2.5, LZ - 1.6, lk);
    L.light(0, FY + 2.2, LZ, 0xffe2b8, 1.1, 6, { always: true });
    L.light(1, FY + 1.4, LZ - .4, 0x60ff90, .5, 3, { always: true });
    for (const s of [-1, 1]) { J.addCol(s * 1.55, LZ - 1.75, s * 1.75, LZ + 1.75, FY - .5, FY + 2.7); J.addCol(-1.75, LZ + s * 1.65, 1.75, LZ + s * 1.85, FY - .5, FY + 2.7); }
    J.addCol(-1.5, LZ - 1.35, -1, LZ - .05, FY - .5, FY + 1.9); J.addCol(1.05, LZ - 1.1, 1.55, LZ + .3, FY - .5, FY + .9);
    const hy = J.groundFn; J.groundFn = (x, z) => L.inLock ? FY : hy(x, z);
  },
  setup(L) { P.useO2 = true; L.o2Drain = .18; P.speed = .95; },
  resume(L) { P.useO2 = true; L.o2Drain = .18; P.speed = .95; },
  stages: [
    async (L) => {
      LV.setPos(0, 9, 0);
      await radio(L, 'joe', 'JPL-7. A relay satellite. It sits in a high orbit and watches us. If everything else fails, it\'s the last eye we have.', 'JPL-7. Röle uydusu. Yüksek yörüngede durup bizi izleyecek. Her şey bozulursa elimizdeki son göz o.');
      await radio(L, 'darren', 'Its boot code is signed GUBBY Technologies, 1978. Same people who made Gubby\'s batteries.', 'Açılış kodunda GUBBY Technologies imzası var, 1978. Gubby\'nin bataryalarını yapanlar.');
      await say(L, 'case', '1978? On a 2011 satellite?', '1978 mi? 2011 uydusunda?');
      await radio(L, 'joe', 'It works. Nobody touch it.', 'Çalışıyor. Kimse dokunmasın.');
      await walkTo(L, 'Go to the satellite cradle at the bow', 'Burundaki uydu kızağına git', 0, -27.5, 2.6);
    },
    async (L) => {
      const z0 = -30, y = J.groundFn(0, z0) + .6; let n = 0;
      const pts = [[-1.15, z0], [1.15, z0], [0, z0 + 1.15]];
      L.obj(T('Release the clamps (0/3)', 'Kelepçeleri çöz (0/3)'), () => { const i = pts.findIndex((p, k) => L.clampM[k].visible); return i >= 0 ? [pts[i][0], y, pts[i][1]] : null; });
      pts.forEach(([x, z], k) => L.interact(x, y, z, () => T('Release the clamp (hold)', 'Kelepçeyi çöz (basılı tut)'), () => { L.clampM[k].visible = false; n++; A.clip(.4); J.ui.obj(T('Release the clamps (' + n + '/3)', 'Kelepçeleri çöz (' + n + '/3)')); }, { once: true, hold: 1.1, r: 2 }));
      await L.until(() => n >= 3);
      await use(L, 0, y + .4, z0 + 1.6, 'Push JPL-7 off (hold)', 'JPL-7\'yi it (basılı tut)', { hold: 1.4 });
      L.obj('', null); A.thud(.3);
      const s = L.sat, sp = s.position.clone();
      for (let i = 0; i <= 240; i++) { s.position.set(sp.x + i * .02, sp.y + i * .05, sp.z - i * .12); s.rotation.y += .004; s.rotation.x += .002; await L.wait(1 / 60); }
      toast('JPL-7 is free. Its light shrinks among the stars.', 'JPL-7 serbest. Işığı yıldızların arasında küçülüyor.', 4);
      await L.wait(1);
    },
    async (L) => {
      await use(L, 0, .8, 10, 'Enter the airlock', 'Hava kilidine gir');
      A.door(.6); await J.ui.fade(1, .5); P.useO2 = false;
      // down the ladder: the hatch closes overhead, you stand inside the hull next to the telemetry console
      L.inLock = true; LV.setPos(.2, 10.9, Math.PI * .62, L.lockFY);
      A.thud(.3); await L.wait(.4); await J.ui.fade(0, .5);
      await use(L, 1.05, L.lockFY + 1.2, 9.6, 'Open JPL-7 telemetry', 'JPL-7 telemetrisini aç', { r: 2 });
      let ph = 2.1, v = 0, sync = 0;
      await RT.overlay((x, st) => {
        x.fillStyle = '#04100a'; x.fillRect(0, 0, 320, 240);
        RT.font(x, 10, '#9fffb0'); x.fillText(T('JPL-7 TELEMETRY · SYNC', 'JPL-7 TELEMETRİ · EŞLEME') + '  ' + Math.floor(sync * 100) + '%', 8, 6);
        for (const [col, p] of [['#3cff7a', 0], ['#ffb040', ph]]) { x.strokeStyle = col; x.beginPath(); for (let i = 0; i < 300; i++) { const yy = 118 + Math.sin(i * .06 + st.t * 2 + p) * 40; i ? x.lineTo(10 + i, yy) : x.moveTo(10, yy); } x.stroke(); }
        x.fillStyle = '#1a2a1e'; x.fillRect(10, 200, 300, 8); x.fillStyle = '#5fe08a'; x.fillRect(10, 200, 300 * sync, 8);
        RT.font(x, 9, '#e8e2d0'); x.fillText(T('A / D: line the amber wave up with the green one', 'A / D: turuncu dalgayı yeşille hizala'), 8, 222);
      }, (dt, st) => {
        v += (Math.random() - .5) * 1.2 * dt; if (J.keys.KeyA) v -= 1.6 * dt; if (J.keys.KeyD) v += 1.6 * dt; v *= .95; ph += v * dt * 3;
        const d = Math.abs(((ph % (Math.PI * 2)) + Math.PI * 3) % (Math.PI * 2) - Math.PI);
        sync = d < .35 ? Math.min(1, sync + dt / 3) : Math.max(0, sync - dt * .15);
        if (L.autoOn) sync = 1;
        if (sync >= 1) st.end();
      });
      toast('MESSAGE FROM HOUSTON · 35 min delay', 'HOUSTON\'DAN MESAJ · 35 dk gecikmeli', 3);
      await radio(L, 'nick', 'JPL-7\'s first packet burned out a receiver at Goldstone. The signal was far stronger than it should be.', 'JPL-7\'nin ilk paketi Goldstone\'daki bir alıcıyı yaktı. Sinyal olması gerekenden çok daha güçlü.');
      await say(L, 'joe', 'It\'s not too strong. It\'s too crowded. More than one thing is talking on that frequency.', 'Güçlü değil. Kalabalık. O frekansta birden fazla şey konuşuyor.');
      await say(L, 'case', 'Log it. All of it.', 'Kayda geç. Hepsini.');
      await L.wait(1);
    }
  ]
};

/* =====================================================================
   28 AUGUST · VALHALLA · the cleft on Callisto, key-shaped crystals, the photo with two Darrens
   ===================================================================== */
const CAVE = LV.carve(34, 25, (c) => {
  c.rect(14, 19, 19, 23, 'o');     // the cleft, open to the sky
  c.rect(15, 13, 18, 18, 'r');     // passage
  c.rect(8, 6, 24, 12, 'k');       // the crystal chamber
  c.rect(25, 8, 28, 9, 'r');       // east passage
  c.rect(27, 2, 32, 7, 'd');       // the deep chamber
  c.lights(8, 6, 24, 12, 5, 4); c.lights(27, 2, 32, 7, 3); c.lights(15, 13, 18, 18, 1, 4);
});
J.P_CAVE = {
  crew: 'case', cam: 7, date: '28.08.2011', clock: [17, 20], amb: 'cave', place: 'Callisto',
  cardT: [['Valhalla', 'Valhalla'], ['Case O. · Callisto surface', 'Case O. · Callisto yüzeyi'], ['28 August 2011 · the rim of the Valhalla basin', '28 Ağustos 2011 · Valhalla havzasının kenarı']],
  helpT: ['Follow Mateo into the cleft. In the crystal chamber take a sample and photograph the room with your helmet camera. Then look into the deep chamber, and run back to the open cleft.', 'Mateo\'yla yarığa gir. Kristal odasında bir numune al ve kask kameranla odanın fotoğrafını çek. Sonra derin odaya bak ve açık yarığa geri koş.'],
  build(L) {
    LV.env({ fog: [0x06080c, 14, 80], hemi: [0x7a88a0, 0x181c24, .85], sun: [0xe8eef8, .45, [40, 80, -20]] });
    LV.sky(L, { jup: [-180, 240, -520, 200], n: 1800 });
    L.grid(CAVE, {
      o: { floor: 'snow', wall: 'rock', h: 10, ts: 3 },
      r: { floor: 'rock', wall: 'ice', ceil: 'rock', h: 3.6, lc: 0x8aa0c0, li: .7, ld: 9 },
      k: { floor: 'rock', wall: 'ice', ceil: 'rock', h: 7, lc: 0x9ab8e0, li: 1.4, ld: 16 },
      d: { floor: 'ice', wall: 'keywall', ceil: 'rock', h: 5, lc: 0xff3020, li: .6, ld: 10 }
    }, { rough: .35 });
    L.surf = () => 'snow'; P.lowG = true;
    const at = (a, b) => L.at(a, b), r = J.seed(828);
    const crys = J.M('kcrys', { color: 0xe0a848, op: .82, emissive: 0x6a3a0c, spec: 0xffeeaa, shin: 60, dw: false });
    const red = J.M('kcrysR', { color: 0xa01810, op: .85, emissive: 0x500806, spec: 0xff8060, shin: 40 });
    L.crystals = [];
    for (let i = 0; i < 18; i++) {
      const side = i % 4, cx = side < 2 ? 9 + (r() * 15 | 0) : (side === 2 ? 8 : 24), cz = side === 0 ? 6 : side === 1 ? 12 : 6 + (r() * 7 | 0);
      const [x, z] = at(cx, cz), k = keyShape(L.root, crys, 1.2 + r() * 1.4);
      const ox = side === 2 ? -1.05 : side === 3 ? 1.05 : (r() - .5) * 1.6, oz = side === 0 ? -1.05 : side === 1 ? 1.05 : (r() - .5) * 1.6;
      k.position.set(x + ox, r() * 1.6, z + oz); k.rotation.set((r() - .5) * .6, r() * 6, (r() - .5) * .6); L.crystals.push(k);
      if (i % 3 === 0) L.light(x + ox * .6, 1.6, z + oz * .6, 0xffb050, .55, 6, { always: true });
    }
    for (let i = 0; i < 7; i++) { const [x, z] = at(28 + (i % 4), 3 + (i / 4 | 0) * 3); const k = keyShape(L.root, red, 1.4); k.position.set(x + (r() - .5), 0, z + (r() - .5)); k.rotation.y = r() * 6; }
    L.sampleAt = [at(12, 6)[0], at(12, 6)[1] - .4];
    L.mateo = LV.npc(L, 'mateo', at(16, 21)[0] + 1, at(16, 21)[1], Math.PI, { helmet: true });
    L.every(() => { const m = L.mateo; if (!m || m.hold) return; const d = Math.hypot(P.x - m.x, P.z - m.z); if (d > 3.2 && !m.goal) m.go(P.x + (m.x - P.x) / d * 2, P.z + (m.z - P.z) / d * 2, 2.2); });
    L.pickup(at(31, 2)[0], at(31, 2)[1], 'gold', 1, { id: 'gold5' });
  },
  stages: [
    async (L) => {
      LV.setPos(L.at(16, 22)[0], L.at(16, 22)[1], 0); P.fl = true;
      await say(L, 'mateo', 'It went in here. This cleft isn\'t on any map. We\'re on the rim of the Valhalla basin.', 'Buraya girdi. Bu yarık hiçbir haritada yok. Valhalla havzasının kenarındayız.');
      await radio(L, 'darren', 'I can see you from the lander. Forty minutes of oxygen.', 'Sizi iniş aracından görüyorum. Kırk dakikalık oksijen.');
      await say(L, 'case', 'We\'ll keep it short.', 'Kısa tutarız.');
      await walkTo(L, 'Follow the cleft into the rock', 'Yarığı izleyip kayanın içine gir', L.at(16, 12)[0], L.at(16, 12)[1], 2.6);
    },
    async (L) => {
      toast('Key-shaped crystals grow out of the walls. All of them point up.', 'Duvarlardan anahtar biçiminde kristaller çıkıyor. Hepsi yukarıyı gösteriyor.', 4);
      await say(L, 'mateo', 'They grew in the ice. Like somebody planted them.', 'Buzun içinde büyümüşler. Biri dikmiş gibi.');
      await use(L, L.sampleAt[0], 1, L.sampleAt[1], 'Break off a sample (hold)', 'Bir numune kopar (basılı tut)', { hold: 1.6, r: 2.6 });
      A.clip(.5); A.jingle(.4);
      toast('The sample goes into your bag. It is warm through the glove.', 'Numune çantana giriyor. Eldivenin içinden bile ılık.', 3.5);
      await radio(L, 'darren', 'Your camera feed\'s back. One second. Gone again.', 'Kamera görüntünüz geldi. Bir saniye. Yine gitti.');
    },
    async (L) => {
      const [cx, cz] = L.at(16, 9);
      await use(L, cx, 1.4, cz, 'Photograph the chamber with your helmet camera', 'Kask kameranla odanın fotoğrafını çek', { r: 3.2 });
      A.tone(2200, .05, 'square', .08); J.post.uGl.value = .4; setTimeout(() => J.post.uGl.value = 0, 120);
      await RT.overlay((x, st) => {
        x.fillStyle = '#0c0d10'; x.fillRect(0, 0, 320, 240);
        x.fillStyle = '#2a2a30'; x.beginPath(); x.moveTo(0, 240); x.lineTo(40, 60); x.lineTo(280, 50); x.lineTo(320, 240); x.fill();
        x.fillStyle = '#c8963a'; for (let i = 0; i < 9; i++) { const xx = 30 + i * 32, yy = 90 + (i % 3) * 30; x.fillRect(xx, yy, 4, 22); x.beginPath(); x.arc(xx + 2, yy - 5, 6, 0, 7); x.fill(); }
        x.fillStyle = '#d0602a'; x.fillRect(70, 120, 26, 70); x.fillStyle = '#e4e1d8'; x.fillRect(72, 98, 22, 24);
        x.fillStyle = '#2b2d30'; x.fillRect(220, 104, 22, 64); x.fillStyle = '#e4e1d8'; x.fillRect(222, 84, 18, 22); x.fillStyle = '#7a1c1c'; x.fillRect(220, 126, 22, 3);
        RT.font(x, 9, '#e8e2d0'); x.fillText(T('PHOTO · 28.08.2011 17:42 · HELMET CAM', 'FOTOĞRAF · 28.08.2011 17:42 · KASK KAM'), 6, 6);
        if (st.t > 1.2) { x.strokeStyle = '#ff4030'; x.strokeRect(212, 78, 38, 96); RT.font(x, 9, '#ff4030'); x.fillText(T('?', '?'), 252, 80); }
        RT.font(x, 9, '#e8e2d0'); x.fillText(T('Q / E: close', 'Q / E: kapat'), 6, 226);
      }, (dt, st) => { if ((J.pressed.KeyQ || J.pressed.KeyE || J.pressed.Escape) && st.t > .6) st.end(); if (st.t > 6) st.end(); });
      toast('In the back of the photo stands a figure in a dark suit with a red stripe. Darren\'s suit.', 'Fotoğrafın arkasında koyu, kırmızı şeritli bir kıyafet duruyor. Darren\'ın kıyafeti.', 5);
      await radio(L, 'darren', 'That\'s... my suit. Case, I\'m in the lander. I\'m sitting in my seat.', 'O... benim kıyafetim. Case, ben iniş aracındayım. Koltuğumda oturuyorum.');
      await say(L, 'mateo', 'Darren, is your belt on?', 'Darren, kemerin bağlı mı?');
      await radio(L, 'darren', 'It\'s on. I\'m looking at it.', 'Bağlı. Şu an ona bakıyorum.');
    },
    async (L) => {
      await walkTo(L, 'Look into the deep chamber (east)', 'Derin odaya bak (doğu)', L.at(27, 6)[0], L.at(27, 6)[1], 2.6);
      const ring = []; for (let i = 0; i < 7; i++) { const a = i / 7 * Math.PI * 2, [cx, cz] = L.at(30, 4); const e = L.spawn('kucuk', cx + Math.sin(a) * 2.6, cz + Math.cos(a) * 2.6, { state: 'script', ttl: 0, invuln: true }); e.scriptMode = 'still'; ring.push(e); }
      toast('Seven of them, in a ring, perfectly still. Like the seven dots on the mast camera.', 'Yedi tane, halka olmuş, kıpırtısız. Direk kamerasındaki yedi nokta gibi.', 4.5);
      await L.wait(2.5);
      A.kiesChant(.6, 0, 3, 1.2); A.stinger(.6);
      await say(L, 'mateo', 'Case. Out. Now.', 'Case. Çık. Hemen.');
      for (const e of ring) { e.state = 'chase'; e.o.invuln = false; e.o.spdMul = ({ easy: .45, normal: .6, hard: .8 })[J.set.diff] || .6; e.o.dmgMul = .4; e.o.hunt = true; e.sightR = 40; }
      L.mateo.hold = true; L.mateo.go(L.at(16, 22)[0] + 1, L.at(16, 22)[1], 3.4);
      await walkTo(L, 'Run back to the open cleft!', 'Açık yarığa geri koş!', L.at(16, 21)[0], L.at(16, 21)[1], 2.4);
      for (const e of G.ens) if (e.alive) LV.remove(e);
      await say(L, 'mateo', 'We didn\'t touch anything. Right?', 'Hiçbir şeye dokunmadık. Değil mi?');
      await say(L, 'case', 'I took a sample.', 'Bir numune aldım.');
      await say(L, 'mateo', '...Leave it out here.', '...Onu burada bırak.');
      toast('The sample stays in your bag.', 'Numune çantanda kalıyor.', 3);
      await L.wait(2);
    }
  ]
};

/* =====================================================================
   29 AUGUST, 02:50 · DRILL SITE 7 · Europa's surface, the 1.9 km shaft, Joe gives the key back
   ===================================================================== */
const HUT = ['########', '#hhhhhh#', '#hh*hhhW', '#hhhhhhW', '#hhh*hh#', '###D####'];
J.P_DRILL = {
  crew: 'case', cam: 9, date: '29.08.2011', clock: [2, 50], amb: 'europa', place: 'Europa',
  cardT: [['Drill Site 7', 'Sondaj Sahası 7'], ['Case O. · Europa surface', 'Case O. · Europa yüzeyi'], ['29 August 2011 · 02:50', '29 Ağustos 2011 · 02:50']],
  helpT: ['Europa\'s surface. Walk to the drill hut and read the drill log, lower the camera into the shaft at the derrick, then watch Joe. When the ice starts to shake, run back to the lander.', 'Europa yüzeyi. Sondaj kulübesine yürü ve sondaj kaydını oku, kuledeki vinçle kamerayı kuyuya indir, sonra Joe\'yu izle. Buz titremeye başlayınca iniş aracına koş.'],
  build(L) {
    LV.env({ fog: null, hemi: [0x9aaac0, 0x283848, 1.05], sun: [0xf0e0c8, .9, [-60, 40, -80]], tint: [.96, 1, 1.06] });
    LV.sky(L, { n: 2000 });
    const jup = J.makeJupiter(110); jup.position.set(-230, 160, -700); L.root.add(jup);   // wholly above the horizon: lower, it sank into the ice
    J.sph(3.5, 10, 8, J.M("ioMoon", { basic: true, color: 0xe8d070, fog: false }), 170, 150, -720, L.root);
    LV.ground(L, 'ice', -200, -200, 200, 200, 0, 24, 6);
    L.bounds = [-55, -55, 55, 55]; L.surf = () => 'ice'; P.lowG = true;
    // lineae: Europa's reddish-brown cracks
    const lin = J.M('linea', { color: 0x7a4a32, op: .6, dw: false, po: true }), r = J.seed(2908);
    // each linea wanders and swells and thins along its length; none runs under the hut, the derrick or the lander, and none hangs past the ice
    const keep = (x, z) => (x > 6 && x < 34 && z > -16 && z < 7) || Math.hypot(x, z + 20) < 7 || Math.hypot(x, z - 34) < 9 || Math.abs(x) > 185 || Math.abs(z) > 185;
    for (let i = 0; i < 22; i++) {
      const len = 30 + r() * 140, w0 = .6 + r() * 2.6, twin = r() < .4, n = Math.max(6, len / 6 | 0), pos = [], ph = r() * 6, wAt = (t) => w0 * (.3 + .7 * Math.sin(Math.PI * (t * .9 + .05))) * (1 + .22 * Math.sin(t * 9 + ph));
      let x = (r() - .5) * 300, z = (r() - .5) * 300, a = r() * Math.PI * 2, pa = a, bend = (r() - .5) * .08;
      for (let k = 0; k < n; k++) {
        const st = len / n, a2 = a + bend + (r() - .5) * .12, nx = x + Math.cos(a) * st, nz = z + Math.sin(a) * st, wa = wAt(k / n), wb = wAt((k + 1) / n);
        if (!keep((x + nx) / 2, (z + nz) / 2)) for (const sg of twin ? [-1, 1] : [0]) {
          // the strip edge at each end is set across the average heading, so pieces meet without steps
          const y = .02 + i * .001, ea = (a + (k ? pa : a)) / 2, eb = (a + a2) / 2;
          const E = (px, pz, ang, w) => { const ox = -Math.sin(ang), oz = Math.cos(ang), off = sg * w * 1.6; return [[px + ox * (off - w / 2), pz + oz * (off - w / 2)], [px + ox * (off + w / 2), pz + oz * (off + w / 2)]]; };
          const [A, B] = E(x, z, ea, wa), [D, C] = E(nx, nz, eb, wb);
          pos.push(A[0], y, A[1], C[0], y, C[1], B[0], y, B[1], A[0], y, A[1], D[0], y, D[1], C[0], y, C[1]);
        }
        x = nx; z = nz; pa = a; a = a2;
      }
      if (!pos.length) continue;
      const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.computeVertexNormals();
      const m = new THREE.Mesh(g, lin); m.material.side = THREE.DoubleSide; L.root.add(m);
    }
    for (let i = 0; i < 40; i++) { const s = .4 + r() * 1.6; J.box(s, s * .5, s, J.M('iceBlk', { tex: 'ice' }), (r() - .5) * 100, s * .2, (r() - .5) * 100, L.root).rotation.y = r() * 6; }
    // the lander we came down in
    const ld = J.makeShuttle(); ld.position.set(0, 0, 34); ld.rotation.y = Math.PI; ld.userData.noCol = true; L.root.add(ld); J.addCol(-2.1, 28.4, 2.1, 38.2, -1, 4.5);
    // the drill hut
    L.grid(HUT, { h: { floor: 'grate', wall: 'panel', ceil: 'panel', h: 3, lc: 0xcfe0ff, li: .9, ld: 9 } }, { ox: 10, oz: -12, exterior: true, extH: 3.2, extMat: 'hull', roofMat: 'snow' });
    const at = (a, b) => L.at(a, b);
    LV.panel(L, [T('DRILL SITE 7 · EUROPA', 'SONDAJ SAHASI 7 · EUROPA')], at(3, 5)[0] + 2, 2.6, at(3, 5)[1] + 1.3, 0, 2.6, .3, { tw: 200, th: 22, bg: '#d4a41e', fg: '#111', size: 14 });
    L.solid(J.prop.console(L.root), at(2, 1)[0], at(2, 1)[1] - .3, 1.4, .6, 1.5);
    L.logAt = [at(2, 1)[0], at(2, 1)[1] + .4];
    for (let i = 0; i < 12; i++) { const [x, z] = at(5, 1); J.box(.04, .2, .04, J.col(0x888888), x - 1.1 + i * .2, 2.1, z - 1.1, L.root); }
    { const [x, z] = at(5, 1); const h = new THREE.Mesh(new THREE.OctahedronGeometry(.18, 0), J.col(0xe4e1d8)); h.position.set(x - 1.1, 1.85, z - 1.0); L.root.add(h); }
    L.pickup(at(6, 4)[0], at(6, 4)[1], 'gold', 1, { id: 'gold6' });
    // the derrick over the shaft
    const dk = new THREE.Group(); dk.position.set(0, 0, -20); L.root.add(dk);
    const rd = J.col(0xa83a22, { flat: true }), dkm = J.col(0x3a3a3a);
    for (const [x, z] of [[-2.2, -2.2], [2.2, -2.2], [-2.2, 2.2], [2.2, 2.2]]) { const l = J.box(.25, 12.5, .25, rd, x * .7, 6, z * .7, dk); l.rotation.z = -x * .03; l.rotation.x = z * .03; }
    for (let y = 2; y < 12; y += 3) { J.box(3.4, .18, .18, rd, 0, y, -1.5, dk); J.box(3.4, .18, .18, rd, 0, y, 1.5, dk); J.box(.18, .18, 3.4, rd, -1.5, y, 0, dk); J.box(.18, .18, 3.4, rd, 1.5, y, 0, dk); }
    J.box(4, .3, 4, J.M('grateDk', { tex: 'grate' }), 0, 12.2, 0, dk); J.cyl(.03, .03, 12, 4, dkm, 0, 6, 0, dk);
    const hole = new THREE.Mesh(new THREE.CircleGeometry(1.5, 18), J.M('holeBlk', { basic: true, color: 0x020304, po: true })); hole.rotation.x = -Math.PI / 2; hole.position.set(0, .03, -20); L.root.add(hole);
    const rim = new THREE.Mesh(new THREE.TorusGeometry(1.6, .25, 5, 18), J.M('iceRim', { tex: 'ice' })); rim.rotation.x = Math.PI / 2; rim.position.set(0, .1, -20); L.root.add(rim);
    L.holeGlow = L.light(0, -1, -20, 0xff3020, .0, 9, { always: true });
    const wn = new THREE.Group(); wn.position.set(3.2, 0, -20); L.root.add(wn); J.box(1.2, 1, 1, J.col(0x4a4e52), 0, .5, 0, wn); const drum = J.cyl(.35, .35, 1.1, 10, J.col(0xd4a41e), 0, 1.2, 0, wn); drum.rotation.z = Math.PI / 2;
    J.addCol(2.5, -20.6, 3.9, -19.4, -1, 1.6);
    for (const [x, z] of [[-1.55, -21.55], [1.55, -21.55], [-1.55, -18.45], [1.55, -18.45]]) J.addCol(x - .2, z - .2, x + .2, z + .2, -1, 12);
    // plumes: water vapour from a far crack
    L.plumes = []; for (let i = 0; i < 3; i++) { const p = J.cyl(.6, 7, 46, 10, J.M('plume' + i, { basic: true, color: 0xdde8f0, op: .1, dw: false }), 60 + i * 9, 23, -70 - i * 6, L.root); L.plumes.push(p); }
    L.every(() => { for (const [i, p] of L.plumes.entries()) p.material.opacity = (L.erupt ? .22 : .08) + Math.sin(J.T * .7 + i) * .03; });
    L.joe = LV.npc(L, 'joe', 1.8, 24.2, Math.PI, { helmet: true });
  },
  stages: [
    async (L) => {
      LV.setPos(0, 25.5, 0); P.fl = true;
      toast('Europa. Jupiter fills a quarter of the sky. The ice is lined with long reddish cracks.', 'Europa. Jüpiter gökyüzünün dörtte birini kaplıyor. Buz, uzun kırmızımsı çatlaklarla çizili.', 5);
      await say(L, 'joe', 'Drill site seven. If the forty-one went anywhere, they came here.', 'Sondaj sahası yedi. Kırk bir kişi bir yere gittiyse, buraya geldiler.');
      await say(L, 'case', 'The note at the station said: don\'t go where the voice tells you.', 'İstasyondaki notta "sesin söylediği yere gitmeyin" yazıyordu.');
      await say(L, 'joe', 'No voice told you. I did.', 'Sana ses söylemedi. Ben söyledim.');
      await say(L, 'case', 'You were supposed to be holding the dock.', 'Sen kenetlenme bölmesini tutacaktın.');
      await say(L, 'joe', 'The dock will wait.', 'Kenetlenme bölmesi bekleyebilir.');
      L.joe.go(8, 3, 1.6);
      const [dx, dz] = L.at(3, 6); await walkTo(L, 'Go to the drill hut', 'Sondaj kulübesine git', dx, dz + .8, 2.2);
    },
    async (L) => {
      L.auto = () => { const [ix, iz] = L.at(3, 3); if (Math.hypot(P.x - ix, P.z - iz) > 4) { LV.setPos(ix, iz, Math.PI); return true; } return false; };   // test pilot: the hut has no path from the ice
      await use(L, L.logAt[0], 1.2, L.logAt[1], 'Read the drill notebook', 'Sondaj defterini oku', { r: 2.6 });
      L.auto = null;
      await note(L, 'Drill log · site 7', 'Sondaj kaydı · saha 7', [
        ['Depth 1,890 m. The bit dropped into a void.', 'Derinlik 1.890 m. Uç bir boşluğa düştü.'],
        ['Knocking from the shaft. Rhythmic. Seven.', 'Kuyudan vurma sesi. Ritimli. Yedi.'],
        ['The ocean doesn\'t make that sound.', 'Okyanus bu sesi çıkarmaz.'],
        ['The crew have hung up their helmets. They say they don\'t need them down there.', 'Ekip kasklarını astı. Aşağıda gerekmeyeceğini söylüyorlar.']]);
      toast('Twelve hooks on the wall. One helmet left.', 'Duvarda on iki kanca. Yalnızca birinde kask var.', 3.5);
    },
    async (L) => {
      await walkTo(L, 'Go to the derrick', 'Sondaj kulesine git', 2.2, -17.5, 2.4);
      await use(L, 3.2, 1.2, -18.8, 'Lower the camera into the shaft', 'Kamerayı kuyuya indir', { r: 2.6 });
      A.hinge(.3, true);
      let depth = 0;
      await RT.overlay((x, st) => {
        x.fillStyle = '#05080c'; x.fillRect(0, 0, 320, 240);
        const k = Math.min(1, depth / 1900);
        for (let i = 0; i < 14; i++) { const yy = ((i * 24 - depth * .5) % 336 + 336) % 336 - 48; x.fillStyle = `rgba(${150 - k * 120},${190 - k * 150},${214 - k * 160},.5)`; x.fillRect(0, yy, 320, 10 + (i % 3) * 4); }
        if (depth > 1850) { x.fillStyle = '#020608'; x.fillRect(0, 120, 320, 120); x.fillStyle = 'rgba(220,200,150,.6)'; for (let i = 0; i < 26; i++) { const xx = (i * 53 + st.t * 6) % 320, yy = 230 - ((i * 37 + st.t * 14) % 110); x.fillRect(xx, yy, 2, 6); x.beginPath(); x.arc(xx + 1, yy - 2, 2.5, 0, 7); x.fill(); } }
        RT.font(x, 10, '#9fd0f0'); x.fillText(T('SHAFT CAM', 'KUYU KAM') + '  ' + Math.floor(depth) + ' m', 8, 6);
        if (depth > 1850) { RT.font(x, 10, '#ffd080'); x.fillText(T('1,900 m · OCEAN · many small objects rising', '1.900 m · OKYANUS · çok sayıda küçük cisim yükseliyor'), 8, 210); }
      }, (dt, st) => { depth = Math.min(1900, depth + dt * 520); if (depth >= 1900) { st.h = (st.h || 0) + dt; if (st.h > 3.5) st.end(); } });
      toast('Down in the water, hundreds of small pale shapes are rising. Key-shaped.', 'Aşağıda, suyun içinde yüzlerce küçük soluk şekil yükseliyor. Anahtar biçiminde.', 5);
    },
    async (L) => {
      const j = L.joe; j.go(-1.2, -18, 1.6); await L.wait(1.5); j.look = true;
      await say(L, 'joe', 'You know, Case, the crate was on the pad before anyone looked at it. Before I did.', 'Biliyor musun Case, kasa rampada kimse bakmadan önce oradaydı. Ben bakmadan önce.');
      toast('Joe holds the key he has carried since launch night out over the shaft.', 'Joe fırlatma gecesinden beri taşıdığı anahtarı kuyunun üstüne uzatıyor.', 4);
      await say(L, 'case', 'Joe. What are you doing?', 'Joe. Ne yapıyorsun?');
      await say(L, 'joe', 'Giving it back. For luck.', 'Geri veriyorum. Uğur getirsin diye.');
      const k = keyShape(L.root, J.M('oldKey', { color: 0x8a7a52, spec: 0xffeeaa, shin: 30 }), .5); k.position.set(-.6, 1.6, -19.4);
      for (let i = 0; i < 60; i++) { k.position.y -= .05 + i * .004; k.rotation.z += .2; await L.wait(1 / 60); }
      k.visible = false; A.jingle(.4); await L.wait(1.6);
      for (let i = 0; i < 7; i++) { A.tone(70, .3, 'sine', .25, 0, 50, .002, i * .45); A.nz(.12, .2, 300, 1.5, 0, 'lowpass', i * .45); }
      L.holeGlow.i = 1.4; P.shake = .5; L.erupt = true;
      toast('The ice shakes. Knocking comes up the shaft, closer each time.', 'Buz titriyor. Kuyudan yukarı vurma sesi geliyor, her seferinde daha yakın.', 4);
      L.every(() => { if (Math.random() < .02) { P.shake = .35; A.thud(.15); } });
      j.look = false; j.go(1.8, 24.2, 2.6);
      await walkTo(L, 'Back to the lander!', 'İniş aracına dön!', 0, 27.2, 2.4);
      await say(L, 'joe', 'We don\'t tell the others. Right?', 'Diğerlerine söylemiyoruz. Değil mi?');
      await say(L, 'case', 'We talk in the morning, Joe.', 'Sabah konuşacağız, Joe.');
      await J.ui.fade(1, .8);
    }
  ]
};

/* =====================================================================
   HOUSTON · 29–30 AUGUST · Nick Stewart: the 35-minute delay, JPL-7's last frame, the rescue launch
   ===================================================================== */
const MC = LV.carve(27, 19, (c) => {
  c.rect(1, 3, 18, 12, 'm');                 // the control room
  c.rect(4, 14, 15, 16, 'v'); for (let x = 4; x <= 15; x++) c.set(x, 13, 'W'); c.set(2, 13, '#'); c.set(17, 13, '#');
  c.rect(1, 13, 1, 16, '.'); c.set(1, 13, '.'); c.set(2, 15, 'D'); c.rect(1, 14, 3, 16, '.');
  c.set(19, 8, 'D'); c.rect(20, 3, 24, 12, '.');
  c.rect(20, 14, 25, 17, 'o'); c.set(22, 13, 'D');
  c.lights(1, 3, 18, 12, 4, 3); c.lights(20, 3, 24, 12, 3); c.lights(20, 14, 25, 17, 3); c.lights(4, 14, 15, 16, 4);
});
J.P_HOUSTON = {
  crew: 'nick', cam: 13, date: '29.08.2011', clock: [8, 4], amb: 'menu', quiet: true, place: 'Houston',
  cardT: [['Mission Control', 'Görev Kontrol'], ['Nick Stewart · flight director', 'Nick Stewart · uçuş direktörü'], ['29 August 2011 · Houston', '29 Ağustos 2011 · Houston']],
  helpT: ['Houston. Put on your headset at your console and listen to what arrives from Jupiter, 35 minutes late. Later, bring up JPL-7\'s last frame, watch the rescue launch, and answer the phone in your office.', 'Houston. Konsolunda kulaklığını tak ve Jüpiter\'den 35 dakika geç gelen kaydı dinle. Sonra JPL-7\'nin son karesini aç, kurtarma fırlatmasını izle ve ofisindeki telefonu aç.'],
  build(L) {
    LV.env({ fog: [0x1a1e26, 24, 110], hemi: [0xa0b0c8, 0x303030, 1.6] });
    L.grid(MC, {
      m: { floor: 'carpet', wall: 'panel', ceil: 'dark', h: 4.4, lc: 0xe8f0ff, li: 2.3, ld: 18 },
      v: { floor: 'carpet', wall: 'wall', ceil: 'panel', h: 3.1 },
      '.': { floor: 'floor', wall: 'wall', ceil: 'panel', h: 3.1, trim: 'dark' },
      o: { floor: 'carpet', wall: 'wood', ceil: 'panel', h: 3, lc: 0xffe2b8, li: 1.6 }
    }, {});
    L.surf = () => 'carpet';
    const at = (a, b) => L.at(a, b);
    // three big screens on the front wall
    const y = 3, zw = at(1, 3)[1] - CS / 2 + .06;
    L.scr = [6, 10, 14].map((cx) => { const s = J.rtp.screen(L.root, 4.6, 2.5, 230, 125); s.m.position.set(at(cx, 3)[0], y, zw); return s; });
    const telem = (x, w, h, dead) => { x.fillStyle = '#0c2418'; x.fillRect(0, 0, w, h); RT.font(x, 14, '#5fff9a'); x.fillText('ODYSSEY 9 · TLM', 6, 4); for (let i = 0; i < 5; i++) { x.strokeStyle = dead ? '#3a5a40' : '#3cff7a'; x.beginPath(); for (let k = 0; k < w; k += 4) { const yy = 30 + i * 18 + (dead ? 0 : Math.sin(k * .1 + J.T * (1 + i) + i) * 5); k ? x.lineTo(k, yy) : x.moveTo(k, yy); } x.stroke(); } };
    L.every(() => { L.scr[0].draw((x, w, h) => telem(x, w, h, L.tlmDead)); });
    L.scr[1].draw((x, w, h) => { x.fillStyle = '#10243c'; x.fillRect(0, 0, w, h); RT.font(x, 15, '#e0f0ff'); x.fillText('JUPITER · ODYSSEY 9', 8, 6); x.fillText(T('one-way light time 35 min', 'tek yön ışık süresi 35 dk'), 8, 24); });
    L.scr[2].draw((x, w, h) => { x.fillStyle = '#10243c'; x.fillRect(0, 0, w, h); RT.font(x, 15, '#e0f0ff'); x.fillText('CAPE · LC-41', 8, 6); });
    // consoles in three tiers, controllers
    // long console rows bent in a shallow arc towards the screens, the back rows shorter; not every station is staffed today
    const arc = (cx) => ((cx - 10) / 7) ** 2 * .8, cr = J.seed(1969), crewed = ['4,6', '8,6', '16,6', '12,8', '4,8', '8,10', '12,10'];
    for (const [cz, c0, c1] of [[6, 3, 17], [8, 4, 16], [10, 6, 14]]) for (let cx = c0; cx <= c1; cx++) {
      const [x, z0] = at(cx, cz), z = z0 + arc(cx), k = J.prop.console(L.root, cz === 6 && cx === 8);
      k.scale.x = 1.72; k.rotation.y = (cx - 10) * -.025; L.solid(k, x, z - .5, 2.4, .6, 1.5);
      if (crewed.includes(cx + ',' + cz)) L.place(J.prop.chair(L.root), x, z + .45, Math.PI);
      else if (cr() < .45) L.place(J.prop.chair(L.root), x + (cr() - .5) * .5, z + .5 + cr() * .3, Math.PI + (cr() - .5) * .8);   // pushed back where someone left it
    }
    L.myConsole = [at(8, 6)[0], at(8, 6)[1] + arc(8) + .2];
    for (const cz of [5, 8, 11]) for (const cx of [5, 10, 15]) L.light(at(cx, cz)[0], 3.6, at(cx, cz)[1], 0xe8f0ff, 1.1, 11);
    L.fdConsole = [at(12, 8)[0], at(12, 8)[1] + arc(12) + .2];
    L.ctl = [['ctl2', 4, 6], ['ctl', 16, 6], ['ctl2', 8, 10], ['ctl', 12, 10], ['ctl', 4, 8]].map(([id, cx, cz]) => LV.npc(L, id, at(cx, cz)[0], at(cx, cz)[1] + arc(cx) + .5, Math.PI, { mode: 'sit', y: -.26 }));
    // viewing room behind glass, the corridor, Nick's office
    for (let i = 0; i < 4; i++) L.place(J.prop.chair(L.root), at(5 + i * 3, 15)[0], at(5 + i * 3, 15)[1], 0);
    L.solid(J.prop.table(L.root, 1.8, .9), at(22, 15)[0], at(22, 15)[1], 1.8, .9, .8);
    L.place(J.prop.chair(L.root), at(22, 16)[0], at(22, 16)[1] - .2, 0);
    L.phoneAt = [at(22, 15)[0] + .6, at(22, 15)[1]]; J.box(.25, .1, .2, J.col(0x1a1a1a), L.phoneAt[0], .86, L.phoneAt[1], L.root);
    L.fileAt = [at(22, 15)[0] - .6, at(22, 15)[1]]; J.box(.32, .04, .24, J.col(0xc8b080), L.fileAt[0], .83, L.fileAt[1], L.root);
    LV.panel(L, [T('FLIGHT CONTROL ROOM', 'UÇUŞ KONTROL ODASI')], at(19, 8)[0] + 1.3, 2.7, at(19, 8)[1] - 1.2, -Math.PI / 2, 2, .26, { tw: 200, th: 22, bg: '#2d4f9e', fg: '#fff', size: 13 });
    L.pickup(at(25, 17)[0], at(25, 17)[1], 'gold', 1, { id: 'gold7' });
  },
  stages: [
    async (L) => {
      LV.setPos(L.myConsole[0], L.myConsole[1] + 1.3, 0);
      await say(L, 'ctl2', 'Packet from Odyssey. Thirty-five minutes old.', 'Odyssey\'den paket geliyor. Otuz beş dakikalık.');
      await use(L, L.myConsole[0], 1.1, L.myConsole[1] - .2, 'Put on your headset', 'Kulaklığını tak', { r: 2.2 });
      A.radio(); L.tlmDead = false;
      const T39 = [['???', 'Keis... Keis... O Algo...', 'Keis... Keis... O Algo...'], ['MATEO', 'Help... they\'re chasing me...', 'Keis\'ler peşimde...'], ['DARREN', 'What just happened?', 'Az önce ne oldu?'], ['JOE', 'Hello? ... Hello?', 'Alo? ... Alo?'], ['FORREST', 'Was that a Gubby? ...In the vents...', 'O bir Gubby miydi? ...Havalandırmada...'], ['CASE', 'I got the gun!', 'Silah bende!'], ['CASE', 'Reloading!', 'Şarjör!']];
      A.kies({ seg: 'FULL', vol: .5, filter: 'radio', label: T('Odyssey 9 · 35 min ago', 'Odyssey 9 · 35 dk önce') });
      for (const [who, en, tr] of T39) { J.ui.say(who, T(en, tr), 2.6, 'COMMON'); await L.wait(2.2); }
      A.static(1, .35); L.tlmDead = true;
      await say(L, 'ctl2', 'Carrier lost. 07:30:39 spacecraft time.', 'Taşıyıcı kayboldu. Araç saatiyle 07:30:39.');
      await say(L, 'nick', 'That happened thirty-five minutes ago. Whatever is happening now, we can\'t know yet.', 'Bu otuz beş dakika önce oldu. Şu an ne olduğunu henüz bilemeyiz.');
    },
    async (L) => {
      await fadeCard('23:47 UTC', 'Fifteen hours later', 'On beş saat sonra');
      await say(L, 'ctl', 'Flight, JPL-7 is sending one frame. Only one.', 'Flight, JPL-7 tek bir kare gönderiyor. Sadece bir.');
      LV.setPos(L.myConsole[0], L.myConsole[1] + 1.3, 0);
      await use(L, L.myConsole[0], 1.1, L.myConsole[1] - .2, 'Put JPL-7\'s frame on the main screen', 'JPL-7\'nin karesini ana ekrana al', { r: 2.4 });
      const draw = (x, w, h, st) => {
        x.fillStyle = '#0a0b0e'; x.fillRect(0, 0, w, h); const sx = w / 320, sy = h / 240; x.save(); x.scale(sx, sy);
        x.fillStyle = '#3a3c40'; x.fillRect(150, 80, 90, 30); x.beginPath(); x.arc(240, 95, 22, 0, 7); x.fill();
        x.save(); x.translate(150, 95); x.rotate(.5); x.fillStyle = '#c8c6be'; x.fillRect(-90, -9, 60, 18); x.restore(); x.save(); x.translate(120, 120); x.rotate(-.7); x.fillStyle = '#c8c6be'; x.fillRect(-40, -9, 50, 18); x.restore();
        x.fillStyle = 'rgba(230,220,200,.35)'; x.beginPath(); x.moveTo(60, 60); x.bezierCurveTo(110, 20, 210, 40, 200, 140); x.bezierCurveTo(170, 190, 70, 170, 60, 60); x.fill();
        x.fillStyle = 'rgba(160,20,10,.8)'; x.beginPath(); x.arc(130, 80, 8, 0, 7); x.fill(); x.fillRect(127, 86, 6, 18);
        for (let i = 0; i < 400; i++) { x.fillStyle = `rgba(255,255,255,${Math.random() * .08})`; x.fillRect(Math.random() * 320, Math.random() * 240, 1, 1); }
        RT.font(x, 9, '#e8e2d0'); x.fillText('JPL-7 · 29.08.2011 23:47:12 UTC', 6, 6); x.fillText(T('LAST FRAME', 'SON KARE'), 6, 18); x.restore();
      };
      L.scr[1].draw((x, w, h) => draw(x, w, h));
      await RT.overlay((x, st) => draw(x, 320, 240, st), (dt, st) => { if ((J.pressed.KeyQ || J.pressed.KeyE || J.pressed.Escape) && st.t > .6) st.end(); if (st.t > 7) st.end(); });
      toast('Odyssey 9, still docked to the station, folded in half. Something pale is wrapped around it.', 'Odyssey 9, hâlâ istasyona kenetli, ikiye katlanmış. Etrafına soluk bir şey sarılmış.', 5);
      await say(L, 'ctl', 'The station\'s pod hangar is open. Two of the three cradles are empty.', 'İstasyonun kapsül hangarı açık. Üç kızaktan ikisi boş.');
      await say(L, 'nick', 'Then two of them got out.', 'O zaman ikisi çıktı.');
    },
    async (L) => {
      await fadeCard('30.08.2011 · 14:00 UTC', 'The rescue launch', 'Kurtarma fırlatması');
      const s = L.scr[2]; let boom = 0;
      const pad = (x, w, h) => { x.fillStyle = '#1a2430'; x.fillRect(0, 0, w, h); x.fillStyle = '#2a3a2a'; x.fillRect(0, h * .78, w, h * .22); x.fillStyle = '#e8e6de'; x.fillRect(w * .48, h * .28, w * .05, h * .5); x.fillStyle = '#a83a22'; x.fillRect(w * .56, h * .2, w * .02, h * .58); if (boom > 0) { x.fillStyle = `rgba(255,${200 - boom * 120},80,${Math.min(1, boom)})`; x.beginPath(); x.arc(w * .5, h * .6, w * .1 + boom * w * .25, 0, 7); x.fill(); } RT.font(x, 12, '#cfe6ff'); x.fillText('CAPE · LC-41 · RESCUE-1', 8, 6); };
      L.every(() => s.draw(pad));
      await J.ui.fade(1, .3); LV.setPos(L.at(14, 5)[0], L.at(14, 5)[1] + .6, 0); P.pitch = .12; await J.ui.fade(0, .4);
      toast('The rescue launch is on the right-hand screen.', 'Kurtarma fırlatması sağdaki ekranda.', 3);
      for (let i = 10; i > 0; i--) { J.ui.say(T('Launch Control', 'Fırlatma Kontrol'), String(i), .9, 'GROUND'); await L.wait(.9); }
      J.ui.say(T('Launch Control', 'Fırlatma Kontrol'), T('Ignition... liftoff...', 'Ateşleme... kalkış...'), 2, 'GROUND'); await L.wait(1.6);
      A.boom(.8); A.static(1.5, .4); P.shake = .8; J.post.uGl.value = .8;
      for (let i = 0; i < 90; i++) { boom = Math.min(2, boom + .03); await L.wait(1 / 60); }
      J.post.uGl.value = 0;
      for (const c of L.ctl) { c.mode = 'idle'; c.yOff = 0; }
      await say(L, 'ctl2', 'Vehicle lost. We\'ve lost the rescue vehicle.', 'Araç kayıp. Kurtarma aracını kaybettik.');
      toast('Repair and replacement estimate: 54.8 billion dollars.', 'Onarım ve yenileme tahmini: 54,8 milyar dolar.', 4);
      await say(L, 'nick', 'Nobody says the word "Jupiter" outside this room. Not today.', 'Bugün bu odanın dışında kimse "Jüpiter" demiyor.');
    },
    async (L) => {
      await walkTo(L, 'Go to your office', 'Ofisine git', L.at(22, 14)[0], L.at(22, 14)[1], 2.2);
      for (let i = 0; i < 4; i++) A.tone(440, .35, 'sine', .06, 0, 480, .01, i * .8);
      await use(L, L.phoneAt[0], 1, L.phoneAt[1], 'Answer the phone', 'Telefonu aç', { r: 2.2 });
      await L.say(T('The administration', 'Yönetim'), T('The families will be told the crew are in hospital. Quarantine. No visits.', 'Ailelere mürettebatın hastanede olduğu söylenecek. Karantina. Ziyaret yok.'));
      await L.say(T('The administration', 'Yönetim'), T('The commander\'s family was taken into custody this morning. They were about to talk to the press.', 'Komutanın ailesi bu sabah gözaltına alındı. Basınla konuşmaya hazırlanıyorlardı.'));
      const k = await G.choose(T('What do you do?', 'Ne yapacaksın?'), [T('Keep quiet and sign', 'Sus ve imzala'), T('Write your resignation', 'İstifa mektubunu yaz')]);
      RT.flag('nickQuit', k === 1);
      if (k === 1) await say(L, 'nick', 'Find another man to lie to them.', 'Onlara yalan söyleyecek başka birini bulun.');
      else await say(L, 'nick', 'Send it. I\'ll sign.', 'Gönderin. İmzalarım.');
      toast('There is an old file on the desk.', 'Masada eski bir dosya var.', 2.5); await L.wait(1);
      await note(L, 'Archive · not for release', 'Arşiv · yayımlanmaz', [
        ['1977 · Uranus · Kreekanus 1C. Recording missing from T+07:29:31 to 07:32:11.', '1977 · Uranüs · Kreekanus 1C. T+07:29:31 ile 07:32:11 arası kayıt eksik.'],
        ['1978 · The Moon · GUBBY Technologies battery system. Recalled.', '1978 · Ay · GUBBY Technologies batarya sistemi. Geri çağrıldı.'],
        ['Same voice pattern in all three.', 'Üçünde de aynı ses deseni.']]);
      await L.wait(1);
    }
  ]
};

/* =====================================================================
   THE DRIFT · Pod 2, August 2011 → January 2012 · the knocking in the locker, the return
   ===================================================================== */
J.P_DRIFT = {
  rt: true, crew: 'case', cam: 13, n: 0, quiet: true, amb: 'space', date: '29.08.2011', clock: [8, 10, 0],
  title: ['The Drift', 'Sürüklenme'], place: ['Pod 2 · leaving Europa', 'Kapsül 2 · Europa\'dan ayrılış'],
  helpT: ['Pod 2. Change the CO2 cartridge and decide what to do with the drawer under the couch. Near Earth, steer the pod into the green box with A/D and W/S, then pull the red parachute handle.', 'Kapsül 2. CO2 kartuşunu değiştir, koltuğun altındaki çekmeceye ne yapacağına karar ver. Dünya\'ya yaklaşırken A/D ve W/S ile kapsülü yeşil kutuya sok, sonra kırmızı paraşüt kolunu çek.'],
  build(L) {
    RT.env({ fog: null, hemi: [0x6a7488, 0x181818, .7], sun: [0xfff6e8, .8, [60, 40, -60]] });
    RT.stars(L, 1400);
    RT.room(L, -1.4, -1.5, 1.4, 1.6, 2.2, { win: { side: 'n', a: .4, b: 2.4, y0: .8, y1: 1.95 } });
    L.light(0, 2.0, .2, 0xffe2c0, 1.6, 6, { always: true }); L.light(0, 1.9, -1.1, 0xcfe0ff, .8, 4, { always: true });
    // the couch stands on legs; the drawer under it slides out toward you
    J.box(.8, .16, 1.0, J.col(0x3a3e42), 0, .5, .5, L.root); J.box(.8, .7, .12, J.col(0x3a3e42), 0, .93, 1.0, L.root);
    for (const [x, z] of [[-.36, .06], [.36, .06], [-.36, .94], [.36, .94]]) J.box(.06, .42, .06, J.col(0x22252a), x, .21, z, L.root);
    L.drawer = new THREE.Group(); L.root.add(L.drawer); L.drawer.position.set(0, 0, .5);
    const dm = J.col(0x55595c); J.box(.66, .03, .8, J.col(0x2a2c30), 0, .035, 0, L.drawer); J.box(.03, .3, .8, dm, -.315, .17, 0, L.drawer); J.box(.03, .3, .8, dm, .315, .17, 0, L.drawer); J.box(.66, .3, .03, dm, 0, .17, .385, L.drawer);
    J.box(.66, .3, .02, J.M('lockLid', { tex: 'hazard' }), 0, .17, -.41, L.drawer);
    J.box(.24, .04, .05, J.col(0x1a1a1a), 0, .2, -.44, L.drawer);
    L.co2 = J.box(.3, .45, .1, J.col(0x2a2c30), 1.36, 1.3, -.5, L.root); RT.label(L, ['CO2'], 1.33, 1.6, -.5, -Math.PI / 2, .3, .1, { tw: 64, th: 20, bg: '#1a1a1a', fg: '#9fffb0', size: 12 });
    // the parachute handle, red, on the left wall
    L.chute = new THREE.Group(); L.root.add(L.chute); L.chute.position.set(-1.33, 1.35, -.3);
    J.box(.06, .3, .3, J.col(0x2a2c30), 0, 0, 0, L.chute); L.chuteH = J.box(.12, .06, .22, J.M('chuteR', { basic: true, color: 0xd02a1a }), .06, 0, 0, L.chute);
    RT.label(L, [T('PARACHUTE', 'PARAŞÜT')], -1.37, 1.62, -.3, -Math.PI / 2, .34, .08, { tw: 96, th: 20, bg: '#d02a1a', fg: '#fff', size: 12 });
    J.box(.3, .2, .4, J.col(0xd0602a), -.9, .1, -.9, L.root);     // the black box (orange, of course)
    if (RT.helmet) RT.helmet(L, 'parappa', .9, .2, -1.0);
    // outside: the station and the Odyssey, then nothing, then Earth
    const out = L.out = new THREE.Group(); L.root.add(out); out.position.set(-2, 3, -30);
    const st = J.makeStation(); st.scale.setScalar(.35); out.add(st);
    const sh = L.ship = J.makeShip(); sh.scale.setScalar(.55); sh.position.set(9.5, 0, 0); sh.rotation.set(.35, Math.PI / 2, 0); out.add(sh);
    const eu = J.makeEuropa(60); eu.position.set(-70, -95, -170); out.add(eu); L.light(2, 9, -20, 0xfff0e0, 2.4, 40, { always: true }); L.outLight = L.lights[L.lights.length - 1];
    const earth = L.earth = J.makeEarth(30); earth.position.set(0, 1.2, -900); earth.visible = false; L.root.add(earth);
    L.moon = J.sph(4, 12, 8, J.M('moonD', { basic: true, color: 0xcfcabc, fog: false }), 60, 20, -700, L.root); L.moon.visible = false;
    // re-entry plasma and the sky/sea seen through the window, just outside the glass
    const pane = (col, op, far) => { const m = new THREE.Mesh(new THREE.PlaneGeometry(far ? 30 : 3.4, far ? 20 : 2.2), new THREE.MeshBasicMaterial({ color: col, transparent: true, opacity: op, depthWrite: false, fog: false })); m.position.set(0, 1.4, far ? -14 : -1.65); m.visible = false; L.root.add(m); return m; };
    L.plasma = pane(0xff7a20, 0); L.skyP = pane(0xb4d4ec, 1, true); L.seaP = pane(0x0c2a40, 1);
    L.chuteCan = new THREE.Mesh(new THREE.SphereGeometry(1.6, 10, 6, 0, Math.PI * 2, 0, Math.PI / 2), new THREE.MeshBasicMaterial({ color: 0xe8642a, side: THREE.DoubleSide })); L.chuteCan.position.set(.5, 3.2, -7); L.chuteCan.visible = false; L.root.add(L.chuteCan);
    J.addCol(-.42, .0, .42, 1.08, -1, 1.3);
    P.lowG = true; L.noJump = true; L.bounds = [-1.1, -1.2, 1.1, 1.3];
    L.every((dt) => { if (L.earth.visible) L.earth.userData.clouds.rotation.y += dt * .01; });
  },
  stages: [
    async (L) => {
      RT.setPos(.6, -.4, 0); P.eye = 1.5;
      L.recede = 1.6; L.every((dt) => { if (L.recede && L.out.visible) L.out.position.z -= dt * L.recede; });
      toast('Day 1.', 'Gün 1.', 2); await L.wait(2);
      toast('Through the window: Odyssey 9, still docked to the station.', 'Pencereden: Odyssey 9, hâlâ istasyona kenetli.', 3.5); await L.wait(2.5);
      A.boom(.4); P.shake = .4;
      for (let i = 0; i < 90; i++) { L.ship.rotation.z = Math.sin(i * .05) * .02 + i * .006; L.ship.scale.y = .55 * (1 - i * .004); await L.wait(1 / 60); }
      toast('The hull folds in half, as if something huge were closing its hand.', 'Gövde ikiye katlanıyor, dev bir şey elini kapatıyormuş gibi.', 4.5);
      await L.wait(3);
      await RT.say(L, 'case', 'This is Case. Pod 2. Odyssey 9 is gone. Oxygen for a hundred and forty days. I\'m recording, whether anyone hears or not.', 'Burası Case. Kapsül 2. Odyssey 9 gitti. Yüz kırk günlük oksijen var. Duyan olsa da olmasa da kaydediyorum.', 'ROOM', 6);
      L.recede = 0; for (let i = 0; i < 120; i++) { L.out.position.z -= .5 + i * .01; L.outLight.i *= .97; await L.wait(1 / 60); }
      L.out.visible = false; L.outLight.i = 0;
    },
    async (L) => {
      await J.ui.fade(1, .5); await J.ui.card('', T('Day 23', 'Gün 23'), '', '', J.auto ? .2 : 1.8); L.out.visible = false; setClock(L, '21.09.2011', 14, 2); await J.ui.fade(0, .5);
      await use(L, 1.2, 1.3, -.5, 'Change the CO2 cartridge (hold)', 'CO2 kartuşunu değiştir (basılı tut)', { hold: 1.8, r: 2 });
      A.clip(.5); toast('Air scrubber: OK. 117 days left.', 'Hava temizleyici: tamam. 117 gün kaldı.', 3);
      await L.wait(2.5);
      A.knuckle(.35, 0, 2); await L.wait(.8);
      toast('Two knocks from the drawer under the couch.', 'Koltuğun altındaki çekmeceden iki vuruş.', 3.5);
      await L.wait(2);
      await RT.say(L, '', 'Case? It\'s me. Darren. It\'s really tight in here.', 'Case? Benim. Darren. Burası çok dar.', 'NEAR', 4);
      await RT.say(L, 'case', 'Darren is dead. I watched his recording.', 'Darren öldü. Kaydını izledim.', 'ROOM', 3);
    },
    async (L) => {
      await J.ui.fade(1, .5); await J.ui.card('', T('Day 41', 'Gün 41'), '', '', J.auto ? .2 : 1.8); L.out.visible = false; setClock(L, '09.10.2011', 3, 40); await J.ui.fade(0, .5);
      A.knuckle(.3, 0, 2);
      await RT.say(L, '', 'Case, open it. It\'s cold. Please.', 'Case, aç şunu. Soğuk. Lütfen.', 'NEAR', 3.5);
      const k = await G.choose(T('The drawer under the couch:', 'Koltuğun altındaki çekmece:'), [T('Tape it shut. Don\'t open it.', 'Bantla. Açma.'), T('Open it', 'Aç')]);
      if (k === 1) {
        RT.flag('podLocker', 'OPEN'); A.hinge(.4, true);
        for (let i = 0; i <= 40; i++) { L.drawer.position.z = .5 - i / 40 * .55; await L.wait(1 / 60); }
        await L.wait(1); toast('The drawer is empty. Only very cold air. The knocking now comes from behind you.', 'Çekmece boş. İçinde yalnızca buz gibi bir hava. Vurma sesi şimdi arkandan geliyor.', 5);
        A.knuckle(.4, -.8, 2); await L.wait(2.5);
        toast('The pod network shows two suit signals.', 'Kapsül ağı iki kıyafet sinyali gösteriyor.', 4);
      } else {
        RT.flag('podLocker', 'SEALED'); A.nz(.6, .08, 2400, 2);
        for (let i = 0; i < 3; i++) J.box(.04, .32, .005, J.col(0x8a8a80), -.2 + i * .2, .17, .07, L.root);
        toast('You tape the drawer shut. The knocking goes on for ten more days, then stops.', 'Çekmeceyi bantlıyorsun. Vurmalar on gün daha sürüyor, sonra kesiliyor.', 5);
      }
      await L.wait(3);
    },
    async (L) => {
      await J.ui.fade(1, .5); await J.ui.card('', T('Day 137', 'Gün 137'), T('13 January 2012', '13 Ocak 2012'), '', J.auto ? .2 : 2.2);
      RT.setPos(.6, -.4, 0); L.out.visible = false; setClock(L, '13.01.2012', 21, 15); L.earth.visible = true; L.moon.visible = true; await J.ui.fade(0, .5);
      const end = J.endingOf(); RT.flag('ending', end);
      // Earth grows in the window: from a blue marble to the whole view
      const E = L.earth; let ez = -900, ey = 1.2; const ease = async (toZ, toY, secs) => { const z0 = ez, y0 = ey, n = Math.round(secs * 60); for (let i = 1; i <= n; i++) { const k = i / n, s = k * k * (3 - 2 * k); ez = z0 + (toZ - z0) * s; ey = y0 + (toY - y0) * s; E.position.set(0, ey, ez); await L.wait(1 / 60); } };
      toast('Through the window: Earth.', 'Pencereden: Dünya.', 3);
      const grow = ease(-260, -6, J.auto ? .5 : 9);
      if (end !== 'NOBODY') await RT.say(L, 'nick', 'Pod 2, this is Houston. We have you. You\'re coming down in the Pacific.', 'Kapsül 2, burası Houston. Sizi görüyoruz. Pasifik\'e iniyorsunuz.', 'GROUND', 4.5);
      else { await RT.say(L, 'case', 'Re-entry in ten. Nine.', 'Girişe on. Dokuz.', 'ROOM', 2.5); await RT.say(L, '', 'Eight. Seven.', 'Sekiz. Yedi.', 'NEAR', 2.5); toast('The second voice is yours.', 'İkinci ses senin sesin.', 3); }
      await grow;
      // the approach and re-entry: you steer, the pod shakes, the window burns
      toast('Entry corridor. Steer Pod 2 into the green box and keep it there.', 'Giriş koridoru. Kapsül 2\'yi yeşil kutuya sok ve orada tut.', 4);
      A.nz(14, .3, 500, 1, 0, 'lowpass');
      let hot = false;
      await J.steer(L, { secs: 11, turb: 1.1, shake: .3, title: ['POD 2 · ENTRY ANGLE', 'KAPSÜL 2 · GİRİŞ AÇISI'], onFrame: (k) => {
        const a = Math.min(1, k * 1.4); ez = -260 + 200 * a; ey = -6 - 20 * a; E.position.set(0, ey, ez);
        const h = J.clamp((k - .3) / .4, 0, 1);
        if (h > 0 && !hot) { hot = true; L.plasma.visible = true; toast('Re-entry. The window is burning. Hold on.', 'Atmosfere giriş. Pencere yanıyor. Sıkı tutun.', 3); }
        if (hot) { L.plasma.material.opacity = .55 * h + Math.random() * .3 * h; L.plasma.material.color.setHSL(.06 + Math.random() * .03, 1, .5 + Math.random() * .1); J.post.uRed.value = .35 * h; }
        if (k > .85) E.visible = false;
      } });
      E.visible = false; L.moon.visible = false; L.plasma.visible = false; L.skyP.visible = true; J.post.uRed.value = 0; P.shake = .15;
      // one job: the parachute
      A.tone(880, .4, 'square', .05); A.tone(880, .4, 'square', .05, 0, 880, .01, .6);
      toast('The main parachute did not open. Pull it by hand.', 'Ana paraşüt açılmadı. Paraşütü elle çek.', 3.5);
      const hx = L.chute.position.x + .15, hy = L.chute.position.y, hz = L.chute.position.z;
      L.obj(T('Pull the red PARACHUTE handle', 'Kırmızı PARAŞÜT kolunu çek'), [hx, hy, hz]);
      await use(L, hx, hy, hz, 'Pull the parachute', 'Paraşütü çek', { r: 2.6 });
      L.obj('', null);
      for (let i = 0; i <= 12; i++) { L.chuteH.position.x = .06 + i / 12 * .18; await L.wait(1 / 60); }
      A.thud(.5); P.shake = .6; L.chuteCan.visible = true;
      for (let i = 0; i < 40; i++) { P.yaw += J.angDiff(P.yaw, 0) * .12; P.pitch *= .9; L.chuteCan.position.y = 3.2 - i * .015; L.chuteCan.rotation.z = Math.sin(i * .3) * .2; await L.wait(1 / 60); }
      toast('Only half of it opens. Too fast.', 'Yalnızca yarısı açılıyor. Çok hızlı.', 3);
      // sky to sea; the hit
      for (let i = 0; i < (J.auto ? 20 : 150); i++) { L.skyP.material.color.lerp(new THREE.Color(0x6a9ac0), .015); P.shake = .2 + i * .002; await L.wait(1 / 60); }
      L.chuteCan.visible = false; L.skyP.visible = false; L.seaP.visible = true;
      A.boom(1); A.thud(1); P.shake = 1.4; J.post.uGl.value = 1; $('fade').style.transition = 'none'; $('fade').style.background = '#fff'; $('fade').style.opacity = 1;
      await L.wait(.15); $('fade').style.transition = ''; $('fade').style.opacity = 0; await L.wait(.3); $('fade').style.background = '';
      RT.setPos(.3, -.5, .4); P.roll = .35;
      J.post.uGl.value = 0; A.nz(3, .3, 400, 1, 0, 'lowpass');
      toast(end === 'NOBODY' ? 'Water is coming in through the window seal.' : 'The pod hits the Pacific. Everything goes quiet.', end === 'NOBODY' ? 'Pencere contasından su giriyor.' : 'Kapsül Pasifik\'e çarpıyor. Her şey susuyor.', 4);
      await L.wait(3.5); P.roll = 0; P.shake = 0;
      await J.ui.fade(1, 1.2);
      const txt = ({
        ALONE: ['The Pacific, 13 January 2012. Case O. is pulled from Pod 2. He doesn\'t say a word.', 'Pasifik, 13 Ocak 2012. Case O. Kapsül 2\'den çıkarılıyor. Tek kelime etmiyor.'],
        ECHO: ['The Pacific, 13 January 2012. The rescue team\'s camera shows two heat signatures in Pod 2. Only Case climbs out.', 'Pasifik, 13 Ocak 2012. Kurtarma ekibinin kamerası Kapsül 2\'de iki ısı izi görüyor. Dışarı yalnızca Case çıkıyor.'],
        SEVENTH: ['The Pacific, 13 January 2012. The rescue team\'s camera shows three heat signatures in Pod 2. Case climbs out. The pod is empty when they look again.', 'Pasifik, 13 Ocak 2012. Kurtarma ekibinin kamerası Kapsül 2\'de üç ısı izi görüyor. Case dışarı çıkıyor. Tekrar baktıklarında kapsül boş.'],
        NOBODY: ['The Pacific, 13 January 2012. Pod 2\'s parachute opens. By the time the helicopter arrives, the pod is sinking. Nobody climbs out.', 'Pasifik, 13 Ocak 2012. Kapsül 2\'nin paraşütü açılıyor. Helikopter vardığında kapsül batıyor. Kimse çıkmıyor.']
      })[end];
      await J.ui.card('', T(...J.ENDINGS[end]), T(...txt), '', J.auto ? .3 : 6);
    }
  ]
};

/* =====================================================================
   APRIL 2016 · THE PACIFIC · a salvage ship brings Pod 2 up from 4,100 m
   ===================================================================== */
const DECK = LV.carve(14, 23, (c) => { c.rect(1, 1, 12, 21, 'd'); });
// the salvage ship's own paint: green-grey deck plates, a white-painted bulwark and house, a navy hull, container sides; all streaked with rust
const shipTextures = () => {
  if (J._tex.shipDeck) return;
  const mk = (key, w, h, fn) => { const c = document.createElement('canvas'); c.width = w; c.height = h; const x = c.getContext('2d'); fn(x, J.seed(key.length * 131 + 7)); const d = x.getImageData(0, 0, w, h), a = d.data; for (let i = 0; i < a.length; i += 4) for (let k = 0; k < 3; k++) a[i + k] = Math.round(a[i + k] / 12) * 12; x.putImageData(d, 0, 0); J._tex[key] = J.canvasTex(c); };
  const noise = (x, r, w, h, rgb, n) => { for (let y = 0; y < h; y++) for (let i = 0; i < w; i++) { const v = (r() - .5) * n; x.fillStyle = `rgb(${rgb[0] + v | 0},${rgb[1] + v | 0},${rgb[2] + v | 0})`; x.fillRect(i, y, 1, 1); } };
  const rust = (x, r, w, h, n, col = '120,58,30') => { for (let k = 0; k < n; k++) { const sx = r() * w | 0, sy = r() * h | 0; x.fillStyle = `rgba(${col},${.25 + r() * .35})`; x.fillRect(sx, sy, 1 + r() * 2 | 0, 2 + r() * 10 | 0); } };
  mk('shipDeck', 64, 64, (x, r) => {
    noise(x, r, 64, 64, [78, 90, 78], 16);
    x.fillStyle = 'rgba(30,34,30,.8)'; x.fillRect(0, 0, 64, 1); x.fillRect(0, 32, 64, 1); x.fillRect(0, 0, 1, 64); x.fillRect(40, 0, 1, 32); x.fillRect(18, 32, 1, 32);   // plate seams
    for (let k = 0; k < 2; k++) { x.fillStyle = `rgba(122,66,34,${.2 + r() * .2})`; x.beginPath(); x.ellipse(r() * 64, r() * 64, 2 + r() * 6, 1 + r() * 4, r() * 3, 0, 7); x.fill(); }
    for (let k = 0; k < 14; k++) { x.fillStyle = 'rgba(170,176,160,.35)'; x.fillRect(r() * 64 | 0, r() * 64 | 0, 2 + r() * 6 | 0, 1); }
    for (let i = 0; i < 64; i += 4) { x.fillStyle = 'rgba(40,44,40,.5)'; x.fillRect(i, 1, 1, 1); x.fillRect(i, 33, 1, 1); }   // weld beads
  });
  mk('shipBulwark', 32, 32, (x, r) => { noise(x, r, 32, 32, [200, 198, 188], 12); rust(x, r, 32, 32, 3); x.fillStyle = 'rgba(60,60,58,.5)'; x.fillRect(0, 30, 32, 2); });
  mk('shipHouse', 64, 64, (x, r) => { noise(x, r, 64, 64, [206, 202, 190], 10); x.fillStyle = 'rgba(90,90,86,.5)'; x.fillRect(0, 0, 64, 1); x.fillRect(31, 0, 1, 64); rust(x, r, 64, 64, 5); });
  mk('shipHull', 64, 64, (x, r) => { noise(x, r, 64, 64, [34, 46, 64], 10); rust(x, r, 64, 64, 6, '110,52,30'); x.fillStyle = 'rgba(20,24,30,.6)'; x.fillRect(0, 21, 64, 1); x.fillRect(0, 43, 64, 1); });
  mk('shipCont', 32, 32, (x, r) => { noise(x, r, 32, 32, [196, 196, 196], 10); for (let i = 0; i < 32; i += 4) { x.fillStyle = 'rgba(0,0,0,.22)'; x.fillRect(i, 0, 1, 32); x.fillStyle = 'rgba(255,255,255,.18)'; x.fillRect(i + 2, 0, 1, 32); } rust(x, r, 32, 32, 2, '90,50,30'); });
};
J.P_PACIFIC = {
  crew: 'nick', cam: 14, date: '04.04.2016', clock: [5, 50], amb: 'europa', quiet: true, place: 'Pacific',
  cardT: [['The Pacific', 'Pasifik'], ['Nick Stewart · salvage ship', 'Nick Stewart · kurtarma gemisi'], ['4 April 2016 · dawn', '4 Nisan 2016 · şafak']],
  helpT: ['A salvage ship in the Pacific. Watch the crane bring Pod 2 up, open its hatch and take the black box.', 'Pasifik\'te bir kurtarma gemisi. Vincin Kapsül 2\'yi çıkarmasını izle, kapağını aç ve kara kutuyu al.'],
  build(L) {
    LV.env({ fog: [0x7a8494, 60, 360], hemi: [0xc8cede, 0x2a3446, 1.05], sun: [0xffc08a, .95, [-40, 25, -200]] });
    LV.sky(L, { n: 150 });
    J.sph(14, 16, 10, J.M('sunD', { basic: true, color: 0xffb070, fog: false }), -90, 10, -420, L.root);
    { const c = document.createElement('canvas'); c.width = 8; c.height = 128; const x = c.getContext('2d'), g = x.createLinearGradient(0, 0, 0, 128); g.addColorStop(0, 'rgba(232,160,112,0)'); g.addColorStop(.62, 'rgba(232,160,112,.5)'); g.addColorStop(.8, 'rgba(240,184,130,.55)'); g.addColorStop(1, 'rgba(240,184,130,0)'); x.fillStyle = g; x.fillRect(0, 0, 8, 128);
      const hz = new THREE.Mesh(new THREE.PlaneGeometry(2400, 140), new THREE.MeshBasicMaterial({ map: J.smoothTex(c), transparent: true, fog: false, depthWrite: false })); hz.position.set(0, 30, -520); L.root.add(hz); }
    shipTextures();
    // the work deck: painted steel plates, low bulwarks with a pipe rail on top
    L.grid(DECK, { d: { floor: 'shipDeck', wall: 'shipBulwark', h: .62 } }, {});
    L.surf = () => 'metal';
    const at = (a, b) => L.at(a, b);
    const X0 = 2.5, X1 = 32.5, Z0 = 2.5, Z1 = 55, CX = (X0 + X1) / 2;
    const paint = (c) => J.col(c, { spec: 0x222222, shin: 8 });
    const rail = paint(0xd8d2c0), navy = J.M('shipHullM', { tex: 'shipHull', color: 0xffffff, spec: 0x111111, shin: 6 }), red = paint(0x8a2a1e);
    // the hull under and around the deck, a pointed bow beyond the bridge, a red waterline
    {
      const outline = (pad) => { const sh = new THREE.Shape(), l = X0 - .25 - pad, r = X1 + .25 + pad; sh.moveTo(l, Z0 - .6 - pad); sh.lineTo(r, Z0 - .6 - pad); sh.lineTo(r, 62); sh.quadraticCurveTo(r, 74 + pad, CX, 82 + pad * 1.5); sh.quadraticCurveTo(l, 74 + pad, l, 62); sh.closePath(); return sh; };
      const noCap = new THREE.MeshBasicMaterial({ visible: false });
      const slab = (pad, depth, top, mat) => { const g = new THREE.ExtrudeGeometry(outline(pad), { depth, bevelEnabled: false, curveSegments: 6 }); g.rotateX(Math.PI / 2); g.translate(0, top, 0); const m = new THREE.Mesh(g, [noCap, mat]); L.root.add(m); return m; };
      slab(0, 4.2, .62, navy);          // the hull sides, open at the top so the deck shows
      slab(.04, 1.7, -1.45, red);       // the red waterline band
      // the fore deck under the bridge house (seen over the rail, not walked on)
      const fd = new THREE.Mesh(new THREE.PlaneGeometry(X1 - X0, 27), J.M('shipDeckM2', { tex: 'shipDeck', color: 0xd8d8d8 })); fd.rotation.x = -Math.PI / 2; fd.position.set(CX, .01, Z1 + 13.5); fd.geometry.attributes.uv.array.forEach((v, i, arr) => { arr[i] = v * (i % 2 ? 10 : 12); }); fd.material.map.wrapS = fd.material.map.wrapT = THREE.RepeatWrapping; L.root.add(fd);
    }
    // pipe rail on the bulwark: posts every 2.5 m, two rails, a capping strip
    for (const [ax, az, bx, bz] of [[X0, Z0, X0, Z1], [X1, Z0, X1, Z1], [X0, Z0, X1, Z0], [X0, Z1, X1, Z1]]) {
      const len = Math.hypot(bx - ax, bz - az), mx = (ax + bx) / 2, mz = (az + bz) / 2, alongX = Math.abs(bx - ax) > 1;
      J.box(alongX ? len : .14, .05, alongX ? .14 : len, rail, mx, .645, mz, L.root);
      for (const y of [.95, 1.25]) { const r = J.cyl(.03, .03, len, 5, rail, mx, y, mz, L.root); if (alongX) r.rotation.z = Math.PI / 2; else r.rotation.x = Math.PI / 2; }
      for (let t = 0; t <= len + .01; t += 2.5) J.cyl(.035, .035, .65, 5, rail, ax + (bx - ax) * t / len, .97, az + (bz - az) * t / len, L.root);
    }
    // walkway lines and the crane's no-go hatching
    const yl = J.M('deckLine', { color: 0xd8b02a, spec: 0x111111, shin: 4 });
    for (const lx of [CX - 3.6, CX + 3.6]) J.box(.14, .012, 40, yl, lx, .006, 33, L.root);
    J.box(7.2, .012, .14, yl, CX, .006, 13, L.root);
    { const hzd = new THREE.Mesh(new THREE.RingGeometry(1.7, 2.6, 16), J.M('crHz', { tex: 'hazard', po: true })); hzd.rotation.x = -Math.PI / 2; hzd.position.set(at(6, 2)[0], .008, at(6, 2)[1]); L.root.add(hzd); }
    // the bridge house: two decks of white-painted steel streaked with rust, a dark window band, the funnel and the mast
    {
      const wh = J.M('shipHouseM', { tex: 'shipHouse', color: 0xa8a49a, spec: 0x111111, shin: 6 }), glass = J.col(0x1a2228, { spec: 0xffffff, shin: 80 });
      J.wbox(22, 3.2, 10, 'shipHouse', CX, 1.6, 63, L.root).material = wh;
      J.box(18, 3, 7.5, wh, CX, 4.7, 63.5, L.root);
      J.box(18.1, 1.05, 7.6, glass, CX, 5.1, 63.5, L.root);
      for (let i = 0; i < 7; i++) J.box(1.7, .7, .05, J.M('shipWin2', { basic: true, color: 0xf0c890 }), CX - 7.2 + i * 2.4, 5.12, 59.72, L.root);
      J.box(19, .15, 9, J.col(0x3a3c40), CX, 6.25, 63.5, L.root);
      for (let i = 0; i < 9; i++) { const pw = J.cyl(.22, .22, .05, 8, J.col(0x1a2228), CX - 9 + i * 2.25, 1.7, 57.98, L.root); pw.rotation.x = Math.PI / 2; }   // portholes
      const fun = J.cyl(1.2, 1.4, 3.2, 8, wh, CX + 5, 7.6, 66, L.root); J.cyl(1.22, 1.22, .5, 8, J.col(0x2a5a9a), CX + 5, 8.4, 66, L.root); J.cyl(1.23, 1.23, .4, 8, J.col(0x141414), CX + 5, 9.1, 66, L.root);
      J.cyl(.12, .16, 7, 5, J.col(0xb8b4a8), CX, 9.6, 63, L.root); J.box(2.6, .1, .3, J.col(0x9a9890), CX, 11.6, 63, L.root);
      const radar = J.box(2.2, .12, .22, J.col(0x222222), CX, 12.3, 63, L.root); L.every(() => { radar.rotation.y += .03; });
      J.box(.2, .2, .2, J.M('mastL', { basic: true, color: 0xff3020 }), CX, 13.2, 63, L.root);
      for (const sd of [-1, 1]) { const lb = J.cyl(.7, .7, 3.2, 8, J.col(0xd8601e), CX + sd * 10.6, 3.6, 62, L.root); lb.rotation.x = Math.PI / 2; }   // lifeboats
      L.light(CX, 6, 56, 0xffe0b0, .6, 14, { always: true });
    }
    // the sea
    const sea = new THREE.Mesh(new THREE.PlaneGeometry(900, 900, 30, 30), J.M('sea', { color: 0x2a4a68, spec: 0xffd0a0, shin: 40 })); sea.rotation.x = -Math.PI / 2; sea.position.y = -2.2; L.root.add(sea);
    const pa = sea.geometry.attributes.position;
    L.every(() => { for (let i = 0; i < pa.count; i++) pa.setZ(i, Math.sin(pa.getX(i) * .05 + J.T * .8) * .5 + Math.cos(pa.getY(i) * .07 + J.T * .6) * .4); pa.needsUpdate = true; P.roll = Math.sin(J.T * .5) * .015; });
    // the crane at the stern: pedestal, a cab that slews, a boom that luffs; the cable hangs from the boom tip
    const yel = J.col(0xd4a41e, { spec: 0x332200, shin: 10 }), dkc = J.col(0x2a2a2a);
    const cr = new THREE.Group(); cr.position.set(at(6, 2)[0], 0, at(6, 2)[1]); L.root.add(cr);
    J.cyl(.9, 1.1, 3.6, 8, yel, 0, 1.8, 0, cr); J.cyl(1.2, 1.2, .3, 8, dkc, 0, 3.75, 0, cr);
    const slew = new THREE.Group(); slew.position.y = 3.9; cr.add(slew);
    J.box(2.2, 1.6, 2.4, yel, 0, .8, -.6, slew); J.box(1.0, .9, .05, J.col(0x1a2228, { spec: 0xffffff, shin: 80 }), .5, 1.05, .61, slew);
    J.box(1.6, .5, .6, dkc, 0, .5, -1.9, slew);   // winch drum housing
    const luff = new THREE.Group(); luff.position.set(0, 1.2, .4); slew.add(luff);
    const LB = 13;
    J.box(.7, .7, LB, yel, 0, 0, LB / 2, luff); J.box(.5, .5, LB * .6, dkc, 0, .3, LB * .3, luff);
    J.cyl(.32, .32, .3, 8, dkc, 0, 0, LB, luff).rotation.z = Math.PI / 2;   // sheave
    L.cable = J.cyl(.035, .035, 1, 4, J.col(0x1a1a1a), 0, 0, 0, L.root);
    J.addCol(cr.position.x - 1.1, cr.position.z - 1.1, cr.position.x + 1.1, cr.position.z + 1.1, -1, 6);
    L.light(cr.position.x, 7, cr.position.z - 4, 0xfff0d0, 1.2, 26, { always: true });
    // point the boom at a load and hang the cable from its tip to the load's lifting eye
    const tip = new THREE.Vector3();
    L.aimCrane = (px, py, pz) => {
      const dx = px - cr.position.x, dz = pz - cr.position.z, d = Math.min(LB * .97, Math.max(2, Math.hypot(dx, dz)));
      slew.rotation.y = Math.atan2(dx, dz); luff.rotation.x = -Math.acos(d / LB);
      L.root.updateMatrixWorld(true); tip.set(0, -.35, LB); luff.localToWorld(tip);
      const top = py + 2.9, len = Math.max(.2, tip.y - top);
      L.cable.position.set(px, top + len / 2, pz); L.cable.scale.y = len; L.cable.visible = true;
    };
    L.pod = J.makePod(2); L.pod.position.set(at(6, 2)[0], -22, at(6, 2)[1] - 9); L.root.add(L.pod);
    L.aimCrane(L.pod.position.x, L.pod.position.y, L.pod.position.z);
    L.chief = LV.npc(L, 'chief', at(9, 12)[0], at(9, 12)[1], Math.PI, { look: true });
    // deck clutter: crates, two containers, bollards, coiled rope, life rings on the rail, a small ROV under a tarp
    for (const [cx, cz] of [[2, 18], [11, 18], [2, 6]]) L.solid(J.prop.crate(L.root, 1.6, 1.4, 1.6), ...at(cx, cz), 1.6, 1.6, 1.4);
    for (const [cz, col] of [[11, 0x2a5a8a], [13.6, 0xa8442a]]) { const [x, z] = at(11, cz); const cn = J.box(2.4, 2.6, 6, J.M('cont' + col, { tex: 'shipCont', color: col, spec: 0x111111, shin: 6 }), x + .4, 1.3, z, L.root); J.addCol(x + .4 - 1.2, z - 3, x + .4 + 1.2, z + 3, -1, 2.6); }
    for (const [bx, bz] of [[X0 + .6, 10], [X0 + .6, 30], [X0 + .6, 48], [X1 - .6, 22], [X1 - .6, 40]]) { for (const o of [-.35, .35]) J.cyl(.16, .2, .55, 6, J.col(0x2a2a2c), bx, .27, bz + o, L.root); J.box(.12, .12, .9, J.col(0x2a2a2c), bx, .45, bz, L.root); }
    for (const [rx, rz] of [[X0 + 1.4, 24], [X1 - 1.6, 30]]) for (let i = 0; i < 4; i++) { const t = new THREE.Mesh(new THREE.TorusGeometry(.45 - i * .02, .06, 4, 10), J.col(0xb8a070)); t.rotation.x = Math.PI / 2; t.position.set(rx, .06 + i * .1, rz); L.root.add(t); }
    for (const [lx, lz, ry] of [[X0 + .12, 18, Math.PI / 2], [X1 - .12, 34, -Math.PI / 2], [CX - 6, Z1 - .12, Math.PI]]) { const lr = new THREE.Mesh(new THREE.TorusGeometry(.32, .07, 4, 10), J.col(0xd8401e)); lr.position.set(lx, 1.05, lz); lr.rotation.y = ry; L.root.add(lr); }
    { const [x, z] = at(2, 10); const rov = new THREE.Group(); rov.position.set(x + .3, 0, z); L.root.add(rov); J.box(1.6, 1.1, 2.2, J.col(0xd8b02a), 0, .75, 0, rov); J.box(1.7, .1, 2.3, J.col(0x2a2a2a), 0, .2, 0, rov); for (const sx of [-.85, .85]) for (const sz of [-1.1, 1.1]) J.box(.08, 1.4, .08, J.col(0x2a2a2a), sx, .7, sz, rov); J.cyl(.15, .15, .3, 8, J.col(0x1a1a1a), 0, .8, 1.15, rov).rotation.x = Math.PI / 2; J.addCol(x + .3 - .9, z - 1.2, x + .3 + .9, z + 1.2, -1, 1.5); }
    // floodlights on posts along both rails
    for (const cz of [4, 10, 16]) for (const cx of [1, 12]) { const [x, z] = at(cx, cz); J.cyl(.08, .08, 5, 5, J.col(0x555555), x, 2.5, z, L.root); J.box(.5, .3, .3, J.M('flood', { basic: true, color: 0xfff2d0 }), x, 5, z, L.root); L.light(x, 4.6, z, 0xfff0d0, 1.0, 16, { always: true }); }
    L.pickup(at(11, 2)[0], at(11, 2)[1], 'gold', 1, { id: 'gold8' });
  },
  stages: [
    async (L) => {
      LV.setPos(L.at(6, 15)[0], L.at(6, 15)[1], 0);
      await say(L, 'chief', 'Four thousand one hundred metres. The sonar found it three days ago. Pod 2.', 'Dört bin yüz metre. Sonar üç gün önce buldu. Kapsül 2.');
      await say(L, 'nick', 'Four years down there.', 'Dört yıl orada.');
      const p = L.pod, end = [L.at(6, 6)[0], L.at(6, 6)[1]], [ccx, ccz] = L.at(6, 2);
      A.hinge(.3, true);
      for (let i = 0; i <= 300; i++) {
        // up out of the water behind the stern, then slewed round over the side and set down on the deck
        const k = i / 300, up = Math.min(1, k * 1.6), sw = Math.max(0, (k - .62) / .32), sws = sw * sw * (3 - 2 * Math.min(1, sw)), dn = Math.max(0, (k - .94) / .06);
        const a = Math.PI * (1 - Math.min(1, sws)), r = 9 + (end[1] - ccz - 9) * Math.min(1, sws);
        p.position.set(ccx + Math.sin(a) * r, -22 + up * 23.4 - dn * 1.4 + Math.sin(J.T) * .05 * (1 - dn), ccz + Math.cos(a) * r);
        L.aimCrane(p.position.x, p.position.y, p.position.z);
        await L.wait(1 / 60);
      }
      p.position.set(end[0], 0, end[1]); L.aimCrane(p.position.x, 0, p.position.z); A.thud(.6); P.shake = .3;
      J.addCol(end[0] - 1.5, end[1] - 1.5, end[0] + 1.5, end[1] + 2.4, -1, 3);
      await walkTo(L, 'Go to the pod', 'Kapsüle git', end[0], end[1] + 3.6, 2);
    },
    async (L) => {
      const [x, z] = [L.at(6, 6)[0], L.at(6, 6)[1] + 3.2];
      await use(L, x, 1.5, z, 'Open the hatch (hold)', 'Kapağı aç (basılı tut)', { hold: 1.6, r: 2.4 });
      A.door(.6); A.nz(1.5, .15, 900, 1);
      const e = RT.f('ending') || J.endingOf();
      if (e === 'NOBODY') {
        toast('The pod is empty. Under the strap: the black box, and forty-one keys on a cord.', 'Kapsül boş. Kayışın altında kara kutu ve bir ipe dizilmiş kırk bir anahtar.', 5);
        await say(L, 'nick', 'Case...', 'Case...');
      } else {
        await say(L, 'nick', 'They pulled Case out of here in 2012. Nobody thought to take the recorder.', 'Case\'i 2012\'de buradan çıkardılar. Kayıt cihazını almayı kimse düşünmemiş.');
        toast('Under the strap: the black box. Next to it, ' + (RT.f('crossing') === 'OUTER' ? 'half a pencil.' : 'a chipped blue mug.'), 'Kayışın altında kara kutu. Yanında ' + (RT.f('crossing') === 'OUTER' ? 'yarım bir kalem.' : 'çatlak mavi bir kupa.'), 5);
      }
      await use(L, x, 1.1, z - .6, 'Take the black box', 'Kara kutuyu al', { r: 2.6 });
      A.clip(.4); toast('The black box. Odyssey 9 · CVR.', 'Kara kutu. Odyssey 9 · CVR.', 3);
      await L.wait(2);
      if (e === 'NOBODY') {
        await J.ui.fade(1, 1.2);
        J.save.endings = J.save.endings || {}; J.save.endings.NOBODY = 1; J.saveNow();
        await J.ui.card(T('ENDING', 'SON'), T(...J.ENDINGS.NOBODY), T('The black box goes to Houston. There is no one left to tell it to.', 'Kara kutu Houston\'a gidiyor. Anlatılacak kimse kalmadı.'), '', J.auto ? .3 : 6);
      }
    }
  ]
};

/* ---- 2016, the listening room: the endings ---- */
{
  const S12 = J.SCENES && J.SCENES[11];
  if (S12) {
    S12.skipIf = () => (RT.f('ending') || J.endingOf()) === 'NOBODY';
    S12.stages.push(async (L) => {
      const e = RT.f('ending') || J.endingOf(), gold = Object.keys(J.save.gold || {}).length >= J.GOLD_TOTAL;
      J.save.endings = J.save.endings || {}; J.save.endings[e] = 1; if (gold) J.save.endings.GOLD = 1; J.saveNow();
      if (RT.f('pressTruth')) await RT.say(L, 'nick', e === 'WITNESS' ? 'In 2012 you told those cameras everything and they called you mad. Today the tape agrees with you.' : 'You told the cameras at the gate. Nobody believed you. I did.', e === 'WITNESS' ? '2012\'de o kameralara her şeyi anlattın, sana deli dediler. Bugün kaset seninle aynı şeyi söylüyor.' : 'Kapıda kameralara anlattın. Kimse inanmadı. Ben inandım.', 'ROOM', 5);
      if (RT.f('joeConfront') || RT.f('drillSecret') === false) await RT.say(L, 'nick', 'Your August log says Joe was talking into a radio with no battery. Nobody read it in time.', 'Ağustos kaydında Joe\'nun pilsiz bir telsize konuştuğu yazıyor. Kimse zamanında okumadı.', 'ROOM', 5);
      if (e === 'SEVENTH') { await L.wait(1); await RT.say(L, 'nick', 'One more thing. The heat camera in this room. It shows three of us.', 'Bir şey daha. Bu odadaki ısı kamerası. Üç kişi gösteriyor.', 'ROOM', 4); toast('There are two people in the room. Nick looks at the empty chair next to you.', 'Odada iki kişi var. Nick yanındaki boş sandalyeye bakıyor.', 4.5); await L.wait(3); }
      if (J.echoLike(e)) {
        await L.wait(1.5);
        J.ui.toast(T('After she leaves, you rewind the tape one more time.', 'Annesi gidince kaseti bir kez daha geri sarıyorsun.'), 4); await L.wait(3);
        RT.playback(true); A.kies({ seg: 'A', vol: .3, filter: 'radio', rate: .85, label: T('the tape, after the end', 'kaset, bitişten sonra') });
        await RT.say(L, '', 'Keis.', 'Keis.', 'TAPE', 2.5); RT.playback(false);
        J.ui.toast(T('At the very end, in your own voice: "Keis." You never said it.', 'En sonda, kendi sesinle: "Keis." Bunu hiç söylemedin.'), 5); await L.wait(4);
      }
      if (gold) {
        await L.wait(1);
        await RT.say(L, 'nick', 'One more thing. The army never found Lang. We did, last week. Under Hangar 39-B, in the empty crate B-7 came out of.', 'Bir şey daha. Ordu Lang\'i hiç bulamadı. Biz geçen hafta bulduk. Hangar 39-B\'nin altında, B-7\'nin çıktığı boş kasada.', 'ROOM', 5);
        await RT.say(L, 'case', 'Joe said they promised him. Who did?', 'Joe ona söz verdiklerini söyledi. Kim?', 'ROOM', 3);
        await RT.say(L, 'nick', 'There was a note in the crate. "Seven went. Seven came back."', 'Kasada bir not vardı. "Yedi kişi gitti. Yedi kişi döndü."', 'ROOM', 4.5);
        await RT.say(L, 'case', 'Six of us went, Nick.', 'Altı kişi gittik, Nick.', 'ROOM', 3);
        await L.wait(1.5);
      }
      await J.ui.fade(1, 1.2);
      await J.ui.card(T('ENDING', 'SON'), T(...J.ENDINGS[gold ? 'GOLD' : e]), ({ ECHO: T('Two heat signatures came out of that pod. Only one of them is you.', 'O kapsülden iki ısı izi çıktı. Yalnızca biri sensin.'), SEVENTH: T('Seven went. Seven came back.', 'Yedi kişi gitti. Yedi kişi döndü.'), WITNESS: T('Case O. told them everything. In 2016 the tape agreed.', 'Case O. her şeyi anlattı. 2016\'da kaset de aynısını söyledi.') })[e] || T('Odyssey 9 · one survivor.', 'Odyssey 9 · tek kurtulan.'), '', J.auto ? .3 : 5);
    });
  }
}
})();
