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
        const six = [['FORREST', 'Left front.', 'Sol ön.'], ['JOE', 'Behind your elbow.', 'Dirseğinin arkasında.'], ['DARREN', 'Best seat in the house.', 'Evin en iyi koltuğu.'], ['MATEO', 'Can\'t feel my left foot.', 'Sol ayağımı hissetmiyorum.'], ['PARAPPA', 'Right rear. Last-minute addition.', 'Arka sağ. Son dakika eklemesi.'], ['CASE', 'Here.', 'Burada.'], ['DARREN?', 'Best seat in the house. (identical, same tiny cough)', 'Evin en iyi koltuğu. (birebir aynı, aynı küçük öksürük)']];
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
    L.pencil = new THREE.Group(); L.root.add(L.pencil); J.box(.012, .16, .012, J.col(0xd4a41e), 0, 0, 0, L.pencil); J.box(.013, .02, .013, J.col(0x333333), 0, .08, 0, L.pencil);
    L.pencil.position.set(1.4, 1.0, 4.2); L.pencil.rotation.z = 1.2;
    L.tagSwitch = RT.label(L, ['MARK FOR', 'INSPECTION'], -2.5, 1.06, 3.3, 0, .34, .14, { tw: 96, th: 40, bg: '#8a6a10', fg: '#111', size: 12 });
    L.privSwitch = RT.label(L, ['ASK ON', 'PRIVATE'], -2.05, 1.06, 3.3, 0, .34, .14, { tw: 96, th: 40, bg: '#2d4f9e', fg: '#fff', size: 12 });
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
      const sheet = RT.label(L, [T('POWER DRAW', 'GÜÇ ÇEKİŞİ'), '', 'LOCKER A ......', 'LOCKER D ......', '> LOCKER M ~~~ <', 'LOCKER J ......'], -.9, 1.4, 5.0, Math.PI * .9, .5, .4, { tw: 160, th: 128, bg: '#e8e2d0', fg: '#1a1a1a', size: 13 });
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
      L.obj(T('Release your harness and catch the pencil', 'Emniyet kemerini çöz ve kalemi yakala'), [1.0, 2.3, 5.2]);
      let caught = false, free = false;
      L.every((dt) => { if (L.stage !== 2 || caught) return; L.pencil.position.lerp(new THREE.Vector3(1.0, 2.55, 5.2), dt * .7); L.pencil.rotation.z += dt * .6; L.pencil.rotation.x += dt * .3; });
      ix(L, -1.3, .72, 4.0, 'Release harness', 'Kemeri çöz', () => { free = true; P.seat.range = 3.1; P.eye = 1.45; P.seat.up = 1.3; A.clip(.3); }, { r: 1.6, once: true });
      L.interact(1.0, 2.5, 5.2, () => T('Catch the pencil', 'Kalemi yakala'), () => { caught = true; A.clip(.2); }, { r: 4, cond: () => free });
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
  const pos = { forrest: [-1.6, 18.4, Math.PI / 2], darren: [-.5, 19.4, Math.PI], joe: [.6, 19.4, Math.PI], mateo: [1.6, 18.4, -Math.PI / 2], parappa: [1.5, 19.35, -Math.PI * .78] };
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
    RT.label(L, ['TABLE'], .3, .835, 18.95, 0, .2, .05, { tw: 64, th: 16, bg: '#d4a41e', fg: '#111', size: 11 }).rotation.x = -Math.PI / 2;
    RT.label(L, ['WINDOW'], 7.34, 1.25, 17.6, -Math.PI / 2, .22, .06, { tw: 64, th: 16, bg: '#d4a41e', fg: '#111', size: 11 });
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
      await c.darren.go(-.5, 19.4, 1.2); c.darren.mode = 'sit'; c.darren.yaw = Math.PI;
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
    RT.env({ fog: null, hemi: [0x5a6070, 0x181818, .65], sun: [0xfff4e8, 1.1, [-20, 40, 60]] });
    RT.stars(L, 1600);
    const j = J.makeJupiter(160); j.position.set(-30, -60, -320); L.root.add(j); L.every((dt) => j.rotation.y += dt * .004);
    // airlock interior (small room) and the hull outside it
    const gb = new J.GB();
    gb.box('pad', -2, 0, 8, 2, 2.6, 8.1); gb.box('pad', -2, 0, 4, -1.9, 2.6, 8); gb.box('pad', 1.9, 0, 4, 2, 2.6, 8); gb.box('panel', -2, 2.6, 4, 2, 2.7, 8); gb.box('floor', -2, -.1, 4, 2, 0, 8);
    gb.box('hull', -12, -1, -4, 4, 0, 4);       // hull top outside
    gb.box('hull', -12, 0, -4.2, -8.6, 3.2, -4); gb.box('hull', -6.4, 0, -4.2, -5, 3.2, -4); gb.box('hull', -8.6, 0, -4.2, -6.4, .95, -4); gb.box('hull', -8.6, 2.25, -4.2, -6.4, 3.2, -4);   // lab outer wall around the window
    L.light(-4.2, 2.6, -1.8, 0xfff0d8, 1.3, 9, { always: true });
    // the hatch wall: padded inside, hull plating outside, closed on both sides of the door and above it
    for (const sx of [-1, 1]) { gb.box('pad', sx < 0 ? -2 : .75, 0, 4, sx < 0 ? -.75 : 2, 2.6, 4.12); gb.box('hull', sx < 0 ? -2.15 : .75, 0, 3.88, sx < 0 ? -.75 : 2.15, 2.85, 4); }
    gb.box('pad', -.75, 2.15, 4, .75, 2.6, 4.12); gb.box('hull', -.75, 2.15, 3.88, .75, 2.85, 4);
    // the module's outer skin, so from the rail it reads as a closed airlock and not a cut-away set
    gb.box('hull', -2.15, 0, 8.1, 2.15, 2.85, 8.25); gb.box('hull', -2.15, 0, 4, -2, 2.85, 8.1); gb.box('hull', 2, 0, 4, 2.15, 2.85, 8.1); gb.box('hull', -2.15, 2.7, 4, 2.15, 2.85, 8.1);
    gb.build(L.root);
    J.addCol(-2.2, 8, 2.2, 8.3); J.addCol(-2.2, 4, -1.9, 8.3); J.addCol(1.9, 4, 2.2, 8.3);
    J.addCol(-2.2, 3.85, -.72, 4.16); J.addCol(.72, 3.85, 2.2, 4.16);
    L.doorCol = J.addCol(-.75, 3.88, .75, 4.14);                       // the hatch itself: you go through it only when it is opened for you
    J.addCol(-12, 4.05, -2.2, 9); J.addCol(2.2, 4.05, 6, 9);            // no walking off the hull beside the module
    // hull dressing: the plating drops away at the edges, a few handholds and a hazard strip along the walkway
    { const sk = J.col(0x3a3d42), hz = J.M('hzS', { tex: 'hazard', po: true });
      J.wbox(16, 3, .2, 'hull', -4, -2.5, -4.1, L.root).rotation.x = .5; J.wbox(.2, 3, 8, 'hull', 4.1, -2.5, 0, L.root).rotation.z = -.5; J.wbox(.2, 3, 8, 'hull', -12.1, -2.5, 0, L.root).rotation.z = .5;
      for (let z = -3.2; z <= 3.2; z += 1.6) J.box(.3, .025, .9, hz, -2.2, .012, z, L.root);
      for (const [x, z] of [[-4, 2.6], [-6.5, 1.2], [-9.5, -1], [-3.4, -2.6]]) { J.box(.5, .06, .06, sk, x, .16, z, L.root); for (const d of [-.22, .22]) J.box(.05, .16, .05, sk, x + d, .08, z, L.root); }
      for (const [x, z, w, d] of [[-10.6, 2.4, 1.2, .9], [.4, -2.8, .9, .7], [-6, 3.3, .8, .5]]) { J.box(w, .28, d, J.col(0x6a6e72), x, .14, z, L.root); J.box(w * .6, .05, d * .5, sk, x, .3, z, L.root); } }
    // floor arcs worn around the hatch
    for (let i = 0; i < 3; i++) { const r = new THREE.Mesh(new THREE.RingGeometry(.8 + i * .2, .84 + i * .2, 16, 1, 0, Math.PI), J.M('arc', { basic: true, color: 0x9a968a, po: true })); r.rotation.x = -Math.PI / 2; r.position.set(0, .01, 4.2); L.root.add(r); }
    L.hatchIn = [0, 1.2, 4.1];
    J.box(1.2, 2, .1, J.M('hatchDoor', { tex: 'door' }), 0, 1, 4, L.root); L.hatchLamp = J.box(.12, .12, .05, J.M('hl', { basic: true, color: 0xff3020 }), .8, 2.1, 4.06, L.root);
    for (const [w, h, x, y] of [[1.5, .14, 0, 2.07], [1.5, .14, 0, -.03], [.14, 2.2, -.67, 1], [.14, 2.2, .67, 1]]) J.box(w, h, .16, J.col(0x23262a), x, y, 3.98, L.root);
    { const wh = new THREE.Mesh(new THREE.TorusGeometry(.22, .035, 6, 16), J.col(0xb8b4a8)); wh.position.set(0, 1.15, 3.93); L.root.add(wh); for (const a of [0, Math.PI / 2]) { const sp = J.box(.42, .03, .03, J.col(0xb8b4a8), 0, 1.15, 3.93, L.root); sp.rotation.z = a; } }
    L.light(0, 2.3, 6, 0xfff0d8, 1.1, 8, { always: true });
    // the rail: six metres, ending at the lab window
    J.box(.06, .06, 6.5, J.col(0xd4a41e), -1.2, .9, .7, L.root);
    for (let z = -2.2; z <= 3.8; z += 1.2) J.box(.05, .9, .05, J.col(0xd4a41e), -1.2, .45, z, L.root);
    L.bounds = [-9.2, -3.6, 1.6, 7.6];
    // the lab window and Darren behind the glass
    J.box(2.2, 1.3, .04, J.M('glass2', { basic: true, color: 0x203040, op: .3, dw: false }), -7.5, 1.6, -4.1, L.root);
    J.wbox(3.6, 3, .1, 'white', -7.5, 1.5, -6.6, L.root); J.wbox(.1, 3, 2.5, 'white', -9.3, 1.5, -5.3, L.root); J.wbox(.1, 3, 2.5, 'white', -5.7, 1.5, -5.3, L.root);
    L.light(-7.5, 2.4, -5.2, 0xffffff, 1.2, 6, { always: true });
    L.darren = RT.npc(L, 'darren', -7.5, -4.6, 0, { helmet: true, visorUp: true });
    L.card = new THREE.Group(); L.root.add(L.card); L.card.position.set(-7.1, 1.5, -4.35); L.card.visible = false;
    J.box(.5, .5, .02, J.col(0xf0eee6), 0, 0, 0, L.card); const circ = new THREE.Mesh(new THREE.CircleGeometry(.14, 12), J.M('circ', { basic: true, color: 0x0a0a0a, po: true })); circ.position.z = .012; L.card.add(circ);
    L.cardPencil = J.box(.03, .4, .02, J.col(0xd4a41e), 0, 0, .03, L.card); L.cardPencil.rotation.z = .8; L.cardPencil.visible = false;
    // the drifted camera on the outside of the lab
    L.camMount = [-5, 1.6, -3.7];
    J.box(.3, .22, .4, J.col(0x2a2c30), ...L.camMount, L.root);
    { const [cx, cy, cz] = L.camMount; J.box(.06, .06, .5, J.col(0x55595c), cx, cy - .05, cz - .42, L.root); J.box(.3, .3, .04, J.col(0x3a3e42), cx, cy - .05, cz - .68, L.root); const ln = J.cyl(.07, .09, .14, 10, J.col(0x111111), cx, cy, cz + .26, L.root); ln.rotation.x = Math.PI / 2; J.box(.04, .04, .02, J.M('camRec', { basic: true, color: 0xff3020 }), cx + .1, cy + .08, cz + .2, L.root); }
    // the other three pass behind him in grey undershirts
    L.passers = ['forrest', 'joe', 'mateo', 'parappa'].map((id, i) => RT.npc(L, id, -1.2 + i * .4, 9.5, Math.PI / 2, { dress: 'shirt' }));
    L.noJump = true;
  },
  stages: [
    async (L) => {
      RT.setPos(0, 6.6, 0);
      const dI = RT.npc(L, 'darren', .9, 6.2, Math.PI * 1.2, { helmet: true, visorUp: true }); L.dIn = dI;
      L.passers.forEach((n, i) => n.path([[1.6, 9.5 - i * .2], [1.6, 9.5]], .9));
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
      L.darren.go(-7.5, -4.3, .8);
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
    for (let i = 0; i < 26; i++) { const r = new THREE.Mesh(new THREE.TorusGeometry(2 + Math.random() * 6, .4, 3, 12), J.M('crater', { tex: 'rock' })); r.rotation.x = Math.PI / 2; r.position.set((Math.random() - .5) * 200, 0, (Math.random() - .5) * 200); if (Math.hypot(r.position.x, r.position.z) > 14) L.root.add(r); }
    L.rim = new THREE.Mesh(new THREE.TorusGeometry(22, 1.6, 4, 24), J.M('crater', { tex: 'rock' })); L.rim.rotation.x = Math.PI / 2; L.rim.position.set(0, 0, -40); L.root.add(L.rim);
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
