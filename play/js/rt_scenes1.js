'use strict';
/* Jupiter 2011: Room Tone, scenes 01–06. You play Case Baker, commander of Odyssey 9. */
(() => {
const G = J.G, P = G.P, A = J.A, RT = J.RT, $ = J.$, T = J.tx;
const say = (L, who, en, tr, ch, dur) => RT.say(L, who, en, tr, ch, dur);
const ix = (L, x, y, z, en, tr, fn, o = {}) => L.interact(x, y, z, () => T(en, tr), fn, Object.assign({ r: 2.2 }, o));
const wp = (o) => { const v = new THREE.Vector3(); o.getWorldPosition(v); return v; };
// an overlay screen (viewfinder, editor) drawn on a 320x240 canvas over the picture
RT.overlay = (draw, tick) => new Promise(res => {
  const cv = $('vf'); cv.width = 320; cv.height = 240; J.show('vf', true); J.vmRoot.visible = false;
  const x = cv.getContext('2d'); x.imageSmoothingEnabled = false;
  const st = RT._ov = { t: 0, end: (v) => { if (RT._ov === st) RT._ov = null; G.camMode = null; J.show('vf', false); J.vmRoot.visible = true; res(v); } };
  G.camMode = { tick(dt) { st.t += dt; tick(dt, st); if (G.camMode) draw(x, st); } };
});
RT.font = (x, size = 10, col = '#e8e2d0') => { x.font = size + 'px monospace'; x.fillStyle = col; x.textBaseline = 'top'; };

/* ======================================================================
   SCENE 01 · Somebody has checked in twice · 23 March 2011 · 03:12 UTC · Cape Canaveral
   ====================================================================== */
const crewSeated = (L, dress = 'suit', helmet = true) => {
  const c = {};
  for (const id of ['forrest', 'darren', 'joe', 'mateo', 'parappa']) { const [x, z] = L.s.seats[id]; c[id] = RT.npc(L, id, x, z - .05, Math.PI, { mode: 'sit', y: -.26, dress, helmet, visorUp: true }); }
  return c;
};
const drawClock = (L, txt, col = '#3cff7a') => L.s.clock.draw((x, w, h) => { x.fillStyle = '#04100a'; x.fillRect(0, 0, w, h); RT.font(x, 28, col); x.fillText(txt, 8, 8); });
const drawBelts = (L, txt, col = '#3cff7a') => L.s.belts.draw((x, w, h) => { x.fillStyle = '#04100a'; x.fillRect(0, 0, w, h); RT.font(x, 18, col); x.fillText(txt, 6, 6); });
const drawNick = (L, wave = 0, older = false) => L.s.ground.draw((x, w, h) => {
  x.fillStyle = '#0a1410'; x.fillRect(0, 0, w, h);
  x.fillStyle = '#1f2c4a'; x.fillRect(22, 44, 52, 28);                      // navy cardigan
  x.fillStyle = '#e6c0a0'; x.fillRect(36, 18, 24, 26);                     // face
  x.fillStyle = '#4a3524'; x.fillRect(34, 14, 28, 8);
  x.fillStyle = '#111'; x.fillRect(41, 27, 3, 3); x.fillRect(52, 27, 3, 3);
  x.fillStyle = '#f2efe8'; x.fillRect(74, 52, 12, 10); x.fillRect(86, 54, 3, 5);   // the china cup beside the talk switch
  if (wave) { x.fillStyle = '#e6c0a0'; x.fillRect(14 + Math.sin(wave * 9) * 3, 30, 10, 12); }
  RT.font(x, 8, '#3cff7a'); x.fillText('GROUND', 3, 3);
});
J.SCENES.push({
  n: 1, title: ['Somebody has checked in twice', 'Biri iki kez yoklama verdi'], resume() { if (!P.seat) RT.seat(-1.3, 0, 4.3, 0, 2.75, 1.18); }, date: '23.03.2011', clock: [3, 12, 0], place: ['Cape Canaveral', 'Cape Canaveral'],
  build(L) {
    RT.ship(L, {}); RT.exterior(L, 'pad');
    L.crew = crewSeated(L);
    L.noJump = true;
    // the print of Case's own left glove on the cold window, condensation filling it
    const c = document.createElement('canvas'); c.width = c.height = 64; const x = c.getContext('2d');
    x.fillStyle = 'rgba(220,230,240,.28)'; x.beginPath(); x.ellipse(32, 40, 15, 18, 0, 0, 7); x.fill();
    for (const [a, l] of [[-.5, 20], [-.15, 24], [.15, 23], [.45, 19], [1.1, 14]]) { x.save(); x.translate(32, 30); x.rotate(a); x.fillRect(-4, -l - 4, 8, l); x.restore(); }
    const pr = new THREE.Mesh(new THREE.PlaneGeometry(.34, .34), J.M('print', { basic: true, tex: J.canvasTex(c, false), op: .9, dw: false, po: true })); pr.position.set(-1.45, 1.35, 2.56); L.root.add(pr);
  },
  stages: [
    async (L) => {
      const S = L.s, cr = L.crew;
      drawClock(L, 'HOLD'); drawBelts(L, T('SIX BELTS', 'ALTI KEMER')); drawNick(L);
      RT.seat(-1.3, 0, 4.3, 0, 2.75, 1.18);
      // picture up: a glove the size of a building, then pull your head back
      RT.cine(L, true); J.cam.position.set(-1.43, 1.36, 2.72); J.cam.lookAt(-1.45, 1.35, 2.4);
      await L.wait(1.6);
      for (let i = 0; i <= 60; i++) { const k = i / 60; J.cam.position.set(-1.43 + .13 * k, 1.36 - .18 * k, 2.72 + 1.58 * k); J.cam.lookAt(-1.45 + .15 * k, 1.35 - .2 * k, 2.4 + 1.0 * k - 1.5 * k); await L.wait(1 / 60); }
      RT.cine(L, false); J.vmRoot.visible = false;
      // six short acknowledgments on the cabin loop; the ground monitor lights after the sixth
      const ack = [['forrest', 'Left front.', 'Sol ön.'], ['joe', 'Behind your elbow.', 'Dirseğinin arkasında.'], ['darren', 'Best seat in the house.', 'Evin en iyi koltuğu.'], ['mateo', 'Can\'t feel my left foot.', 'Sol ayağımı hissetmiyorum.'], ['parappa', 'Right rear. Last-minute addition.', 'Arka sağ. Son dakika eklemesi.'], ['case', 'Here.', 'Burada.']];
      for (const [id, en, tr] of ack) { if (id !== 'case') cr[id].m.setLamp(true); await say(L, id, en, tr, 'CABIN', 1.6); if (id !== 'case') cr[id].m.setLamp(false); }
      A.nz(.06, .05, 1600, 2); await say(L, 'darren', 'Best seat in the house.', 'Evin en iyi koltuğu.', 'CABIN', 1.8);   // the sixth
      S.radio.keys[2].set(true);
      drawNick(L, 1);
      await say(L, 'nick', 'Six belts and seven people talking. Case, count the ones I\'ve actually got.', 'Altı kemer, konuşan yedi kişi. Case, gerçekten elimde olanları say.', 'GROUND', 4);
    },
    async (L) => {
      const S = L.s, cr = L.crew;
      let ret = true, common = false, near = false, checked = {}, cough = 0;
      const keys = S.radio.keys;
      keys[2].set(true);
      L.obj(T('Count the people on the circuit · look at someone and CHECK · the radio keys are on your console', 'Hattaki kişileri say · birine bakıp YOKLA · telsiz tuşları önündeki konsolda'), null);
      J.ui.toast(T('Look around: the crew is within arm\'s reach · E: CHECK', 'Etrafına bak: ekip bir kol mesafesinde · E: YOKLA'), 6);
      // CHECK each person
      for (const id of ['forrest', 'joe', 'darren', 'mateo', 'parappa']) {
        const n = cr[id], [sx, sz] = S.seats[id];
        const lines = { forrest: ['Left front.', 'Sol ön.'], joe: ['Behind your elbow.', 'Dirseğinin arkasında.'], darren: ['Best seat in the house.', 'Evin en iyi koltuğu.'], mateo: ['Can\'t feel my left foot.', 'Sol ayağımı hissetmiyorum.'], parappa: ['Right rear. Last-minute addition.', 'Arka sağ. Son dakika eklemesi.'] };
        L.interact(sx, 1.2, sz, () => (near && id === 'darren') ? T('CHECK Darren on NEAR', 'Darren\'ı YAKIN ile YOKLA') : T('CHECK ', 'YOKLA: ') + J.RTCREW[id].short, async () => {
          if (near && id === 'darren') { n.m.visor && (n.m.visor.rotation.x = -1.4); await say(L, 'darren', 'I could say it worse if that helps.', 'Daha kötü de söyleyebilirim, işe yararsa.', 'NEAR', 3); checked.darrenNear = 1; return; }
          n.m.setLamp(true); await say(L, id, ...lines[id], 'CABIN', 1.8); checked[id] = 1; setTimeout(() => n.m.setLamp(false), 600);
        }, { r: 4 });
      }
      ix(L, -1.3, .72, 4.0, 'Tap your buckle', 'Kemerine dokun', async () => { await say(L, 'case', 'Here.', 'Burada.', 'CABIN', 1.4); checked.case = 1; }, { r: 1.6 });
      L.interact(.1, 1.3, 3.32, () => T('Ground monitor', 'Yer monitörü'), async () => {
        let w = 0; const iv = setInterval(() => { w += .1; drawNick(L, w); if (w > 2) { clearInterval(iv); drawNick(L); } }, 50);
        await say(L, 'nick', 'My feet are on carpet.', 'Ayaklarım halıda.', 'GROUND', 2.2);
      }, { r: 2 });
      const keyPos = keys.map(k => wp(k.key));
      L.interact(keyPos[0].x, keyPos[0].y, keyPos[0].z, () => common ? T('COMMON (selected)', 'ORTAK (seçili)') : T('Select COMMON', 'ORTAK\'ı seç'), () => { common = true; near = false; keys[0].set(true); keys[1].set(false); A.switchK(); }, { r: 1.8 });
      L.interact(keyPos[1].x, keyPos[1].y, keyPos[1].z, () => near ? T('NEAR (selected)', 'YAKIN (seçili)') : T('Select NEAR', 'YAKIN\'ı seç'), () => { near = true; common = false; keys[1].set(true); keys[0].set(false); A.switchK(); }, { r: 1.8 });
      L.interact(keyPos[2].x, keyPos[2].y, keyPos[2].z, () => T('Switch off TEST RETURN', 'TEST RETURN\'ü kapat'), () => { ret = false; keys[2].set(false); A.switchK(.35); }, { r: 1.8, once: true });
      // the recorder: replay the six answers
      let tapeHeard = false, playingT = false;
      L.interact(-1.6, 1.52, 3.3, () => T('Play back the recorder (the seven answers)', 'Kayıt cihazını geri dinle (yedi cevap)'), async () => {
        if (playingT) return; playingT = true; RT.playback(true); A.clip(.3);
        const six = [['FORREST', 'Left front.', 'Sol ön.'], ['JOE', 'Behind your elbow.', 'Dirseğinin arkasında.'], ['DARREN', 'Best seat in the house.', 'Evin en iyi koltuğu.'], ['MATEO', 'Can\'t feel my left foot.', 'Sol ayağımı hissetmiyorum.'], ['PIP', 'Right rear. Last-minute addition.', 'Arka sağ. Son dakika eklemesi.'], ['CASE', 'Here.', 'Burada.'], ['DARREN?', 'Best seat in the house. (identical, same tiny cough)', 'Evin en iyi koltuğu. (birebir aynı, aynı küçük öksürük)']];
        for (const [w, en, tr] of six) { J.ui.say(w, T(en, tr), 1.6, 'TAPE'); await L.wait(1.7); }
        RT.playback(false); playingT = false; tapeHeard = true;
        J.ui.toast(T('Darren answered twice. One of them came over a circuit, not from his seat.', 'Darren iki kez cevap verdi. Biri koltuğundan değil, bir hattan geldi.'), 5);
      }, { r: 2.4 });
      // a step-by-step objective with a marker that moves on
      let stepK = -1;
      const STEPS = [
        () => ['forrest', 'joe', 'darren', 'mateo', 'parappa'].filter(i => checked[i]).length < 5 ? [T('CHECK each crewmate (', 'Her mürettebatı YOKLA (') + ['forrest', 'joe', 'darren', 'mateo', 'parappa'].filter(i => checked[i]).length + '/5)', (() => { const id = ['forrest', 'joe', 'darren', 'mateo', 'parappa'].find(i => !checked[i]); const s = S.seats[id]; return [s[0], 1.2, s[1]]; })()] : null,
        () => !tapeHeard ? [T('Seven answers, six people. Play back the recorder', 'Yedi cevap, altı kişi. Kayıt cihazını geri dinle'), [-1.6, 1.52, 3.3]] : null,
        () => !common && !checked.darrenNear ? [T('Listen on the COMMON key', 'ORTAK tuşundan dinle'), [keyPos[0].x, keyPos[0].y, keyPos[0].z]] : null,
        () => !checked.darrenNear ? [T('Select NEAR, then CHECK Darren', 'YAKIN\'ı seç, sonra Darren\'ı YOKLA'), near ? [S.seats.darren[0], 1.2, S.seats.darren[1]] : [keyPos[1].x, keyPos[1].y, keyPos[1].z]] : null,
        () => [T('The real Darren is in his seat. The copy comes from TEST RETURN: switch it off', 'Gerçek Darren koltuğunda. Kopya TEST RETURN\'den geliyor: onu kapat'), [keyPos[2].x, keyPos[2].y, keyPos[2].z]]
      ];
      let curGoal = null;
      L.goal(() => curGoal);
      L.every(() => { if (!ret || L.stage !== 1) return; let k = 0, r = null; for (; k < STEPS.length; k++) { r = STEPS[k](); if (r) break; } curGoal = r[1]; const key = k * 10 + (k === 0 ? ['forrest', 'joe', 'darren', 'mateo', 'parappa'].filter(i => checked[i]).length : 0) + (k === 3 && near ? 5 : 0); if (key !== stepK) { stepK = key; L.obj(r[0]); } });
      // the sixth voice: DARREN LAST CALL lights again, with the same tiny cough
      let t = 3;
      L.every((dt) => {
        if (!ret || L.stage !== 1) return; t -= dt; if (t > 0) return; t = 9;
        drawBelts(L, 'DARREN LAST CALL', '#ffc040'); setTimeout(() => drawBelts(L, T('SIX BELTS', 'ALTI KEMER')), 2200);
        cough++;
        if (common) J.ui.say('DARREN', T('Best seat in the house. (the same tiny cough at the end)', 'Evin en iyi koltuğu. (sonunda aynı küçücük öksürük)'), 3, 'COMMON');
        else J.ui.say('DARREN', T('Best seat in the house.', 'Evin en iyi koltuğu.'), 2.4, 'CABIN');
        A.radio(); A.nz(.09, .08, 1500, 3, -.3, 'bandpass', 1.1);   // the identical cough
      });
      RT.hint(L, 45, () => ret, () => say(L, 'nick', 'Somebody said the same thing twice. Listen to who.', 'Biri aynı şeyi iki kez söyledi. Kim olduğunu dinle.', 'GROUND', 3.5));
      RT.hint(L, 85, () => ret, () => say(L, 'nick', 'Try the common circuit. Then go near the seat.', 'Ortak hatta dinle. Sonra koltuğa yakından bak.', 'GROUND', 3.5));
      RT.hint(L, 130, () => ret, () => { say(L, 'nick', 'That single lit key under the recorder. Test return.', 'Kayıt cihazının altındaki tek yanan tuş. Test return.', 'GROUND', 3.5); let b = 0; const iv = setInterval(() => { b++; keys[2].set(b % 2 === 0 && ret); if (!ret || b > 12) clearInterval(iv); }, 300); });
      await L.until(() => !ret);
      L.goal(null); L.obj('', null);
      // five collar lights remain
      for (const id in cr) cr[id].m.setLamp(true);
      await L.wait(.6);
      await say(L, 'case', 'Odyssey. Six of us dressed. One of us in a cardigan.', 'Odyssey. Altımız giyindik. Birimiz hırkalı.', 'CABIN', 3.2);
      await say(L, 'nick', 'It is a very good cardigan.', 'Çok güzel bir hırka.', 'GROUND', 2.6);
      L.checked = checked;
    },
    async (L) => {
      const S = L.s, cr = L.crew, ch = L.checked || {};
      L.obj('', null);
      // the pad clock flips from HOLD to T–10 only now; anyone not yet checked answers during the countdown
      const pend = ['forrest', 'joe', 'darren', 'mateo', 'parappa'].filter(id => !ch[id]);
      const lines = { forrest: ['Left front.', 'Sol ön.'], joe: ['Behind your elbow.', 'Dirseğinin arkasında.'], darren: ['Best seat in the house.', 'Evin en iyi koltuğu.'], mateo: ['Can\'t feel my left foot.', 'Sol ayağımı hissetmiyorum.'], parappa: ['Right rear. Last-minute addition.', 'Arka sağ. Son dakika eklemesi.'] };
      for (let i = 10; i >= 1; i--) {
        drawClock(L, 'T-' + String(i).padStart(2, '0')); A.beep(i <= 3 ? 1300 : 1000, .12);
        if (pend.length && i % 2 === 0) { const id = pend.shift(); J.ui.say(J.RTCREW[id].short.toUpperCase(), T(...lines[id]), 1.6, 'CABIN'); }
        if (i === 10 && !ch.case) J.ui.say('CASE', T('Here.', 'Burada.'), 1.2, 'CABIN');
        await L.wait(1);
      }
      drawClock(L, 'T-00');
      // the horizon leans; the pad lights slide downward in absolute silence for one beat before the vibration arrives
      A.setAmb(null);
      for (let i = 0; i < 60; i++) { L.ext.position.y -= i * .004; P.roll = -i * .0012; await L.wait(1 / 60); }
      A.boom(1); const stopB = A.loopOn('bass', .12);
      for (let i = 0; i < 300; i++) { L.ext.position.y -= .18 + i * .01; P.shake = .35; J.post.uGl.value = .15; await L.wait(1 / 60); }
      stopB();
      J.show('title', true); await J.sleepReal(2000); J.show('title', false);
      P.roll = 0;
    }
  ]
});

/* ======================================================================
   SCENE 02 · Personal effects · 23 March 2011 · ascent and parking orbit
   ====================================================================== */
J.SCENES.push({
  n: 2, title: ['Ascent', 'Yükseliş'], resume() { if (!P.seat) RT.seat(-1.3, 0, 4.3, 0, 2.75, 1.18); }, date: '23.03.2011', clock: [3, 15, 10], place: ['Ascent and parking orbit', 'Yükseliş ve park yörüngesi'],
  build(L) {
    RT.ship(L, {}); RT.exterior(L, 'space');
    // the Earth sits well below and ahead: scaled up it must never swallow the cabin (that read as a blue flash when it slid away)
    L.earth.scale.setScalar(1.6); L.earth.position.set(0, -60, -200);
    L.crew = crewSeated(L);
    L.noJump = true;
    // big enough to read at the camcorder's resolution: a thin pencil vanished below a pixel and only the marker showed
    L.pencil = new THREE.Group(); L.root.add(L.pencil); J.box(.035, .22, .035, J.M('pencilY', { basic: true, color: 0xf0b820 }), 0, 0, 0, L.pencil); J.box(.037, .035, .037, J.M('pencilE', { basic: true, color: 0xe88aa0 }), 0, .125, 0, L.pencil); J.box(.02, .04, .02, J.col(0x2a2a2a), 0, -.13, 0, L.pencil);
    L.pencil.position.set(1.4, 1.0, 4.2); L.pencil.rotation.z = 1.2;
    L.tagSwitch = RT.label(L, [T('MARK FOR', 'DENETİME'), T('INSPECTION', 'İŞARETLE')], -2.5, 1.06, 3.3, 0, .34, .14, { tw: 96, th: 40, bg: '#8a6a10', fg: '#111', size: 12 });
    L.privSwitch = RT.label(L, [T('ASK ON', 'ÖZEL'), T('PRIVATE', 'HATTAN SOR')], -2.05, 1.06, 3.3, 0, .34, .14, { tw: 96, th: 40, bg: '#2d4f9e', fg: '#fff', size: 12 });
    for (const lb of [L.tagSwitch, L.privSwitch]) lb.rotation.x = -.45;
  },
  stages: [
    async (L) => {
      const S = L.s;
      RT.seat(-1.3, 0, 4.3, 0, 2.75, 1.18);
      L.met = 68; const met = () => { const m = Math.floor(L.met / 60), s = Math.floor(L.met % 60); return 'T+' + String(m).padStart(2, '0') + ':' + String(s).padStart(2, '0'); };
      L.every((dt) => { if (!L.metHold) L.met += dt; drawClock(L, met()); });
      drawBelts(L, T('SIX BELTS', 'ALTI KEMER'));
      const stopB = A.loopOn('bass', .09); L.stopBass = stopB;
      L.earth.scale.setScalar(1.6);
      await say(L, 'nick', 'Ground has the circuit, Odyssey.', 'Yer hattı devraldı, Odyssey.', 'GROUND', 2.6);
      await L.wait(2); L.met = 74;
      await say(L, 'forrest', 'Guidance is good.', 'Güdüm iyi.', 'CABIN', 2);
      // T+02:41: booster separation, the pencil climbing out of Forrest's cuff, Joe catches it, it snaps cleanly
      RT.roll(); L.met = 161;
      A.boom(.7); P.shake = .6;
      for (let i = 0; i < 40; i++) { L.pencil.position.lerp(new THREE.Vector3(.4, 1.25, 5.6), .08); L.pencil.rotation.z += .1; await L.wait(1 / 60); }
      A.pencilSnap(); J.ui.toast(T('A pencil floats up. Joe grabs it and it snaps in two.', 'Bir kalem havada süzülüyor. Joe yakalarken ikiye kırılıyor.'), 5);
      L.pencil.position.set(1.4, 1.0, 4.2);
      await say(L, 'darren', 'Separation. Clean second stage. Hull\'s steady.', 'Ayrılma. Temiz ikinci kademe. Gövde sabit.', 'CABIN', 3);
    },
    async (L) => {
      // T+06:15: Joe holds a sheet of readings up to your lamp; a yellow line pulses beside LOCKER M
      RT.roll(); L.met = 375; L.metHold = true;
      const sheet = RT.label(L, [T('POWER DRAW', 'GÜÇ ÇEKİŞİ'), '', T('LOCKER A ......', 'DOLAP A ......'), T('LOCKER D ......', 'DOLAP D ......'), T('> LOCKER M ~~~ <', '> DOLAP M ~~~ <'), T('LOCKER J ......', 'DOLAP J ......')], -.9, 1.4, 5.0, Math.PI * .9, .5, .4, { tw: 160, th: 128, bg: '#e8e2d0', fg: '#1a1a1a', size: 13 });
      let tick = 0; L.every((dt) => { if (L.stage !== 1) return; tick += dt; if (tick > .8) { tick = 0; A.tone(1800, .03, 'square', .05, .5); sheet.material.color.setHex(sheet.material.color.getHex() === 0xffffff ? 0xffff88 : 0xffffff); } });
      await say(L, 'joe', 'One of the personal lockers is drawing power. Locker M.', 'Kişisel dolaplardan biri elektrik çekiyor. M dolabı.', 'CABIN', 4.5);
      await say(L, 'mateo', 'Calibration equipment. Mine. Let\'s continue.', 'Kalibrasyon ekipmanı. Benim. Devam edelim.', 'CABIN', 3);
      await say(L, 'nick', 'It\'s outside the flight list. Case?', 'Uçuş listesinde yok. Case?', 'GROUND', 2.4);
      L.obj(T('Choose your first act of command: MARK FOR INSPECTION or ASK ON PRIVATE', 'İlk komuta kararını ver: DENETİME İŞARETLE ya da ÖZEL HATTAN SOR'), null);
      let ch = null;
      ix(L, -2.5, 1.06, 3.3, 'MARK FOR INSPECTION', 'DENETİME İŞARETLE', () => { ch = 'INSPECT'; A.switchK(.35); }, { r: 2, once: true });
      ix(L, -2.05, 1.06, 3.3, 'ASK ON PRIVATE', 'ÖZEL HATTAN SOR', () => { ch = 'PRIVATE'; A.switchK(.35); }, { r: 2, once: true });
      await L.until(() => ch);
      L.ints.forEach(it => { if (/INSPECTION|PRIVATE/.test(it.label())) it.on = false; });
      RT.flag('locker', ch);
      L.obj('', null);
      if (ch === 'INSPECT') { J.ui.toast(T('A yellow tag goes on locker M. Mateo doesn\'t say a word.', 'M dolabına sarı bir etiket takılıyor. Mateo tek kelime etmiyor.'), 3.5); await L.wait(1.5); }
      else { await say(L, 'mateo', 'It\'s a tape player. I recorded my street before we left.', 'Kaset çalar. Gitmeden önce sokağımın sesini kaydettim.', 'PRIVATE', 3.4); await say(L, 'case', 'Put it on the list once we\'re in orbit.', 'Yörüngeye çıkınca listeye yaz.', 'PRIVATE', 2.6); }
      sheet.visible = false; L.metHold = false; L.met = 383;
    },
    async (L) => {
      // T+08:50: engine cutoff. +08:57: the orbit light. The long pencil makes it all the way to the ceiling.
      RT.roll(); L.met = 530;
      await L.wait(1.2); L.stopBass && L.stopBass(); A.thud(.4);
      await say(L, 'forrest', 'Engine cutoff.', 'Motor kesildi.', 'CABIN', 1.8);
      L.met = 537; drawBelts(L, T('ORBIT', 'YÖRÜNGE'), '#ffc040');
      if (RT.f('locker') === 'INSPECT') await say(L, 'mateo', 'Ask me yourself first, next time.', 'Bir dahaki sefere önce bana kendin sor.', 'CABIN', 2.8);
      L.obj(T('Release your harness and catch the pencil', 'Emniyet kemerini çöz ve kalemi yakala'), [-1.3, .72, 4.0]);
      let caught = false, free = false;
      // it drifts up in front of your seat, where you can see it, and turns slowly in the air
      L.pencil.position.set(.3, 1.05, 3.6); L.pencil.visible = true;
      const goal = new THREE.Vector3(-.45, 2.0, 3.15); let tt = 0;
      const grab = L.interact(goal.x, goal.y, goal.z, () => T('Catch the pencil', 'Kalemi yakala'), () => { caught = true; A.clip(.2); }, { r: 2.8, cond: () => free, noMark: true });
      L.every((dt) => { if (L.stage !== 2 || caught) return; tt += dt; L.pencil.position.lerp(goal, Math.min(1, dt * .9)); L.pencil.position.y += Math.sin(tt * 1.3) * .0015; L.pencil.rotation.z += dt * .6; L.pencil.rotation.x += dt * .3; grab.x = L.pencil.position.x; grab.y = L.pencil.position.y; grab.z = L.pencil.position.z; });
      ix(L, -1.3, .72, 4.0, 'Release harness', 'Kemeri çöz', () => { free = true; P.seat.range = 3.1; P.eye = 1.45; P.seat.up = 1.3; A.clip(.3); L.obj(T('Catch the pencil', 'Kalemi yakala'), null); }, { r: 1.6, once: true });
      let t = 0; await L.until(() => { t += 1 / 60; return caught || t > 22 * RT.mult() + 8; });
      if (!caught) J.ui.toast(T('Joe catches it.', 'Joe yakalıyor.'), 2.5);
      L.pencil.visible = false;
      await say(L, 'forrest', 'Don\'t throw the halves away. Up here that\'s two pencils.', 'Yarımları atma. Burada o iki kalem demek.', 'CABIN', 3);
      L.obj('', null);
    },
    async (L) => {
      // the plasma burn: a bass note too deep for the radio; the planet smears sideways while the pencil holds still
      const stop = A.loopOn('bass', .16); A.tone(28, 6, 'sine', .3, 0, 22, 1);
      for (let i = 0; i < 360; i++) { L.earth.position.x -= i * .006; L.earth.scale.x = 1.6 + i * .006; P.shake = .1; drawClock(L, (i < 180 ? 'NAV ' : '') + (i < 180 ? Math.max(1, 210 - i) + ' D' : '72 H'), '#ffc040'); await L.wait(1 / 60); }
      drawBelts(L, T('72 HOURS TO ORBIT', 'YÖRÜNGEYE 72 SAAT'), '#ffc040');
      await say(L, 'forrest', 'Seventy-two hours to Jupiter. That\'s not possible.', 'Jüpiter\'e yetmiş iki saat. Bu imkânsız.', 'ROOM', 3);
      stop();
      // match-cut through three watch changes, the same pencil shorter each day, until 26 March
      for (const d of [T('24 MARCH', '24 MART'), T('25 MARCH', '25 MART'), T('26 MARCH', '26 MART')]) { await J.ui.fade(1, .35); RT.roll(); J.ui.toast(''); J.ui.toast(d, 1.4); await J.ui.fade(0, .35); await L.wait(1.1); }
    }
  ]
});

/* ======================================================================
   SCENE 03 · Eight seconds of breakfast · 26 March · Jupiter orbit · galley
   ====================================================================== */
const galleyCrew = (L, dress = 'shirt', o = {}) => {
  const c = {};
  const pos = { forrest: [-1.75, 18.4, Math.PI / 2], darren: [-.5, 19.55, Math.PI], joe: [.6, 19.55, Math.PI], mateo: [1.75, 18.4, -Math.PI / 2], parappa: [.1, 17.3, 0] };   // round the table, knees under it, nobody on a corner
  for (const id in pos) { const [x, z, yaw] = pos[id]; c[id] = RT.npc(L, id, x, z, yaw, { mode: 'sit', y: -.3, dress, redThread: o.redThread && id === 'joe' }); J.rtp.galleySeat(L.root).position.set(x, 0, z); }
  return c;
};
J.SCENES.push({
  n: 3, title: ['Eight seconds of breakfast', 'Sekiz saniyelik kahvaltı'], date: '26.03.2011', clock: [8, 2, 0], place: ['Jupiter orbit · galley', 'Jüpiter yörüngesi · mutfak'],
  build(L) {
    RT.ship(L, {}); RT.exterior(L, 'jupiter');
    L.crew = galleyCrew(L);
    P.lowG = true; L.noJump = true;
    RT.label(L, ['FOR APRIL'], .5, .86, 18.6, 0, .26, .08, { tw: 96, th: 28, bg: '#c8a060', fg: '#2a1a0a', size: 14 }).rotation.x = -Math.PI / 2;
    L.deck = J.rtp.deck(L.root); L.deck.position.set(1.0, .82, 18.7);
    L.clips = { TABLE: [.3, .82, 18.75], WINDOW: [7.2, 1.15, 17.6] };
    J.box(.3, .04, .2, J.col(0xd4a41e), 7.2, 1.1, 17.6, L.root); J.box(.3, .04, .2, J.col(0xd4a41e), .3, .8, 18.75, L.root);
    RT.label(L, [J.tx('TABLE', 'MASA')], .3, .835, 18.95, 0, .2, .05, { tw: 64, th: 16, bg: '#d4a41e', fg: '#111', size: 11 }).rotation.x = -Math.PI / 2;
    RT.label(L, [J.tx('WINDOW', 'PENCERE')], 7.34, 1.25, 17.6, -Math.PI / 2, .22, .06, { tw: 64, th: 16, bg: '#d4a41e', fg: '#111', size: 11 });
    if (RT.f('locker') === 'INSPECT') { L.tag = J.box(.06, .04, .005, J.col(0xffd020), 1.0, .87, 18.79, L.root); }
    else RT.label(L, ['MANIFEST', '...', 'TAPE DECK  M.O.A.'], 1.9, .83, 18.0, 0, .3, .22, { tw: 128, th: 96, bg: '#e8e2d0', fg: '#1a1a1a', size: 12 }).rotation.x = -Math.PI / 2;
  },
  stages: [
    async (L) => {
      RT.setPos(1.2, 14.2, Math.PI);
      const stopFan = A.loopOn('fan', .04); L.stopFan = stopFan;
      J.ui.toast(T('First breakfast at Jupiter. Crumbs fall very slowly.', 'Jüpiter\'deki ilk kahvaltı. Kırıntılar çok yavaş düşüyor.'), 4);
      L.obj(T('Sit with the crew at the table', 'Masada ekibin yanına geç'), [0, 1, 17.6]);
      await L.until(() => Math.hypot(P.x - 0, P.z - 17.4) < 2);
      L.obj('', null);
      if (RT.f('locker') === 'INSPECT') {
        await say(L, 'mateo', '(holds out the yellow tag for you to peel off yourself)', '(sarı etiketi senin sökmen için uzatıyor)', 'ROOM', 3);
        let ok = false; ix(L, 1.0, .9, 18.75, 'Peel off the yellow tag', 'Sarı etiketi sök', () => { ok = true; L.tag.visible = false; A.nz(.2, .1, 2500, 2); }, { once: true });
        await L.until(() => ok);
      } else await say(L, 'mateo', '(the manifest already says TAPE DECK, in his handwriting)', '(manifestoda kendi el yazısıyla zaten TAPE DECK yazıyor)', 'ROOM', 3);
      await say(L, 'mateo', 'At the end of a tape you record the room for eight seconds. Makes the cuts sound like they\'re in the same place.', 'Kasetin sonunda odayı sekiz saniye kaydedersin. Kesmeler aynı yerde geçiyormuş gibi duyulur.', 'ROOM', 5);
      await say(L, 'case', 'What do you want me to say?', 'Ne söylememi istiyorsun?', 'ROOM', 2.2);
      await say(L, 'mateo', 'You\'ve nearly got it.', 'Neredeyse anladın.', 'ROOM', 2.2);
    },
    async (L) => {
      await J.renderTakes();
      let at = null, heard = { TABLE: false, WINDOW: false }, playing = false;
      const place = (k) => { at = k; const p = L.clips[k]; L.deck.position.set(p[0], p[1], p[2]); A.clip(.3); };
      const upd = () => L.obj(at ? (heard.TABLE && heard.WINDOW ? T('Release RECORD on the deck', 'Kayıt cihazında KAYIT\'a bas') : T('Audition both clips through the speaker (' + (+heard.TABLE + +heard.WINDOW) + '/2)', 'İki klipsi de hoparlörden dinle (' + (+heard.TABLE + +heard.WINDOW) + '/2)')) : T('Put the deck in one of the two marked clips: TABLE or WINDOW', 'Kayıt cihazını işaretli iki klipsten birine tak: MASA ya da PENCERE'), () => at ? [L.deck.position.x, 1.1, L.deck.position.z] : L.clips.TABLE);
      upd();
      for (const k of ['TABLE', 'WINDOW']) { const p = L.clips[k]; ix(L, p[0], p[1] + .1, p[2], 'Clip the deck: ' + k, 'Cihazı tak: ' + (k === 'TABLE' ? 'MASA' : 'PENCERE'), () => { place(k); upd(); }, { r: 2.4 }); }
      L.interact(0, 0, 0, () => T('Audition (' + (at === 'TABLE' ? 'TABLE' : 'WINDOW') + ')', 'Dinle (' + (at === 'TABLE' ? 'MASA' : 'PENCERE') + ')'), L.audition = () => {
        if (playing) return; playing = true; RT.playback(true);
        const caps = J.set.lang === 'en' ? J.TAKE_CAPTIONS_EN[at] : J.TAKE_CAPTIONS[at]; caps.forEach((c, i) => setTimeout(() => J.ui.toast('♪ ' + c, 1.4), i * 1200));
        const done = () => { if (!playing) return; playing = false; RT.playback(false); heard[at] = true; upd(); };
        if (!A.playBuf(J.takes[at], { vol: .9, dry: true, onend: done })) L.wait(8).then(done);
      }, { r: 2.4, cond: () => at && !playing, track: () => L.deck.position });
      let rec = false;
      L.interact(0, 0, 0, () => T('RECORD', 'KAYIT'), () => { if (L.autoOn && J.autoTake && at !== J.autoTake) { place(J.autoTake); heard[at] = true; } rec = true; }, { r: 2.4, cond: () => at && heard.TABLE && heard.WINDOW && !playing && !rec, track: () => L.deck.position });
      L.every(() => { for (const it of L.ints) if (it.track) { const p = it.track(); it.x = p.x; it.y = p.y + .1; it.z = p.z; } });
      RT.hint(L, 50, () => !rec, () => J.ui.toast(T('Both mixes have to be heard before RECORD releases.', 'KAYIT\'ın açılması için iki karışım da dinlenmeli.'), 4));
      L.auto = () => { if (playing) return true; for (const k of ['TABLE', 'WINDOW']) if (!heard[k]) { if (at !== k) { place(k); upd(); } else L.audition(); return true; } const w = J.autoTake || 'TABLE'; if (at !== w) { place(w); return true; } rec = true; return true; };
      await L.until(() => rec);
      L.auto = null;
      L.recAt = at;
      L.ints.forEach(it => { if (it.track || /Clip|takılı|Cihazı tak/.test(it.label())) it.on = false; });
    },
    async (L) => {
      const at = L.recAt || RT.f('breakfast'), c = L.crew;
      L.obj('', null);
      // the eight-second take, live: spoon taps, the motor, Joe holding in a sneeze, Darren leaning on the stool
      J.ui.toast(T('RECORDING · 8 seconds', 'KAYITTA · 8 saniye'), 2);
      A.playBuf(J.takes[at], { vol: .85, dry: true });
      const t0 = performance.now(), el = () => (performance.now() - t0) / 1000;
      await L.until(() => el() > 1.2); c.joe.mode = 'point';
      await L.until(() => el() > 4.0); J.ui.toast(T('Joe tries to hold in a sneeze. Darren turns his own face away in solidarity.', 'Joe hapşırığını tutmaya çalışıyor. Darren dayanışma için kendi yüzünü çeviriyor.'), 3.5); c.darren.yaw += 1.2;
      await L.until(() => el() > 5.3); c.darren.mode = 'idle';
      await L.until(() => el() > 8.1);
      c.joe.mode = 'sit'; c.darren.mode = 'sit';
      L.obj(T('KEEP TAKE', 'KAYDI TUT'), [L.deck.position.x, 1.1, L.deck.position.z]);
      let keep = false;
      ix(L, L.deck.position.x, L.deck.position.y + .1, L.deck.position.z, 'KEEP TAKE', 'KAYDI TUT', () => { keep = true; A.clip(.35); }, { once: true, r: 2.4 });
      await L.until(() => keep);
      RT.flag('breakfast', at);
      // the sneeze and the laughter are live, after the take
      A.sneeze(.5); await L.wait(.4); A.laugh(.3);
      J.ui.toast(T('Joe succeeded until just after the motor stopped. Every person at the table laughs differently.', 'Joe motor durana kadar dayandı. Masadaki herkes başka türlü gülüyor.'), 4);
      await L.wait(2.5);
      L.obj(T('Play Nick\'s message on the ground spool (galley radio)', 'Nick\'in yer makarasındaki mesajını çal (mutfak telsizi)'), [-3.2, 1.45, 12.8]);
      let ok = false; ix(L, -3.2, 1.45, 12.8, 'Play the ground spool', 'Yer makarasını çal', () => { ok = true; }, { once: true, r: 2.4 });
      await L.until(() => ok);
      RT.playback(true); await say(L, 'nick', 'Can I have a seat next breakfast?', 'Bir dahaki kahvaltıda bana da yer var mı?', 'TAPE', 3); RT.playback(false);
      // Darren pulls the bent stool toward the radio: two squeaks, the second lower than the first
      c.darren.mode = 'idle'; await c.darren.go(-2.6, 14.4, 1.2);
      for (let i = 0; i < 20; i++) { L.s.stool.position.x -= .015; await L.wait(1 / 60); }
      A.hinge(.35, false, -.4);
      await L.wait(.9);
      await say(L, 'darren', 'That\'s his chair now. Nobody fix it.', 'Artık o onun sandalyesi. Kimse tamir etmesin.', 'ROOM', 3);
      await c.darren.go(-.5, 19.55, 1.2); c.darren.mode = 'sit'; c.darren.yaw = Math.PI;
    },
    async (L) => {
      // optional: turn the chipped blue cup so nobody catches a lip
      L.interact(L.s.chipped.position.x, .9, L.s.chipped.position.z, () => T('Turn the chipped blue cup (optional)', 'Çatlak mavi bardağı çevir (isteğe bağlı)'), () => { L.s.chipped.rotation.y = Math.PI; RT.flag('cupTurned', true); A.clip(.15); }, { once: true, r: 2 });
      // out: walk back toward the cockpit; the table becomes impossible to pick apart but plainly there
      L.obj(T('Walk back to the cockpit and close the round hatch', 'Kokpite yürü ve yuvarlak kapağı kapat'), [1.25, 1.2, 12.3]);
      const mur = setInterval(() => { if (L.dead) return clearInterval(mur); const d = Math.hypot(P.x, P.z - 18.4); A.nz(.6, .025 * Math.max(.1, 1 - d / 10), 700, 2.5, 0, 'bandpass'); }, 600);
      let shut = false;
      ix(L, 1.25, 1.3, 11.6, 'Close the round hatch', 'Yuvarlak kapağı kapat', () => { shut = true; const d = L.doors.find(d => d.cx === 6 && d.cz === 4); if (d) d.forceClosed = true; A.door(.4); }, { once: true, r: 2.2 });
      await L.until(() => shut);
      clearInterval(mur); L.stopFan && L.stopFan();
      await L.wait(1.2);
    }
  ]
});

/* ======================================================================
   SCENE 04 · The other side of the glass · 12 May · airlock, outer service rail and camera room
   ====================================================================== */
J.SCENES.push({
  n: 4, title: ['The service rail', 'Servis rayı'], date: '12.05.2011', clock: [14, 20, 0], place: ['In orbit · outer service rail', 'Yörüngede · dış servis rayı'],
  build(L) {
    RT.env({ fog: null, hemi: [0x5a6070, 0x202020, .7], sun: [0xfff4e8, 1.15, [-20, 60, -14]] });
    RT.stars(L, 1600);
    const j = J.makeJupiter(160); j.position.set(-30, -60, -320); L.root.add(j); L.every((dt) => j.rotation.y += dt * .004);
    const gb = new J.GB(), k = RT.kit(), C = J.col;
    const dark = C(0x2a2c30), grey = C(0x6a6e74, { spec: 0x555555, shin: 20 }), metal = C(0x9a9da2, { spec: 0x888888, shin: 40 }), yel = C(0xd4a41e, { spec: 0x664422, shin: 20 }), wht = C(0xe6e4dc), bag = C(0xdcd8cc);
    const lamp = (c) => J.M('lmp' + c, { basic: true, color: c });
    const Q = (m, a, b, c, d, n, ts = 2) => gb.quadS(m, a, b, c, d, n, ts, 2.5);

    /* ---------- the crewlock: interior, the open inner hatch, a short lit corridor behind it ---------- */
    gb.box('pad', -2, 0, 4, -1.9, 2.6, 8); gb.box('pad', 1.9, 0, 4, 2, 2.6, 8); gb.box('panel', -2, 2.6, 4, 2, 2.7, 8); gb.box('floor', -2, -.1, 4, 2, 0, 8);
    gb.box('pad', -2, 0, 8, -.55, 2.6, 8.1); gb.box('pad', .55, 0, 8, 2, 2.6, 8.1); gb.box('pad', -.55, 2.05, 8, .55, 2.6, 8.1);
    gb.box('floor', -2, -.1, 8.1, 2, 0, 10.8); gb.box('panel', -2.1, 0, 8.1, -2, 2.6, 10.8); gb.box('panel', 2, 0, 8.1, 2.1, 2.6, 10.8); gb.box('panel', -2, 0, 10.8, 2, 2.6, 10.9); gb.box('panel', -2, 2.6, 8.1, 2, 2.7, 10.8);
    for (const [w, h, x, y] of [[1.3, .12, 0, 2.11], [.12, 2.1, -.61, 1.05], [.12, 2.1, .61, 1.05]]) k.box(dark, w, h, .16, x, y, 7.96);
    { const d = J.box(1.0, 2.0, .08, J.M('hatchDoor', { tex: 'door' }), .62, 1.0, 8.62, L.root); d.rotation.y = Math.PI / 2; }   // inner hatch, swung open
    for (const s of [-1, 1]) { k.box(yel, .05, 1.4, .05, s * 1.82, 1.3, 5.2); k.box(yel, .05, 1.4, .05, s * 1.82, 1.3, 7.0); for (const z of [5.2, 7.0]) for (const y of [.62, 1.98]) k.box(dark, .1, .05, .05, s * 1.86, y, z); }
    for (const z of [5.6, 6.6]) { k.box(C(0xcfcac0), .5, .9, .35, -1.65, 1.45, z); k.box(dark, .06, .06, .3, -1.85, 1.95, z); }   // two empty suit liners on hooks
    L.light(0, 2.3, 6, 0xfff0d8, 1.1, 8, { always: true }); L.light(0, 2.3, 9.5, 0xffe8c8, .9, 5, { always: true });
    // the hatch wall: padded inside, station skin outside
    for (const sx of [-1, 1]) { gb.box('pad', sx < 0 ? -2 : .75, 0, 4, sx < 0 ? -.75 : 2, 2.6, 4.12); gb.box('skin', sx < 0 ? -2.3 : .75, 0, 3.86, sx < 0 ? -.75 : 2.3, 3.0, 4); }
    gb.box('pad', -.75, 2.15, 4, .75, 2.6, 4.12); gb.box('skin', -.75, 2.15, 3.86, .75, 3.0, 4);
    // the crewlock module's outer shell, joined to the habitat behind it, with a gold blanket over the roof
    gb.box('skin', -2.3, 0, 4, -2.1, 2.7, 11.2, 2, 'n'); gb.box('skin', 2.1, 0, 4, 2.3, 2.7, 11.2, 2, 'n'); gb.box('skin', -2.0, 2.7, 3.86, 2.0, 3.0, 11.2);
    for (const s of [-1, 1]) { const x0 = s * 2.3, x1 = s * 2.0; s < 0 ? gb.quad('skin', [x0, 2.7, 3.86], [x0, 2.7, 11.2], [x1, 3.0, 11.2], [x1, 3.0, 3.86], [-.7, .7, 0]) : gb.quad('skin', [x0, 2.7, 11.2], [x0, 2.7, 3.86], [x1, 3.0, 3.86], [x1, 3.0, 11.2], [.7, .7, 0]); }
    gb.box('mli', -1.6, 3.0, 4.5, 1.6, 3.22, 8.6, 1);
    J.addCol(-2.2, 8, 2.2, 8.3); J.addCol(-2.2, 4, -1.9, 8.3); J.addCol(1.9, 4, 2.2, 8.3);
    J.addCol(-2.2, 3.85, -.72, 4.16); J.addCol(.72, 3.85, 2.2, 4.16);
    L.doorCol = J.addCol(-.75, 3.88, .75, 4.14);                       // the hatch itself: you go through it only when it is opened for you
    J.addCol(-12, 4.05, -2.2, 9); J.addCol(2.2, 4.05, 6, 9);            // no walking off the hull beside the module
    for (let i = 0; i < 3; i++) { const r = new THREE.Mesh(new THREE.RingGeometry(.8 + i * .2, .84 + i * .2, 16, 1, 0, Math.PI), J.M('arc', { basic: true, color: 0x9a968a, po: true })); r.rotation.x = -Math.PI / 2; r.position.set(0, .01, 4.2); L.root.add(r); }
    L.hatchIn = [0, 1.2, 4.1];
    J.box(1.2, 2, .1, J.M('hatchDoor', { tex: 'door' }), 0, 1, 4, L.root); L.hatchLamp = J.box(.12, .12, .05, J.M('hl', { basic: true, color: 0xff3020 }), .8, 2.3, 3.84, L.root);
    for (const [w, h, x, y] of [[1.5, .14, 0, 2.07], [1.5, .14, 0, -.03], [.14, 2.2, -.67, 1], [.14, 2.2, .67, 1]]) J.box(w, h, .16, J.col(0x23262a), x, y, 3.84, L.root);
    { const wh = new THREE.Mesh(new THREE.TorusGeometry(.22, .035, 6, 16), J.col(0xb8b4a8)); wh.position.set(0, 1.15, 3.93); L.root.add(wh); for (const a of [0, Math.PI / 2]) { const sp = J.box(.42, .03, .03, J.col(0xb8b4a8), 0, 1.15, 3.93, L.root); sp.rotation.z = a; } }
    // outside the hatch: handrails either side, two floodlights, the stencil, a tether reel and the umbilical panel
    for (const s of [-1, 1]) { k.box(yel, .05, 1.7, .05, s * 1.15, 1.35, 3.72); for (const y of [.6, 2.1]) k.box(dark, .05, .05, .16, s * 1.15, y, 3.8); k.box(dark, .34, .22, .2, s * 1.2, 2.72, 3.78); k.box(lamp(0xfff6e0), .28, .16, .02, s * 1.2, 2.72, 3.67); }
    L.light(0, 2.4, 2.4, 0xfff0d8, 1.0, 8, { always: true });
    RT.label(L, ['CREWLOCK 2'], 0, 2.42, 3.835, 0, .9, .13, { tw: 128, th: 20, bg: '#d6d4cc', fg: '#1a1a1a', size: 13 });
    { const r = J.cyl(.16, .16, .1, 12, C(0xd8d6ce), -1.7, 1.35, 3.8, L.root); r.rotation.x = Math.PI / 2; k.box(dark, .06, .3, .06, -1.7, 1.35, 3.86); }
    k.box(grey, .08, .8, 1.0, 2.34, 1.1, 5.6); for (const [y, z] of [[.9, 5.3], [1.1, 5.8]]) k.bar(dark, [2.4, y, z], [2.95, .04, z - .9], .07);

    /* ---------- the service deck: the walkable top of the service module ---------- */
    Q('skin', [-11.2, 0, 3.86], [3.6, 0, 3.86], [3.6, 0, -4], [-11.2, 0, -4], [0, 1, 0]);
    Q('skin', [-11.2, 0, 10.8], [-2.3, 0, 10.8], [-2.3, 0, 3.86], [-11.2, 0, 3.86], [0, 1, 0]);
    Q('skin', [2.3, 0, 10.8], [3.6, 0, 10.8], [3.6, 0, 3.86], [2.3, 0, 3.86], [0, 1, 0]);
    // edges fall away in a chamfer, then the module side runs down to the core
    Q('skin', [3.6, 0, 10.8], [4.4, -.8, 10.8], [4.4, -.8, -4], [3.6, 0, -4], [.7, .7, 0]);
    Q('skin', [4.4, -.8, 10.8], [4.4, -3.4, 10.8], [4.4, -3.4, -4.8], [4.4, -.8, -4.8], [1, 0, 0]);
    Q('skin', [-11.2, 0, -4], [-12, -.8, -4], [-12, -.8, 10.8], [-11.2, 0, 10.8], [-.7, .7, 0]);
    Q('skin', [-12, -.8, -4], [-12, -3.4, -4], [-12, -3.4, 10.8], [-12, -.8, 10.8], [-1, 0, 0]);
    Q('skin', [-3.8, 0, -4], [3.6, 0, -4], [3.6, -.8, -4.8], [-3.8, -.8, -4.8], [0, .7, -.7]);
    gb.quad('skin', [3.6, 0, -4], [4.4, -.8, -4], [4.4, -.8, -4.8], [3.6, -.8, -4.8], [.5, .7, -.5]);   // the corner between the two chamfers
    Q('skin', [-3.8, -.8, -4.8], [4.4, -.8, -4.8], [4.4, -3.4, -4.8], [-3.8, -3.4, -4.8], [0, 0, -1]);
    // the walkway: dark tread plates from the hatch to the window, yellow edge lines
    Q('deck@po', [-.6, .005, 3.86], [.6, .005, 3.86], [.6, .005, -2.4], [-.6, .005, -2.4], [0, 1, 0], 1.2);
    Q('deck@po', [-9.2, .005, -2.4], [.6, .005, -2.4], [.6, .005, -3.8], [-9.2, .005, -3.8], [0, 1, 0], 1.2);
    for (const [w, d, x, z] of [[.05, 6.26, -.62, .73], [.05, 7.66, .62, .03], [8.6, .05, -4.9, -2.38], [.05, 1.4, -9.22, -3.1]]) k.box(yel, w, .012, d, x, .006, z);
    // the service rail itself: yellow handrails on standoffs, along the walkway and along the lab face
    const rail = (a, b, step = 1.2) => {
      k.bar(yel, [a[0], .95, a[1]], [b[0], .95, b[1]], .06);
      const n = Math.max(1, Math.round(Math.hypot(b[0] - a[0], b[1] - a[1]) / step));
      for (let i = 0; i <= n; i++) { const x = a[0] + (b[0] - a[0]) * i / n, z = a[1] + (b[1] - a[1]) * i / n; k.box(yel, .05, .95, .05, x, .475, z); k.box(dark, .16, .03, .16, x, .015, z); }
    };
    rail([.95, 3.6], [.95, -3.5]); rail([-.85, -2.15], [-9.0, -2.15]);
    J.addCol(.88, -3.6, 1.02, 3.65, -1, 1.0); J.addCol(-9.05, -2.22, -.8, -2.08, -1, 1.0);
    // gear where it would really be: a tool caddy clipped to the rail, foot restraints at the two work spots, a stowed cargo bag, avionics boxes on the deck edge, a floodlight on a stanchion
    k.box(C(0x3a4250), .45, .36, .24, -3.4, .7, -2.0); k.box(yel, .06, .2, .06, -3.4, .92, -2.13); for (const [dx, dz] of [[-.12, 0], [.05, .03], [.14, -.04]]) k.box(grey, .04, .26, .04, -3.4 + dx, .98, -2.0 + dz);
    for (const x of [-7.5, -5.0]) { k.box(grey, .55, .04, .42, x, .02, -3.15); for (const s of [-1, 1]) k.box(dark, .18, .09, .05, x + s * .13, .09, -3.02); }
    k.box(bag, .95, .5, .62, 2.7, .25, -2.7); for (const dx of [-.25, .25]) k.box(dark, .05, .52, .64, 2.7 + dx, .25, -2.7);
    for (const [x, z, w, d] of [[-10.3, 2.6, 1.0, .7], [-10.4, 6.4, .8, 1.1], [2.95, 7.4, .9, .7], [2.95, .8, .7, 1.2]]) { k.box(C(0x7a7e84), w, .34, d, x, .17, z); k.box(dark, w * .7, .04, d * .6, x, .36, z); k.box(dark, w + .1, .04, d + .1, x, .02, z); }
    k.box(grey, .09, 2.3, .09, -10.6, 1.15, -1.2); k.box(dark, .36, .26, .28, -10.6, 2.3, -1.06); k.box(lamp(0xfff4d8), .3, .2, .02, -10.6, 2.3, -.91);
    L.light(-9.6, 2.2, -1.6, 0xfff0d8, 1.0, 9, { always: true });

    /* ---------- Lab A: the module with the window, and the room behind it ---------- */
    const LZ = -4, X0 = -12.5, X1 = -3.8, ZB = -9.5, TOP = 3.0;
    Q('skin', [X0, 0, LZ], [-8.6, 0, LZ], [-8.6, TOP, LZ], [X0, TOP, LZ], [0, 0, 1]);
    Q('skin', [-6.4, 0, LZ], [X1, 0, LZ], [X1, TOP, LZ], [-6.4, TOP, LZ], [0, 0, 1]);
    gb.quad('skin', [-8.6, 0, LZ], [-6.4, 0, LZ], [-6.4, .95, LZ], [-8.6, .95, LZ], [0, 0, 1]); gb.quad('skin', [-8.6, 2.25, LZ], [-6.4, 2.25, LZ], [-6.4, TOP, LZ], [-8.6, TOP, LZ], [0, 0, 1]);
    Q('skin', [X0, -3.4, LZ], [-11.2, -3.4, LZ], [-11.2, 0, LZ], [X0, 0, LZ], [0, 0, 1]);
    Q('skin', [X0, TOP, LZ], [X1, TOP, LZ], [X1, TOP + .45, LZ - .45], [X0, TOP + .45, LZ - .45], [0, .7, .7]);
    Q('skin', [X0, TOP + .45, LZ - .45], [X1, TOP + .45, LZ - .45], [X1, TOP + .45, ZB], [X0, TOP + .45, ZB], [0, 1, 0]);
    Q('skin', [X1, -3.4, LZ], [X1, -3.4, ZB], [X1, TOP, ZB], [X1, TOP, LZ], [1, 0, 0]); gb.quad('skin', [X1, TOP, LZ], [X1, TOP, ZB], [X1, TOP + .45, ZB], [X1, TOP + .45, LZ - .45], [1, 0, 0]);
    Q('skin', [X0, -3.4, ZB], [X0, -3.4, LZ], [X0, TOP, LZ], [X0, TOP, ZB], [-1, 0, 0]); gb.quad('skin', [X0, TOP, ZB], [X0, TOP, LZ], [X0, TOP + .45, LZ - .45], [X0, TOP + .45, ZB], [-1, 0, 0]);
    Q('skin', [X1, -3.4, ZB], [X0, -3.4, ZB], [X0, TOP + .45, ZB], [X1, TOP + .45, ZB], [0, 0, -1]);
    // the room: a real floor (Darren stands on it), lab panels, a lit ceiling
    Q('labfloor', [-10.4, 0, -4.25], [-4.6, 0, -4.25], [-4.6, 0, -8.8], [-10.4, 0, -8.8], [0, 1, 0]);
    Q('panel', [-10.4, 2.9, -8.8], [-4.6, 2.9, -8.8], [-4.6, 2.9, -4.25], [-10.4, 2.9, -4.25], [0, -1, 0]);
    Q('labwall', [-10.4, 0, -8.8], [-4.6, 0, -8.8], [-4.6, 2.9, -8.8], [-10.4, 2.9, -8.8], [0, 0, 1]);
    Q('labwall', [-10.4, 0, -4.25], [-10.4, 0, -8.8], [-10.4, 2.9, -8.8], [-10.4, 2.9, -4.25], [1, 0, 0]);
    Q('labwall', [-4.6, 0, -8.8], [-4.6, 0, -4.25], [-4.6, 2.9, -4.25], [-4.6, 2.9, -8.8], [-1, 0, 0]);
    // window: a deep frame, the shutter rolled up in its housing, the pane
    { const fr = C(0x585c62, { spec: 0x666666, shin: 25 }); k.box(fr, 2.5, .15, .4, -7.5, 2.325, -4.1); k.box(fr, 2.5, .15, .4, -7.5, .875, -4.1); k.box(fr, .15, 1.3, .4, -8.675, 1.6, -4.1); k.box(fr, .15, 1.3, .4, -6.325, 1.6, -4.1); }
    k.box(grey, 2.7, .26, .22, -7.5, 2.55, -3.9); k.box(dark, 2.5, .04, .05, -7.5, 2.42, -3.8);
    J.box(2.2, 1.3, .04, J.M('glass2', { basic: true, color: 0x203040, op: .3, dw: false }), -7.5, 1.6, -4.1, L.root);
    // inside: bench and cabinets on the back wall, screens, microscope, glovebox, sample shelves, stowage bags, the photo printer by the window, the light panels
    k.box(wht, 4.2, .08, .72, -7.7, .92, -8.42); k.box(C(0x9aa2aa), 4.2, .86, .62, -7.7, .44, -8.48); for (const x of [-9.1, -7.7, -6.3]) k.box(dark, .04, .7, .01, x, .46, -8.165);
    RT.label(L, ['ICE CORE 07', 'T  -41.2 C', 'O2  20.8 %', 'CAM-06  REC'], -8.7, 1.75, -8.78, 0, 1.0, .6, { bg: '#06141c', fg: '#6fe0ff', size: 15 });
    RT.label(L, ['ORBIT 0412', 'JUPITER  LOS', 'PKT  08 s', 'LINK  OK'], -6.9, 1.75, -8.78, 0, 1.0, .6, { bg: '#06141c', fg: '#9cff9a', size: 15 });
    for (const x of [-8.7, -6.9]) k.box(dark, 1.08, .68, .04, x, 1.75, -8.8);
    RT.label(L, [J.tx('LAB A', 'LAB A')], -7.8, 2.6, -8.78, 0, .7, .16, { tw: 96, th: 22, bg: '#2d4f9e', fg: '#fff', size: 14 });
    k.box(dark, .26, .32, .3, -9.7, 1.12, -8.4); k.cyl(dark, .05, .05, .32, 8, -9.7, 1.36, -8.28, .5, 0, 0); k.box(grey, .3, .04, .3, -9.7, .98, -8.36);
    k.box(C(0xc8ccd0), 1.1, .7, .6, -5.4, 1.31, -8.45); k.box(C(0x1a2630), .9, .42, .02, -5.4, 1.36, -8.14); for (const dx of [-.22, .22]) k.cyl(dark, .09, .09, .04, 10, -5.4 + dx, 1.3, -8.13, Math.PI / 2, 0, 0);
    k.box(dark, .2, .13, .11, -7.1, 1.02, -8.3); k.cyl(dark, .045, .045, .1, 8, -7.1, 1.02, -8.22, Math.PI / 2, 0, 0);
    for (const y of [1.3, 1.85]) { k.box(C(0x9aa2aa), .36, .04, 1.7, -4.8, y, -6.6); for (let i = 0; i < 5; i++) k.cyl(i % 2 ? C(0xd0602a) : wht, .07, .07, .26, 8, -4.82, y + .15, -7.3 + i * .34); }
    for (const [y, z] of [[1.5, -5.4], [1.45, -6.2], [2.1, -5.8]]) { k.box(bag, .3, .5, .66, -10.22, y, z); k.box(dark, .32, .05, .68, -10.22, y + .1, z); }
    k.box(dark, .42, .82, .34, -5.25, .41, -4.75); k.box(C(0xd0d0cc), .46, .2, .36, -5.25, .92, -4.75); k.box(wht, .2, .01, .14, -5.25, 1.03, -4.62);
    for (const x of [-8.7, -6.4]) k.box(lamp(0xf2f6ff), 1.2, .03, .42, x, 2.88, -6.5);
    L.light(-7.5, 2.5, -6.3, 0xf0f6ff, 1.3, 7, { always: true });
    // Darren stands on the lab floor, a pace back from the glass; the card is in his right hand when he holds it up
    L.darren = RT.npc(L, 'darren', -7.5, -4.95, 0, { helmet: true, visorUp: true });
    L.card = new THREE.Group(); L.darren.m.elR.add(L.card); L.card.position.set(0, -.42, .02); L.card.rotation.x = 1.8; L.card.visible = false;
    J.box(.4, .4, .02, J.col(0xf0eee6), 0, 0, 0, L.card); const circ = new THREE.Mesh(new THREE.CircleGeometry(.11, 12), J.M('circ', { basic: true, color: 0x0a0a0a, po: true })); circ.position.z = .012; L.card.add(circ);
    L.cardPencil = J.box(.03, .34, .02, J.col(0xd4a41e), 0, 0, .03, L.card); L.cardPencil.rotation.z = .8; L.cardPencil.visible = false;
    L.darren.pose = (m) => { if (L.card.visible) { m.shR.rotation.x = -1.45; m.elR.rotation.x = -.35; } };
    // the lab face: handrails, the name stencil, the drifted camera on its pan-tilt mount with a floodlight over it
    k.bar(yel, [-12.2, 2.85, -3.86], [-4.1, 2.85, -3.86], .05); for (let x = -12.2; x <= -4.05; x += 1.35) k.box(dark, .05, .05, .16, x, 2.85, -3.93);
    for (const x of [-9.25, -5.75]) { k.bar(yel, [x, .5, -3.86], [x, 2.2, -3.86], .05); for (const y of [.5, 2.2]) k.box(dark, .05, .05, .16, x, y, -3.93); }
    RT.label(L, ['LAB A  ·  ODYSSEY 9'], -10.9, 2.15, -3.985, 0, 2.3, .26, { tw: 256, th: 30, bg: '#d6d4cc', fg: '#2a2c30', size: 18 });
    k.box(C(0x9e2b25), .5, .3, .01, -11.6, 1.6, -3.985); k.box(wht, .5, .1, .012, -11.6, 1.6, -3.984);
    L.camMount = [-5, 1.6, -3.7];
    { const [cx, cy, cz] = L.camMount;
      k.box(grey, .34, .34, .04, cx, cy - .05, -3.98); k.box(C(0x55595c), .08, .08, .2, cx, cy - .05, -3.86); k.box(dark, .4, .06, .06, cx, cy - .14, -3.74); for (const s of [-1, 1]) k.box(dark, .05, .24, .06, cx + s * .19, cy - .03, -3.74);
      k.box(C(0x2a2c30), .3, .22, .4, cx, cy, cz); const ln = J.cyl(.07, .09, .14, 10, J.col(0x111111), cx, cy, cz + .26, L.root); ln.rotation.x = Math.PI / 2; J.box(.04, .04, .02, J.M('camRec', { basic: true, color: 0xff3020 }), cx + .1, cy + .08, cz + .2, L.root);
      k.box(dark, .34, .2, .2, cx, 2.5, -3.88); k.box(lamp(0xfff6e0), .28, .14, .02, cx, 2.48, -3.775); L.light(cx, 2.3, -2.9, 0xfff0d8, .9, 6, { always: true }); }
    // on the roof: a radiator wing, a grapple fixture, an antenna with a red nav light
    J.wbox(3.2, 3.2, .06, 'radiator', -10.6, 5.1, -6.6, L.root, 1.6); k.box(dark, .3, .5, .3, -10.6, 3.7, -6.6); k.box(grey, 3.3, .1, .1, -10.6, 3.5, -6.6); k.box(wht, .06, 3.3, .1, -12.25, 5.1, -6.6); k.box(wht, .06, 3.3, .1, -8.95, 5.1, -6.6);
    k.cyl(grey, .26, .32, .2, 10, -6.2, 3.55, -7.2); k.cyl(metal, .06, .06, .35, 6, -6.2, 3.8, -7.2);
    k.cyl(metal, .03, .03, 1.7, 6, -4.4, 4.3, -9.0); const navR = J.sph(.09, 6, 4, lamp(0xff2a20), -4.4, 5.2, -9.0, L.root);

    /* ---------- the station around it: habitat behind the crewlock, the core under the deck, trusses, arrays, radiators ---------- */
    const skinT = J.M('skinTube', { tex: 'skin', flat: false });
    const tube = (r, len, x, y, z, axis = 'x', open = true) => {
      const g = new THREE.CylinderGeometry(r, r, len, 22, 1, open), uv = g.attributes.uv;
      for (let i = 0; i < uv.count; i++) uv.setXY(i, uv.getX(i) * Math.PI * r, uv.getY(i) * len / 2);
      const m = new THREE.Mesh(g, skinT); m.position.set(x, y, z); if (axis === 'x') m.rotation.z = Math.PI / 2; else if (axis === 'z') m.rotation.x = Math.PI / 2; L.root.add(m); return m;
    };
    tube(3.3, 36, -4, 1.4, 14.2);                                       // habitat
    for (let x = -21; x <= 13; x += 4.25) k.cyl(grey, 3.38, 3.38, .28, 22, x, 1.4, 14.2, 0, 0, Math.PI / 2);
    for (let x = -20; x <= 12; x += 2.6) if (Math.abs(x) > 2.8) { k.box(dark, .62, .5, .1, x, 2.5, 11.08, -.33, 0, 0); k.box(lamp(0xffd8a0), .5, .38, .02, x, 2.5, 11.02, -.33, 0, 0); }
    for (const s of [-1, 1]) { k.cyl(wht, 3.3, 2.2, 1.4, 22, -4 + s * 18.7, 1.4, 14.2, 0, 0, s * Math.PI / 2); }
    J.sph(3.0, 16, 12, skinT, 17.2, 1.4, 14.2, L.root); J.sph(3.0, 16, 12, skinT, -25.2, 1.4, 14.2, L.root);
    k.cyl(grey, 1.3, 1.3, 1.2, 14, 17.2, 1.4, 10.9, Math.PI / 2, 0, 0); k.cyl(dark, 1.0, 1.0, .1, 14, 17.2, 1.4, 10.28, Math.PI / 2, 0, 0);
    tube(4.0, 40, -4, -7.4, 3, 'x');                                     // the core module the deck sits on
    for (let x = -22; x <= 14; x += 4.5) k.cyl(grey, 4.08, 4.08, .3, 22, x, -7.4, 3, 0, 0, Math.PI / 2);
    // main truss both ways, with solar wings and a radiator bank
    RT.truss(k, metal, 'x', 20, 74, 1.4, 14.2, 2.6); RT.truss(k, metal, 'x', -28, -80, 1.4, 14.2, 2.6);
    const solarT = new THREE.CanvasTexture(J.tex('solar').image); solarT.wrapS = solarT.wrapT = THREE.RepeatWrapping; solarT.magFilter = THREE.LinearFilter; solarT.minFilter = THREE.LinearMipmapLinearFilter; solarT.anisotropy = 4;
    const solarM = J.M('solarArr', { tex: solarT, color: 0x8a98c8, flat: false, spec: 0x334466, shin: 30, emissive: 0x0c1430 });
    const wing = (X) => {
      const g = new THREE.Group(); g.position.set(X, 1.4, 14.2); g.rotation.z = .4; L.root.add(g);
      k.box(dark, 1.2, 1.2, 1.2, X, 1.4, 14.2);
      for (const s of [-1, 1]) { const zc = s * 14.6; J.box(.12, .12, 26, dark, 0, 0, zc, g); const sg = new J.GB(); for (const dx of [-2.55, 2.55]) sg.box(solarM, dx - 2.3, -.025, zc - 12.5, dx + 2.3, .025, zc + 12.5, 1.5); sg.build(g); J.box(5.4, .1, .2, dark, 0, 0, s * 27.2, g); }
    };
    for (const X of [36, 58, -44, -66]) wing(X);
    for (let i = 0; i < 3; i++) { J.wbox(3.4, 9, .06, 'radiator', 24.4 + i * 3.8, -4.4, 14.2, L.root, 1.7); k.box(dark, .2, .6, .2, 24.4 + i * 3.8, .2, 14.2); }
    k.cyl(metal, .22, .22, 9, 8, 17.2, 8.9, 14.2); const dish = new THREE.Mesh(new THREE.SphereGeometry(2.2, 14, 5, 0, Math.PI * 2, 0, .85), C(0xe8e6e0, { side: THREE.DoubleSide })); dish.position.set(17.2, 13.6, 14.2); dish.rotation.x = Math.PI * .8; L.root.add(dish);
    const navG = J.sph(.12, 6, 4, lamp(0x30ff60), 2.0, 3.3, 10.8, L.root), strobe = J.sph(.16, 6, 4, lamp(0xffffff), 17.2, 13.5, 14.2, L.root);
    { let t = 0; L.every((dt) => { t += dt; navR.visible = t % 2 < 1; navG.visible = (t + 1) % 2 < 1; strobe.visible = t % 1.6 < .08; }); }
    gb.build(L.root); k.build(L.root);
    L.bounds = [-9.2, -3.6, .7, 7.6];
    // the other three pass behind him in grey undershirts, through the corridor beyond the open inner hatch
    L.passers = ['forrest', 'joe', 'mateo', 'parappa'].map((id) => RT.npc(L, id, -1.75, 9.5, Math.PI / 2, { dress: 'shirt' }));
    L.noJump = true;
  },
  stages: [
    async (L) => {
      RT.setPos(0, 6.6, 0);
      const dI = RT.npc(L, 'darren', .9, 6.2, Math.PI * 1.2, { helmet: true, visorUp: true }); L.dIn = dI;
      (async () => { for (const n of L.passers) { n.path([[1.75, 9.5]], .9).then(() => n.hide()); await L.wait(1.4); } })();
      await say(L, 'darren', 'The outside camera on the lab has drifted. You frame it, I\'ll watch from behind the glass.', 'Laboratuvarın dış kamerası kaymış. Sen dışarıdan hizala, ben camın arkasından bakarım.', 'COMMON', 4);
      L.obj(T('Go out through the hatch', 'Kapaktan dışarı çık'), L.hatchIn);
      let ok = false; ix(L, ...L.hatchIn, 'Open the outer hatch', 'Dış kapağı aç', () => { ok = true; }, { once: true, r: 2 });
      await L.until(() => ok);
      dI.hide(); A.door(.5); await J.ui.fade(1, .4); RT.setPos(-.5, 2.6, .81); P.useO2 = false; await J.ui.fade(0, .5);
      let br = 0; L.every((dt) => { br -= dt; if (br <= 0) { br = 3.2; A.breath(.03); } });
    },
    async (L) => {
      L.obj(T('Follow the handrail to the lab window and the drifted camera', 'Tırabzanı izleyip lab penceresine ve kaymış kameraya git'), L.camMount);
      await L.until(() => Math.hypot(P.x - L.camMount[0], P.z - L.camMount[2]) < 2.6);
      L.card.visible = true; L.cardPencil.visible = true; L.darren.look = true;
      await say(L, 'darren', 'Thumbs up when you\'re ready.', 'Hazır olunca başparmak yukarı.', 'COMMON', 2.4);
      L.obj(T('Frame the camera (look at the mount)', 'Kamerayı hizala (bağlantıya bak)'), L.camMount);
      let ok = false; ix(L, ...L.camMount, 'Look through the viewfinder', 'Vizörden bak', () => { ok = true; }, { r: 2.4, once: true });
      await L.until(() => ok);
      // the viewfinder: bracket a white radiator corner between two fixed marks; COMMON is delayed, NEAR is live
      let src = 'NEAR', asked = true, ox = 34, oy = -22, hist = [], clickH = false, clickV = false, idle = 0, said = false;
      const tol = 7 * RT.tol();
      const res = await RT.overlay((x, st) => {
        const lag = src === 'COMMON' ? hist[0] || [ox, oy] : [ox, oy];
        x.fillStyle = '#0a0c10'; x.fillRect(0, 0, 320, 240);
        for (let i = 0; i < 40; i++) { x.fillStyle = '#556'; x.fillRect((i * 53 + lag[0] * .3) % 320, (i * 37 + lag[1] * .3 + 400) % 240, 1, 1); }
        const cx = 120 + lag[0], cy = 120 + lag[1];
        x.fillStyle = '#e8e6dc'; x.fillRect(cx - 40, cy, 44, 6); x.fillRect(cx, cy - 40, 6, 46);   // the radiator corner
        x.fillStyle = '#1a2a3a'; x.fillRect(cx + 50, cy - 30, 70, 60); x.fillStyle = '#f0eee6'; x.fillRect(cx + 70, cy - 12, 30, 30);   // the window, the card
        x.fillStyle = '#000'; x.beginPath(); x.arc(cx + 85, cy + 3, 8, 0, 7); x.fill();
        if (asked && src === 'NEAR') { x.strokeStyle = '#d4a41e'; x.lineWidth = 3; x.beginPath(); x.moveTo(cx + 73, cy - 9); x.lineTo(cx + 97, cy + 15); x.stroke(); }
        x.strokeStyle = clickH ? '#5fe08a' : '#e0262b'; x.lineWidth = 2; x.strokeRect(116, 116, 14, 14);   // bracket mark 1: the corner
        x.strokeStyle = clickV ? '#5fe08a' : '#e0262b'; x.strokeRect(198, 116, 14, 14);                     // bracket mark 2: the crossed card
        RT.font(x, 9); x.fillText((src === 'COMMON' ? T('COMMON · DELAYED', 'ORTAK · GECİKMELİ') : T('NEAR · LIVE', 'YAKIN · CANLI')), 6, 6);
        x.fillText(T('Line both red squares up with the corner and the card', 'İki kırmızı kareyi köşeye ve karta hizala'), 6, 218);
        x.fillText(T('mouse/WASD: tilt   Q: leave', 'fare/WASD: eğ   Q: çık'), 6, 228);
        if (src === 'COMMON' && Math.floor(st.t) % 6 === 0) x.fillText(T('"A bit more left."', '"Biraz daha sola."'), 120, 20);
      }, (dt, st) => {
        const k = J.keys; let mx = J.mouse.dx * .25, my = J.mouse.dy * .25;
        if (k.KeyA) mx -= 40 * dt; if (k.KeyD) mx += 40 * dt; if (k.KeyW) my -= 40 * dt; if (k.KeyS) my += 40 * dt;
        ox = J.clamp(ox - mx, -90, 90); oy = J.clamp(oy - my, -70, 70); if (Math.abs(mx) + Math.abs(my) > .01) idle = 0; else idle += dt;
        hist.push([ox, oy]); if (hist.length > 90) hist.shift();
        if (J.pressed.Digit1) { src = 'COMMON'; A.switchK(); } if (J.pressed.Digit2) { src = 'NEAR'; A.switchK(); A.knuckle(.08, 0, 1); }
        if (J.pressed.Digit3 && src === 'NEAR' && !asked) { asked = true; L.cardPencil.visible = true; J.ui.say('CASE', T('Show the pencil.', 'Kalemi göster.'), 2, 'NEAR'); J.ui.toast(T('Darren snatches Forrest\'s pencil from behind his ear and crosses it over the circle.', 'Darren, Forrest\'ın kalemini kulağının arkasından kapıp dairenin üstüne çapraz tutuyor.'), 4); }
        if (J.pressed.Digit3 && src !== 'NEAR') J.ui.toast(T('On COMMON the picture is stale: only the circle.', 'ORTAK\'ta görüntü bayat: sadece daire.'), 2.5);
        if (src === 'NEAR' && asked) {
          const h = Math.abs(ox) < tol, v = Math.abs(oy) < tol;
          if (h && !clickH) { clickH = true; A.tone(1200, .04, 'square', .08); } if (!h) clickH = false;
          if (v && !clickV) { clickV = true; A.tone(1500, .04, 'square', .08); } if (!v) clickV = false;
          if (clickH && clickV) { st.ok = (st.ok || 0) + dt; if (st.ok > .6) st.end('done'); } else st.ok = 0;
        }
        if (idle > 25 * RT.mult() && !said) { said = true; J.ui.toast(T('Darren gives you a thumbs up and holds the card to the glass again.', 'Darren yine başparmağını kaldırıp kartı cama tutuyor.'), 4); }
        if (J.pressed.KeyQ) st.end('esc');
      });
      if (res !== 'done') { L.ints.forEach(it => { if (it.label && /viewfinder|Vizörden/.test(it.label())) it.on = true; }); await L.until(() => false); }
      A.tone(1800, .1, 'square', .1);
    },
    async (L) => {
      L.cardPencil.visible = true;
      await say(L, 'darren', 'Perfect! That\'s going on the record. You\'re a natural out there, Case.', 'Tamamdır! Bu kayda geçiyor. Dışarıda doğmuşsun sanki, Case.', 'COMMON', 6);
      await say(L, 'case', 'Just don\'t make me come out twice.', 'İkinci kez çıkmamı isteme yeter.', 'COMMON', 2.2);
      await say(L, 'darren', 'No promises.', 'Söz vermiyorum.', 'COMMON', 3);
      L.darren.go(-7.5, -4.6, .8);
      J.ui.toast(T('Darren takes a photo of you through the glass.', 'Darren camdan senin bir fotoğrafını çekiyor.'), 5); A.tone(2200, .05, 'square', .06); J.post.uGl.value = .3; setTimeout(() => J.post.uGl.value = 0, 120);
      L.obj(T('Put your visor to the pane', 'Vizörünü cama daya'), [-7.5, 1.6, -4.0]);
      let ok = false; ix(L, -7.5, 1.6, -4.0, 'Visor to the pane', 'Vizörü cama daya', () => { ok = true; }, { once: true, r: 2.6 });
      let t = 0; await L.until(() => { t += 1 / 60; return ok || t > 14; });
      A.knuckle(ok ? .4 : .15, 0, 2);
      J.ui.toast(ok ? T('Darren knocks twice on the glass. You hear it in your helmet.', 'Darren cama iki kez vuruyor. Sesi kaskında duyuyorsun.') : T('He taps anyway, and waves.', 'Yine de vuruyor ve el sallıyor.'), 4);
      await L.wait(2.5);
      RT.flag('still', true);
      J.ui.toast(T('Darren prints the photo and writes BOTH SIDES across it.', 'Darren fotoğrafı basıp üstüne BOTH SIDES yazıyor.'), 5);
      L.hatchLamp.material = J.M('hlg', { basic: true, color: 0x40ff60 });
      L.obj(T('Return to the hatch', 'Kapağa dön'), [.2, 1, 3.7]);
      await L.until(() => Math.hypot(P.x - .2, P.z - 3.7) < 2.2);
      J.ui.toast(T('Darren opens the hatch for you.', 'Darren kapağı senin için açıyor.'), 3);
      A.door(.5); await L.wait(1.5);
    }
  ]
});

/* ======================================================================
   SCENE 05 · The part you can cut · 31 July · galley and cockpit
   ====================================================================== */
J.JOE_BLOCKS = {
  A: [['Hello, Mum. This is what it sounds like when I make tea here.', 'Merhaba anne. Burada çay yaptığımda böyle bir ses çıkıyor.'], 'taps'],
  B: [['I miss the big ugly mug. I miss the cupboard banging shut.', 'Büyük çirkin kupayı özledim. Dolabın çarparak kapanmasını özledim.']],
  C: [['I suppose I could also say that I miss you.', 'Herhalde seni de özlediğimi söyleyebilirim.']]
};
RT.playJoe = async (L, cut, ch = 'TAPE') => {
  const blocks = cut === 'TEA' ? ['A', 'B'] : cut === 'GOODBYE' ? ['B', 'C'] : ['A', 'B', 'C'];
  for (const b of blocks) { const [tx, taps] = J.JOE_BLOCKS[b]; J.ui.say('JOE', T(...tx), 3.6, ch); if (taps) setTimeout(() => { A.spoon(.25); setTimeout(() => A.spoon(.25), 300); }, 2600); await L.wait(4); }
  J.ui.toast('LOVE YOU, MUM', 3); await L.wait(2.5);
};
J.SCENES.push({
  n: 5, title: ['A message for Mum', 'Anneme mesaj'], date: '31.07.2011', clock: [10, 4, 0], place: ['In orbit · galley and cockpit', 'Yörüngede · mutfak ve kokpit'],
  build(L) {
    RT.ship(L, {}); RT.exterior(L, 'jupiter');
    L.crew = galleyCrew(L, 'shirt', { redThread: true });
    L.crew.mateo.hide();
    L.mateoC = RT.npc(L, 'mateo', L.s.seats.mateo[0], L.s.seats.mateo[1] - .05, Math.PI, { mode: 'sit', y: -.26, dress: 'shirt' });
    L.deckC = J.rtp.deck(L.root); L.deckC.position.set(L.s.seats.mateo[0], .95, L.s.seats.mateo[1] - .25);
    L.phones = new THREE.Group(); L.root.add(L.phones); const hb = new THREE.Mesh(new THREE.TorusGeometry(.1, .015, 3, 10, Math.PI), J.col(0x1a1a1a)); L.phones.add(hb); for (const s of [-1, 1]) J.box(.05, .07, .07, J.col(0x1a1a1a), s * .1, -.02, 0, L.phones);
    L.phones.position.set(L.s.seats.mateo[0], 1.55, L.s.seats.mateo[1] - .05);
    if (RT.f('cupTurned')) L.s.chipped.rotation.y = Math.PI;
    P.lowG = true; L.noJump = true;
  },
  stages: [
    async (L) => {
      RT.setPos(-1.2, 16.4, Math.PI);
      for (let i = 0; i < 6; i++) setTimeout(() => A.clip(.25, (i - 2.5) * .25), 200 + i * 170);   // six cup clips snapped shut
      await L.wait(1.4);
      // Joe drinks from the chipped cup's good side, or turns it a quarter first
      await say(L, 'joe', 'Case, the monthly packet goes out today and my message is still a mess. Help me cut it?', 'Case, aylık paket bugün gidiyor ve mesajım hâlâ berbat. Kesmeme yardım eder misin?', 'ROOM', 4);
      L.obj(T('The outgoing queue for Earth: edit Joe\'s message at the galley radio', 'Dünya\'ya giden sıra: Joe\'nun mesajını mutfak telsizinde düzenle'), [-3.2, 1.45, 12.8]);
      let ok = false; ix(L, -3.2, 1.45, 12.8, 'Open the outgoing message queue', 'Giden mesaj sırasını aç', () => { ok = true; }, { once: true, r: 2.4 });
      await L.until(() => ok);
      const joe = L.crew.joe; joe.mode = 'idle'; await joe.go(-2.4, 13.9, 1.2); L.s.stool.position.set(-2.4, 0, 13.75); joe.x = -2.4; joe.z = 13.75; joe.mode = 'sit'; joe.yaw = 0; joe.yOff = -.27;   // his own bent stool, carried over from the radio
      RT.playback(true); await RT.playJoe(L, 'RAW'); RT.playback(false);
      await say(L, 'joe', 'She\'ll think I only called about the mug.', 'Sadece kupa için aradığımı sanacak.', 'ROOM', 3);
    },
    async (L) => {
      // the tape is twelve seconds; the envelope holds eight
      let sel = null, chosen = null;
      const lab = { TEA: T('Tea in the galley (the tea sounds + the mug)', 'Mutfakta çay (çay sesi + kupa)'), GOODBYE: T('Joe\'s goodbye (the mug + "I miss you")', 'Joe\'nun vedası (kupa + "seni özledim")') };
      // no pop-up editor (it could trap the mouse): hear both eight-second versions, then choose
      J.ui.toast(T('The tape is 12 s; the envelope to Earth holds 8 s. Listen to both versions.', 'Kaset 12 sn, Dünya\'ya giden zarf 8 sn alıyor. İki versiyonu da dinle.'), 5);
      await L.wait(2);
      for (const k of ['TEA', 'GOODBYE']) { J.ui.toast(T('Version: ', 'Versiyon: ') + lab[k], 3); RT.playback(true); await RT.playJoe(L, k); RT.playback(false); await L.wait(.6); }
      chosen = ['TEA', 'GOODBYE'][await G.choose(T('Which eight seconds go to Earth?', 'Dünya\'ya hangi sekiz saniye gitsin?'), [lab.TEA, lab.GOODBYE])];
      RT.flag('joeCut', chosen);
      J.ui.toast(T('Joe types a last line at the end: LOVE YOU, MUM', 'Joe mesajın sonuna bir satır ekliyor: LOVE YOU, MUM'), 4);
      await L.wait(1);
      await say(L, 'joe', 'She\'ll know that sound. That mug\'s been in our kitchen since I was a kid.', 'O sesi tanır. O kupa ben çocukken bile mutfağımızdaydı.', 'ROOM', 6);
      const f = L.crew.forrest; f.mode = 'idle'; await f.go(1.0, 13.4, 1.4); f.look = true;
      await say(L, 'forrest', 'I sent my dad a picture of Jupiter. He wrote back asking if it\'s real.', 'Babama Jüpiter\'in fotoğrafını yolladım. "Bu gerçek mi?" diye yazmış.', 'ROOM', 4);
      await say(L, 'joe', 'What did you tell him?', 'Ne dedin?', 'ROOM', 1.4);
      await say(L, 'forrest', 'I said yes. And that I can\'t tell him the rest.', 'Evet dedim. Gerisini anlatamayacağımı da söyledim.', 'ROOM', 4);
      await L.wait(1);
    },
    async (L) => {
      // what a friend does with quiet
      L.obj(T('Walk to the cockpit', 'Kokpite yürü'), [1.25, 1.2, 9]);
      await L.until(() => P.z < 10.4);
      L.obj(T('Mateo is in the cockpit with his tape player', 'Mateo kokpitte, kaset çalarıyla oturuyor'), [L.s.seats.joe[0], 1, L.s.seats.joe[1]]);
      let how = null;
      ix(L, L.s.seats.joe[0], .8, L.s.seats.joe[1], 'Touch the chair beside him', 'Yanındaki koltuğa dokun', () => { how = 'chair'; }, { once: true, r: 2.4 });
      let t = 0; L.every((dt) => { if (how || L.stage !== 2) return; if (P.z < 10.4 && P.z > 8.4) t += dt; if (t > 7) how = 'door'; });
      await L.until(() => how);
      if (how === 'chair') { RT.seat(L.s.seats.joe[0], 0, L.s.seats.joe[1], Math.PI * .5, 1.6, 1.15); J.ui.toast(T('He offers you the headphones.', 'Sana kulaklığı uzatıyor.'), 3); }
      else J.ui.toast(T('He pulls one earcup aside.', 'Kulaklığın bir tarafını kenara çekiyor.'), 3);
      const ch = how === 'chair' ? 'NEAR' : 'ROOM';
      await say(L, 'mateo', 'This is my street back home. The bakery downstairs, the buses. I recorded it the night before launch.', 'Bu, evdeki sokağım. Alttaki fırın, otobüsler. Fırlatmadan önceki gece kaydettim.', ch, 8);
      J.ui.toast(T('He rewinds the tape to play it again.', 'Kaseti başa sarıyor.'), 3);
      await say(L, 'mateo', 'Glad I brought it. It\'s too quiet up here.', 'İyi ki getirmişim. Burası fazla sessiz.', ch, 3);
      L.obj(T('Set the headphones on the chair, or touch the hatch', 'Kulaklığı koltuğa bırak ya da kapağa dokun'), null);
      let end = false;
      ix(L, L.s.seats.joe[0], 1, L.s.seats.joe[1], 'Set the headphones on the chair', 'Kulaklığı koltuğa bırak', () => { end = true; }, { once: true, r: 2.6 });
      ix(L, 1.25, 1.3, 11.4, 'Touch the hatch', 'Kapağa dokun', () => { end = true; }, { once: true, r: 2.4 });
      await L.until(() => end);
      RT.unseat();
      await L.wait(1);
    }
  ]
});

/* ======================================================================
   SCENE 06 · The thing in the survey frame · 28 August · Callisto
   ====================================================================== */
J.SCENES.push({
  n: 6, title: ['Callisto', 'Callisto'], date: '28.08.2011', clock: [16, 40, 0], place: ['Callisto · landing site and instrument mast (on the way to Europa)', 'Callisto · iniş alanı ve ölçüm direği (Europa yolunda)'],
  build(L) {
    RT.env({ fog: [0x05060a, 60, 320], hemi: [0x70788a, 0x202020, .55], sun: [0xfff6e8, 1.0, [80, 50, -30]] });
    RT.stars(L, 1600);
    const gb = new J.GB(); gb.quadS('rock', [-120, 0, 120], [120, 0, 120], [120, 0, -120], [-120, 0, -120], [0, 1, 0], 5, 16); gb.build(L.root);
    // craters with a real rim profile and a darker, dustier floor; sizes from pits to one old basin, none stacked on another
    const cr = J.seed(606), crM = J.M('crater', { tex: 'rock' }), crF = J.M('craterFl', { tex: 'rock', color: 0x8c8a86, po: true }), blot = (() => { const c = document.createElement('canvas'); c.width = c.height = 64; const x = c.getContext('2d'), g = x.createRadialGradient(32, 32, 2, 32, 32, 32); g.addColorStop(0, 'rgba(255,255,255,1)'); g.addColorStop(.5, 'rgba(255,255,255,.55)'); g.addColorStop(1, 'rgba(255,255,255,0)'); x.fillStyle = g; x.fillRect(0, 0, 64, 64);
      return new THREE.MeshBasicMaterial({ map: J.smoothTex(c), color: 0x141416, transparent: true, opacity: .3, depthWrite: false, polygonOffset: true, polygonOffsetFactor: -1, polygonOffsetUnits: -1 }); })();
    const crater = (cx, cz, R) => {
      const k = .5 + R * .06 + cr() * .3, sg = 20 + (R * 2 | 0);
      const rim = new THREE.Mesh(new THREE.LatheGeometry([new THREE.Vector2(R * .6, .02), new THREE.Vector2(R * (.82 + cr() * .08), .3 * k), new THREE.Vector2(R, .38 * k), new THREE.Vector2(R * (1.3 + cr() * .3), .02)], sg), crM);
      rim.position.set(cx, 0, cz); rim.rotation.y = cr() * 6.28; rim.scale.z = .85 + cr() * .3; L.root.add(rim);
      const fl = new THREE.Mesh(new THREE.CircleGeometry(R * .64, sg), crF); fl.rotation.x = -Math.PI / 2; fl.position.set(cx, .02, cz); L.root.add(fl);
      return rim;
    };
    const placed = [[0, -40, 24], [0, 0, 14]];
    for (let n = 0, tries = 0; n < 22 && tries < 200; tries++) {
      const R = 1 + cr() * cr() * 9, x = (cr() - .5) * 200, z = (cr() - .5) * 200;
      if (placed.some(([px, pz, pr]) => Math.hypot(x - px, z - pz) < pr + R * 1.4)) continue;
      placed.push([x, z, R * 1.4]); crater(x, z, R); n++;
    }
    // soft dark patches and a few low swells so the ground does not read as one repeated tile
    for (let i = 0; i < 18; i++) { const b = new THREE.Mesh(new THREE.PlaneGeometry(14 + cr() * 30, 14 + cr() * 30), blot); b.rotation.x = -Math.PI / 2; b.scale.set(1, .5 + cr() * .6, 1); b.rotation.z = cr() * 6.28; b.position.set((cr() - .5) * 220, .012 + i * .0005, (cr() - .5) * 220); L.root.add(b); }
    for (let i = 0; i < 7; i++) { const a = cr() * 6.283, d = 70 + cr() * 40, R = 16 + cr() * 24, hl = new THREE.Mesh(new THREE.SphereGeometry(R, 14, 7), crM); hl.scale.y = .05 + cr() * .06; hl.position.set(Math.cos(a) * d, -.2, Math.sin(a) * d); L.root.add(hl); }
    L.rim = crater(0, -40, 22);   // the old basin north of the lander
    const j = J.makeJupiter(110); j.position.set(-150, 60, -300); L.root.add(j);
    // the lander (attached to the spine), the five-rung stair, the lab window with Joe behind it
    J.wbox(6, 3.4, 9, 'lander', 0, 2.6, 9, L.root); J.addCol(-3, 4.5, 3, 13.5, -1, 5);
    { const d = J.col(0x2a2c30, { spec: 0x666666, shin: 20 }), m = J.col(0x8a8e92, { spec: 0xcccccc, shin: 40 });
      for (const [x, z] of [[-3.2, 5.2], [3.2, 5.2], [-3.2, 12.8], [3.2, 12.8]]) { const l = J.box(.2, 1.4, .2, m, x, .7, z, L.root); l.rotation.z = x > 0 ? -.3 : .3; J.cyl(.5, .55, .1, 8, d, x * 1.12, .05, z, L.root); }
      const nose = J.cyl(.8, 2.6, 2.4, 10, J.M('shw', { tex: 'lander' }), 0, 2.6, 14.7, L.root); nose.rotation.x = Math.PI / 2;
      for (const s of [-1, 1]) { const e = J.cyl(.6, .9, 1.2, 10, d, s * 1.6, 2.4, 13.9, L.root); e.rotation.x = -Math.PI / 2; }
      J.box(6.1, .35, 9.1, J.col(0xd0602a), 0, 3.4, 9, L.root); J.box(1.2, .9, .06, J.M('cockpit', { color: 0x2a4a60, spec: 0xffffff, shin: 90, emissive: 0x0a1a28 }), 2, 2.9, 4.48, L.root); }
    for (let i = 0; i < 5; i++) J.box(1, .08, .3, J.col(0x777777), 0, .2 + i * .25, 4.2 - i * .02, L.root);
    J.box(1.4, 1.1, .05, J.M('lwin', { basic: true, color: 0x1a2a3a, op: .55, dw: false }), -2, 2.8, 4.48, L.root);
    L.joe = RT.npc(L, 'joe', -2, 5.3, Math.PI, { dress: 'shirt', redThread: true }); L.joe.yOff = 1.4;
    L.w1 = RT.npc(L, 'darren', -2.4, 5.6, Math.PI, { dress: 'shirt' }); L.w1.yOff = 1.4; L.w2 = RT.npc(L, 'forrest', -1.6, 5.6, Math.PI, { dress: 'shirt' }); L.w2.yOff = 1.4; L.w3 = RT.npc(L, 'parappa', -1.2, 5.9, Math.PI, { dress: 'shirt' }); L.w3.yOff = 1.4;
    L.light(-2, 3, 5, 0xffe2b8, .9, 5, { always: true });
    L.buoy = J.rtp.buoy(L.root); L.buoy.position.set(2, 4.7, 8);
    // the survey mast, two reflector boards, a cable tray
    const m = J.rtp.mast(L.root); m.g.position.set(1.5, 0, 0); L.vane = m.vane; J.addCol(1.3, -.2, 1.7, .2, -1, 3);
    L.boards = { RIDGE: [-14, -16], PIT: [13, -9] };
    for (const k in L.boards) { const b = J.rtp.board(L.root, k); b.position.set(L.boards[k][0], 0, L.boards[k][1]); b.lookAt(1.5, 0, 0); }
    J.box(.3, .08, 4, J.col(0x555555), 1.5, .04, 2.2, L.root);
    L.inst = new THREE.Group(); L.root.add(L.inst); L.inst.position.set(2.2, 0, .3);
    J.box(.7, .9, .4, J.col(0x30343a), 0, .45, 0, L.inst);
    L.sockB = J.box(.1, .1, .05, J.col(0x111111), -.18, .8, .21, L.inst); L.sockR = J.box(.1, .1, .05, J.col(0x111111), .18, .8, .21, L.inst);
    RT.label(L, ['BEARING   RETURN'], 2.2, .66, .515, 0, .6, .07, { tw: 160, th: 18, bg: '#1a1a1a', fg: '#e8e2d0', size: 12 });
    L.cradle = J.box(.22, .1, .1, J.col(0x55595c), 2.2, .62, .52, L.root);
    L.plugM = J.rtp.plug(L.root); L.plugM.position.set(2.2, .7, .55);
    L.needle = J.rtp.screen(L.root, .3, .12, 96, 36); L.needle.m.position.set(2.65, .7, .51);
    L.dial = J.cyl(.14, .14, .05, 8, J.col(0x9a968a), 2.2, .92, .1, L.root); L.dial.rotation.x = Math.PI / 2;
    L.mateo = RT.npc(L, 'mateo', 3.0, 1.0, -Math.PI / 2, { helmet: true });
    J.groundFn = () => 0; P.lowG = true; L.surf = () => 'snow';
    L.bounds = [-40, -45, 40, 20];
  },
  stages: [
    async (L) => {
      RT.setPos(0, 4, RT.yawTo(0, 4, 2.2, .3));
      let br = 0; L.every((dt) => { br -= dt; if (br <= 0) { br = 3.4; A.breath(.03); } });
      const drawNeedle = (v) => L.needle.draw((x, w, h) => { x.fillStyle = '#e8e2d0'; x.fillRect(0, 0, w, h); x.fillStyle = '#1a1a1a'; x.font = '10px monospace'; x.fillText('CHARGE', 4, 4); x.fillRect(4, 20, (w - 8) * v, 8); });
      drawNeedle(1); L.drawNeedle = drawNeedle;
      J.ui.toast(T('Callisto. Grey ground, a black sky and Jupiter over the horizon.', 'Callisto. Gri zemin, kapkara gökyüzü, ufukta Jüpiter.'), 5);
      await say(L, 'mateo', 'Test the mast. Press the two buttons on the instrument: BEARING, then RETURN.', 'Direği test edelim. Cihazdaki iki düğmeye bas: önce BEARING, sonra RETURN.', 'SUIT', 4);
      L.obj(T('Press BEARING on the instrument, then RETURN', 'Cihazda önce BEARING\'e, sonra RETURN\'e bas'), [2.2, .9, .6]);
      const done = { B: false, R: false };
      for (const [k, sk] of [['B', L.sockB], ['R', L.sockR]]) {
        const p = wp(sk);
        ix(L, p.x, p.y + .05, p.z, k === 'B' ? 'BEARING: send the sightline to the buoy' : 'RETURN: send a voice packet', k === 'B' ? 'BEARING: görüş hattını şamandıraya yolla' : 'RETURN: ses paketi yolla', async () => {
          A.plug(); drawNeedle(0); L.refill = true;
          if (k === 'B') { J.ui.toast(T('The buoy blinks: bearing stored.', 'Şamandıra yanıp sönüyor: yön kaydedildi.'), 3); A.beep(1500, .1); }
          else { A.carrier(1.2); await say(L, 'mateo', 'Got you on the suit line.', 'Seni kıyafet hattından duyuyorum.', 'SUIT', 2.4); }
          done[k] = true;
          for (let i = 0; i <= 10; i++) { drawNeedle(i / 10); await L.wait(.05); } L.refill = false;
          if (!(done.B && done.R)) J.ui.toast(T('Now the other button.', 'Şimdi diğer düğme.'), 2.5);
        }, { r: 2.4, once: true, cond: () => !L.refill });
      }
      await L.until(() => done.B && done.R);
    },
    async (L) => {
      await say(L, 'mateo', 'I\'ll point the vane at the ridge board. Watch.', 'Kanadı sırttaki panoya çeviriyorum. İzle.', 'SUIT', 3);
      const bp = L.boards.RIDGE, aim = Math.atan2(bp[0] - 1.5, bp[1] - 0);
      for (let i = 0; i < 60; i++) { L.vane.rotation.y += J.angDiff(L.vane.rotation.y, aim) * .08; await L.wait(1 / 60); }
      RT.flag('board', 'RIDGE');
      J.ui.toast(T('The vane swings round to the ridge board. The mast is working.', 'Kanat sırttaki panoya dönüyor. Direk çalışıyor.'), 3.5);
      await L.wait(2);
      L.obj('', null);
    },
    async (L) => {
      await say(L, 'joe', 'Case, roll the camera five degrees down.', 'Case, kamerayı beş derece aşağı eğ.', 'COMMON', 3);
      let ok = false; ix(L, 1.5, 2.5, .2, 'Look through the mast camera', 'Direk kamerasından bak', () => { ok = true; }, { once: true, r: 3 });
      await L.until(() => ok);
      let roll = 0, zoom = 0, stage = 0, played = false;
      await RT.overlay((x, st) => {
        x.fillStyle = '#101014'; x.fillRect(0, 0, 320, 240);
        const hy = 150 - roll * 14 + zoom * 18; x.fillStyle = '#3a3a40'; x.fillRect(0, hy, 320, 240 - hy);
        x.strokeStyle = '#5a5a62'; x.lineWidth = 2; x.beginPath(); x.ellipse(160, hy + 6, 120 + zoom * 40, 10 + zoom * 4, 0, 0, 7); x.stroke();
        if (roll >= 5) {
          const tt = st.t * .25;
          if (zoom === 0) for (let i = 0; i < 7; i++) { x.fillStyle = '#fff'; x.fillRect(120 + i * 9 + tt * 10 % 20, hy - 2 + (i % 2) * 2, 2, 2); }
          else if (zoom === 1) { x.fillStyle = '#ddd'; for (let i = 0; i < 7; i++) x.fillRect(126 + i * 10, hy - 14, 3, 14 - (i % 3) * 3); x.fillRect(124, hy - 16, 72, 3); }   // a broken metal comb
          else { x.strokeStyle = '#a82418'; x.lineWidth = 5; x.beginPath(); x.arc(150, hy - 60, 22, 0, 7); x.stroke(); x.fillStyle = '#7a1810'; x.fillRect(146, hy - 38, 8, 26); x.fillRect(140, hy - 14, 6, 14); x.fillRect(154, hy - 12, 6, 12); }   // ring-shaped bow, short shaft, two teeth
        }
        RT.font(x, 9); x.fillText(T('MAST CAM  roll ', 'DİREK KAM  eğim ') + (-roll) + '°  zoom ' + (zoom + 1) + 'x', 6, 6);
        x.fillText(roll < 5 ? T('the camera tilts down...', 'kamera aşağı eğiliyor...') : T('E / Space / click: zoom in (twice)', 'E / Boşluk / tık: yakınlaştır (iki kez)'), 6, 226);
      }, (dt, st) => {
        if (roll < 5) { st.rt = (st.rt || 0) + dt; if (st.rt > .35) { st.rt = 0; roll++; A.clip(.15); } }
        const zk = J.pressed.KeyZ || J.pressed.KeyE || J.pressed.Space || J.mouse.click; if (L.autoOn && roll >= 5 && Math.random() < .05) J.pressed.KeyZ = true;
        if (roll >= 5 && !played) { played = true; A.kies({ seg: 'A', vol: .25, filter: 'radio', rate: .85, label: T('suit radio, faint', 'kıyafet telsizi, çok hafif') }); J.ui.toast(T('Seven white dots on the crater rim. They move at the same moment, like one thing.', 'Krater kenarında yedi beyaz nokta. Hepsi aynı anda kıpırdıyor, tek bir şeymiş gibi.'), 4); }
        if ((zk || J.pressed.KeyZ) && roll >= 5 && zoom < 2) { zoom++; A.tone(900, .05, 'square', .06); if (zoom === 2) { J.ui.toast(T('Zoomed in: something dark red, shaped like the head of a key. It turns toward the camera.', 'Yakın plan: koyu kırmızı, anahtar başına benzeyen bir şey. Kameraya doğru dönüyor.'), 5); A.kies({ seg: 'B', vol: .18, filter: 'radio', rate: .9 }); } }
        if (zoom === 2) { st.z2 = (st.z2 || 0) + dt; if (st.z2 > 4.5) st.end(); }
      });
      await say(L, 'joe', 'I\'m logging it. Seven objects, moving together. Nobody touch anything.', 'Kayda geçiyorum. Yedi cisim, birlikte hareket ediyor. Kimse bir şeye dokunmasın.', 'COMMON', 4);
      await say(L, 'mateo', 'Case... how many of us came down here?', 'Case... buraya kaç kişi indik?', 'SUIT', 3);
      await say(L, 'case', 'Two. You and me.', 'İki. Sen ve ben.', 'SUIT', 2);
      await say(L, 'mateo', 'Then who\'s that walking on the rim?', 'O zaman krater kenarında yürüyen kim?', 'SUIT', 2.6);
      // look back: three little sleeves lift behind the glass
      for (const n of [L.joe, L.w1, L.w2, L.w3]) n.mode = 'point';
      { const fig = RT.npc(L, 'mateo', -18, -22, Math.PI / 2, { helmet: true, ghost: true }); fig.m.root.scale.setScalar(1.02); fig.path([[-8, -24], [6, -26]], .6).then(() => fig.hide()); J.ui.toast(T('Far off, someone in a suit is walking along the rim. Everyone else is inside the lander.', 'Uzakta, kıyafetli biri krater kenarında yürüyor. Diğer herkes iniş aracının içinde.'), 6); A.kies({ seg: 'B', vol: .25, filter: 'radio', label: T('suit radio, faint', 'kıyafet telsizi, çok hafif') }); }
      L.obj(T('Go back to the lander stair for fresh oxygen', 'Taze oksijen için iniş aracının merdivenine dön'), [0, 1, 4.4]);
      await L.until(() => Math.hypot(P.x, P.z - 4.4) < 1.6);
      J.ui.toast(T('The figure walks into a cleft on the crater rim and is gone. Mateo is already going after it.', 'Figür krater kenarındaki bir yarığa girip kayboluyor. Mateo şimdiden peşinden gidiyor.'), 6);
      await L.wait(3);
    }
  ]
});
})();
