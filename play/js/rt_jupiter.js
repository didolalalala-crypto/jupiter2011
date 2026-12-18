'use strict';
/* Jupiter itself: the companion probe G.U.B.7 ("Gubby") goes into the clouds. April 2011, a few weeks after the 72-hour transit. */
(() => {
const G = J.G, P = G.P, A = J.A, RT = J.RT, T = J.tx;
const say = (L, who, en, tr, ch, dur) => RT.say(L, who, en, tr, ch, dur);
const ix = (L, x, y, z, en, tr, fn, o = {}) => L.interact(x, y, z, () => T(en, tr), fn, Object.assign({ r: 2.2 }, o));
const probe = (parent) => {
  const g = new THREE.Group(); parent.add(g);
  J.cyl(.32, .38, 1.0, 8, J.col(0xcfcac0, { spec: 0xffffff, shin: 40 }), 0, .5, 0, g);
  const nose = new THREE.Mesh(new THREE.ConeGeometry(.32, .5, 8), J.col(0xb8572a)); nose.position.y = 1.25; g.add(nose);   // heat shield
  J.cyl(.4, .4, .06, 8, J.col(0x2a2a2a), 0, .02, 0, g);
  J.box(.02, .5, .02, J.col(0x999999), .18, 1.2, 0, g); J.box(.08, .03, .08, J.M('gubLamp', { basic: true, color: 0x40ff60 }), .18, 1.46, 0, g);
  return g;
};
J.S_JUP = {
  rt: true, crew: 'case', quiet: true, n: 0, cam: 3, title: ['Gubby', 'Gubby'], date: '11.04.2011', clock: [14, 2, 0], place: ['Jupiter orbit · the G.U.B.7 probe', 'Jüpiter yörüngesi · G.U.B.7 sondası'],
  help: 'Sonda günü. Sonda bölmesine git (T koridorunun doğusu), G.U.B.7 sondasını üç adımda hazırla, kilidi boşaltıp bırak. Bırakır bırakmaz bölmedeki konsolda A/D ile sondanın sinyalini ortadaki bantta tut.',
  build(L) {
    RT.ship(L, {}); RT.exterior(L, 'jupiter');
    // big in the windows but well clear of the hull: at -240 its haze shell enclosed the cockpit and tinted it yellow
    if (L.jup) { L.jup.scale.setScalar(1.7); L.jup.position.set(30, -60, -420); }
    L.forrest = RT.npc(L, 'forrest', 1.3, 4.25, Math.PI, { mode: 'sit', y: -.26 });
    L.joe = RT.npc(L, 'joe', .8, 6.9, Math.PI, { look: true });
    L.darren = RT.npc(L, 'darren', -2.6, 7.6, Math.PI * .8, { look: true });
    L.mateo = RT.npc(L, 'mateo', 2.6, 8.2, -Math.PI * .7, { look: true });
    L.parappa = RT.npc(L, 'parappa', 12.6, 36.6, Math.PI / 2, { look: true });
    L.gub = probe(L.root); L.gub.position.set(14.6, 0, 38.2);
    RT.label(L, ['G.U.B.7'], 14.6, .62, 37.8, 0, .4, .1, { tw: 96, th: 24, bg: '#1a1a1a', fg: '#e8e2d0', size: 14 });
    RT.label(L, [J.tx('PROBE BAY · G.U.B.7', 'SONDA BÖLMESİ · G.U.B.7')], 13.75, 2.3, 34.9, 0, 1.4, .18, { tw: 256, th: 32, bg: '#d4a41e', fg: '#111', size: 16 });
    L.outer = J.box(.12, 2.2, 1.6, J.M('outerHatch', { tex: 'hazard' }), 17.42, 1.1, 37.5, L.root);
    L.noJump = true;
  },
  stages: [
    async (L) => {
      RT.setPos(-.6, 9.4, 0);
      J.ui.toast(T('Jupiter fills the cockpit windows. Sixteen days in orbit.', 'Jüpiter kokpit camlarını dolduruyor. Yörüngede on altıncı gün.'), 4);
      await L.wait(1);
      await say(L, 'forrest', 'Sixteen days and I still can\'t stop looking. Today we drop Gubby.', 'On altı gün oldu, hâlâ camdan bakmaya doyamıyorum. Bugün Gubby\'yi bırakıyoruz.', 'CABIN', 4);
      await say(L, 'joe', 'G.U.B.7. The companion probe. On paper it used to be called Cub Scout D. It dives into the clouds and measures until the pressure crushes it. No microphone needed.', 'G.U.B.7. Eşlikçi sonda, kâğıt üstündeki eski adı Cub Scout D. Bulutlara dalacak, basınç onu ezene kadar ölçecek. Mikrofona gerek yok.', 'CABIN', 5);
      await say(L, 'darren', 'I\'m on camera. Everything goes on the record.', 'Ben kameradayım. Her şey kayda geçiyor.', 'CABIN', 3);
      await say(L, 'mateo', 'A microphone costs nothing. Let\'s hear what Jupiter sounds like.', 'Mikrofonun bir maliyeti yok. Jüpiter\'in sesi nasıl, duyalım.', 'CABIN', 3.5);
      L.obj(T('Go to the probe bay (the airlock, east end of the T)', 'Sonda bölmesine git (hava kilidi, T koridorunun doğu ucu)'), [13.75, 1.2, 36.5]);
      await L.until(() => Math.hypot(P.x - 13.75, P.z - 36.8) < 2.6);
      L.obj('', null);
    },
    async (L) => {
      if (Math.hypot(P.x - 13.75, P.z - 36.8) > 4) RT.setPos(13.75, 35.6, Math.PI);
      await say(L, 'parappa', 'Heat shield is good. The microphone switch is yours, Commander. Joe asked me to leave it off.', 'Isı kalkanı tamam. Mikrofon anahtarı sende, komutanım. Joe kapalı bırakmamı istedi.', 'ROOM', 4.5);
      const steps = [['Check the heat shield (hold)', 'Isı kalkanını kontrol et (basılı tut)', 1.2], ['Switch the microphone on', 'Mikrofonu aç', 0], ['Release the separation lock (hold)', 'Ayrılma kilidini çöz (basılı tut)', 1.6]];
      for (let i = 0; i < steps.length; i++) {
        const [en, tr, h] = steps[i]; let ok = false;
        L.obj(T('Prepare the probe (', 'Sondayı hazırla (') + i + '/3): ' + T(en, tr), [14.6, 1, 38.2]);
        ix(L, 14.6, 1.0, 37.7, en, tr, () => { ok = true; A.clip(.3); if (i === 1) { A.tone(1200, .08, 'square', .06); RT.flag('gubMic', true); } }, { once: true, hold: h, r: 2.4 });
        await L.until(() => ok);
      }
      await say(L, 'parappa', 'Gubby\'s ready. Vent the bay and let him go.', 'Gubby hazır. Bölmeyi boşalt ve bırak gitsin.', 'ROOM', 3);
      L.parappa.go(12.2, 34.6, 1.4).then(() => L.parappa.hide());
      L.obj(T('Vent the bay and release the probe (outer hatch, hold)', 'Bölmeyi boşalt ve sondayı bırak (dış kapak, basılı tut)'), [17.2, 1.2, 37.5]);
      let rel = false; ix(L, 17.1, 1.2, 37.5, 'Vent and release', 'Boşalt ve bırak', () => { rel = true; }, { once: true, hold: 2, r: 2.4 });
      await L.until(() => rel);
      A.nz(2, .35, 500, 1, 0, 'lowpass'); A.door(.6);
      // outside: Gubby drifts down toward the bands
      RT.cine(L, true);
      const c = L.gub.clone(); L.root.add(c); L.gub.visible = false; c.position.set(19, 1.2, 37.5); c.rotation.z = -Math.PI / 2;
      for (let i = 0; i <= 260; i++) { const k = i / 260; c.position.set(19 + k * 130, 1.2 - k * 25, 37.5 - k * 18); c.rotation.x += .01; J.cam.position.set(18.5, 2.4, 41); J.cam.lookAt(c.position.x, c.position.y, c.position.z); await L.wait(1 / 60); }
      RT.cine(L, false); c.visible = false;
      // you stay in the bay: Gubby's telemetry comes straight up on the bay console as he falls
      RT.setPos(15.3, 37.5, -Math.PI / 2);
      J.ui.toast(T('Gubby is away. His telemetry comes up on the bay console.', 'Gubby yolda. Telemetrisi bölmedeki konsola düşüyor.'), 3);
    },
    async (L) => {
      await say(L, 'joe', 'Keep his signal in the band, Case. He drifts.', 'Sinyalini bantta tut, Case. Kayıyor.', 'COMMON', 3);
      let pos = .3, v = 0, depth = 0, heard = false, lost = false;
      const need = 600, rate = ({ easy: 26, normal: 20, hard: 16 })[J.set.diff] || 20, band = .16 * RT.tol();
      await RT.overlay((x, st) => {
        x.fillStyle = '#04100a'; x.fillRect(0, 0, 320, 240);
        RT.font(x, 10, '#9fffb0'); x.fillText('G.U.B.7 · ' + T('DEPTH', 'DERİNLİK') + ' ' + Math.floor(depth) + ' km', 8, 6);
        x.fillText(RT.f('gubMic') ? T('MIC: ON', 'MİKROFON: AÇIK') : T('MIC: OFF', 'MİKROFON: KAPALI'), 220, 6);
        x.fillStyle = '#103020'; x.fillRect(160 - band * 140, 40, band * 280, 150);
        x.strokeStyle = '#9fffb0'; x.beginPath(); for (let i = 0; i < 300; i++) { const yy = 115 + Math.sin(i * .2 + st.t * 6) * (heard ? 30 : 8) * (Math.random() * .4 + .8); i ? x.lineTo(10 + i, yy) : x.moveTo(10, yy); } x.stroke();
        const mx = 160 + pos * 140; x.fillStyle = Math.abs(pos) < band ? '#5fe08a' : '#e0262b'; x.fillRect(mx - 3, 40, 6, 150);
        x.fillStyle = '#1a2a1e'; x.fillRect(300, 40, 10, 150); x.fillStyle = '#d8a04a'; x.fillRect(300, 40, 10, 150 * Math.min(1, depth / need));
        RT.font(x, 9, '#e8e2d0'); x.fillText(T('A / D: keep the marker in the green band', 'A / D: işareti yeşil bantta tut'), 8, 224);
        if (lost) { RT.font(x, 16, '#e0262b'); x.fillText(T('SIGNAL LOST', 'SİNYAL KAYBI'), 100, 110); }
      }, (dt, st) => {
        if (lost) { st.lt = (st.lt || 0) + dt; if (st.lt > 2.2) st.end(); return; }
        v += (Math.sin(st.t * 1.4) * .5 + (Math.random() - .5) * 1.6) * dt; if (J.keys.KeyA) v -= 1.3 * dt; if (J.keys.KeyD) v += 1.3 * dt; v *= .96; pos = J.clamp(pos + v * dt, -1, 1);
        if (L.autoOn) pos = 0;
        if (Math.abs(pos) < band) depth += rate * dt; else depth = Math.max(0, depth - rate * .25 * dt);
        if (!heard && depth > 400) { heard = true; if (RT.f('gubMic')) { A.kies({ seg: 'FULL', vol: .65, filter: 'radio', label: T('G.U.B.7 microphone', 'G.U.B.7 mikrofonu') }); J.ui.say('???', T('Keis... Keis...', 'Keis... Keis...'), 3, 'TAPE'); } }
        if (depth >= need) { lost = true; A.static(1.5, .35); }
      });
      await say(L, 'mateo', 'Did everybody hear that? Under the static. Something said a word.', 'Herkes duydu mu? Parazitin altında. Bir şey bir kelime söyledi.', 'COMMON', 4);
      await say(L, 'joe', 'The audio track is corrupt. I\'m deleting it.', 'Ses kaydı bozuk. Siliyorum.', 'COMMON', 3);
      await say(L, 'case', 'Don\'t delete it, Joe.', 'Silme, Joe.', 'COMMON', 2);
      await say(L, 'joe', '...It\'s already gone. Let\'s not send Houston static and make them nervous.', '...Silindi bile. Houston\'a parazit yollayıp onları telaşlandırmayalım.', 'COMMON', 4);
      await say(L, 'forrest', 'Nobody tells Houston we heard a voice from Jupiter. On the radio it\'s just Jupiter.', 'Kimse Houston\'a Jüpiter\'den ses geldi demiyor. Telsizde sadece Jüpiter.', 'COMMON', 4);
      await say(L, 'darren', 'My camera recorded it anyway. One copy, in the black box.', 'Benim kameram yine de kaydetti. Tek kopya, kara kutuda.', 'COMMON', 3.5);
      await L.wait(1);
    }
  ]
};
})();
