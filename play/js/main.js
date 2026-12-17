'use strict';
/* Jüpiter 2011: Kara Kutu, menus, tapes (1–4: Kara Kutu, 5–8: Room Tone), checkpoints, endings, help, main loop. */
(() => {
const G = J.G, P = G.P, A = J.A, RT = J.RT, $ = J.$, T = J.tx;
const MENUS = ['main', 'tapes', 'crew', 'settings', 'controls', 'pause', 'choice', 'endscr', 'credits', 'editor', 'log', 'help'];
const showMenu = (id) => { MENUS.forEach(m => J.show(m, m === id)); };

/* ---------- the tape list: the old Kara Kutu tapes in order, with the Room Tone scenes woven into the same timeline.
   Always Case. Other crew are played only through the last recordings in their helmets. ---------- */
(function buildTapes() {
  const S = (n) => Object.assign(J.SCENES[n - 1], { rt: true, crew: 'case', quiet: n <= 5 }); if (J.S_JUP) J.S_JUP.rt = true;
  const old = {}; for (const t of J.TAPES) old[t.n] = t; for (const t of (J.LATER || [])) old[t.n] = t;
  const [T1A, T1B] = old[1].parts, [T2A, T2E, T2B] = old[2].parts, T2C = old.station.parts[0], [T3A, T3B] = old[3].parts, [T4A, T4B, T4C] = old[4].parts;
  const H = (d, h) => { d.help = h; return d; };
  const CON = (...a) => J.CONNECTOR ? J.CONNECTOR(...a) : null;
  H(T1A, 'Fırlatma gecesi. Dolabından kıyafetini al, basın odasına ve brifinge git (John B. Lang yerine Pip gelecek), kontrol odasındaki terminale kodu gir (kâğıtta: ODYSSEY9), kargoda Joe\'nun başında durduğu B-7 kasasını aç, revirde kontrol ol, sonra rampaya ve kuleye.');
  H(T1B, 'Gün 3. Joe\'nun anahtarını ranzasının üstüne as, mürettebatla konuş (sarı elmas sıradakini gösterir), gece ranzana dön. Ses gelince takip et; Keis\'ler çıkınca kabine koş (Shift).');
  H(T2A, 'Güç kesildi. Alet çantasından İngiliz anahtarını al, üç yedek sigortayı bul (mutfak, sera, depo), mühendislikteki kutuya tak. Seni hava kilidine çağıran sese inanma. Sonra köprüye.');
  H(T2E, 'Dış gövdede üç arızayı onar; oksijen çubuğuna dikkat et (koşmak ve zıplamak harcar). Bitince hava kilidine dön.');
  H(T2B, 'Odyssey 9 Europa\'ya geldi. Gözlem güvertesinden bak, köprüdeki kenetlenme konsolunda A/D/W/S ile halkayı ortadaki artıya getir ve tut.');
  H(T2C, 'Sessiz istasyonu dolaş: kamera odası, yemekhane, revir, yatakhane (sarı elmas sıradakini gösterir). Sonra kenetlenme bölmesine dön.');
  H(T4A, 'Cephaneliğe gir ve silahlan (1–3: silahlar, R: şarjör), koridoru temizle, kargoda Mateo\'yu ara, kargodaki dev Keis\'i (Asma Kilit) durdur, sonra doğu kapısından kapsüllere git.');
  H(T4C, 'Kapsül 2 ısınana kadar Pip\'i koru; yerden çıkan büyük anahtarın yüzüne ateş et. Sonra kimin bineceğine karar ver.');
  for (const [d, h] of [[T3A, 'Darren\'ın kaskındaki son kayıt. Kamera monitörlerini kontrol et, güvenlik dolabından işaret tabancasını al, Lab B\'deki buz çekirdeğini incele, sonra kamera odasına koş.'],
    [T3B, 'Joe\'nun kaskındaki son kayıt. Darren\'ı arıyorsun: kamera odasını incele, kayıtları geri sar, izini sür, Lab A\'ya git, sonra istasyon alarmını çalıştır.'],
    [T4B, 'Pip\'in kaskındaki son kayıt. Biri marş motorlarını sökmüş: üç parçayı bul, Forrest için Kapsül 1\'e tak, sonra Kapsül 2\'nin ateşlemesini başlat.']]) { d.lr = true; d.help = h; }
  if (!T4C.stages.includes(J.RELIC_PARAPPA)) T4C.stages.push(J.RELIC_PARAPPA);
  if (!T3B.stages.includes(J.JOE_REVEAL)) T3B.stages.push(J.JOE_REVEAL);
  if (J.FB_MATEO) J.FB_MATEO.help = J.FB_MATEO.help;
  const tx = (s) => Array.isArray(s) ? T(...s) : s;
  // launch night is two tapes now: the hangar (press, briefing, B-7, infirmary) and the launch (pad, tower, liftoff)
  const T1Aa = Object.assign({}, T1A, { stages: T1A.stages.slice(0, 6), cardT: [['Hangar 39-B', 'Hangar 39-B'], ['Case O. · Commander and weapons officer', 'Case O. · Komutan ve silah sorumlusu'], ['22 March 2011 · Cape Canaveral, Florida', '22 Mart 2011 · Cape Canaveral, Florida']] });
  const T1Ab = Object.assign({}, T1A, { stages: [async (L) => { const P = J.G.P; J.LV.setPos(L.medBed[0], L.medBed[1] - 2.2, Math.PI); }].concat(T1A.stages.slice(6)),
    cardT: [['Launch', 'Fırlatma'], ['Case O. · Commander', 'Case O. · Komutan'], ['23 March 2011 · 01:30 · Cape Canaveral', '23 Mart 2011 · 01:30 · Cape Canaveral']], date: '23.03.2011', clock: [1, 30],
    helpT: ['Leave the hangar, go to the pad, ride the tower elevator and walk along the access arm into the capsule.', 'Hangardan çık, rampaya git, kule asansörüne bin ve erişim kolundan kapsüle gir.'] });
  // walking transitions: a part ends at a door, the next part starts on its other side
  const EXIT = (d, text, label, pos, after) => { if (!d || d.exitAdded) return; d.exitAdded = true; d.stages.push(async (L) => {
    if (+getComputedStyle($('fade')).opacity > .5) await J.ui.fade(0, .6);
    if (after) J.ui.toast(tx(after), J.readTime(tx(after)));
    const [x, z] = pos(L); L.obj(tx(text), [x, 1.2, z]); let ok = false;
    L.interact(x, 1.2, z, () => tx(label), () => { ok = true; }, { once: true, r: 2.6 });
    await L.until(() => ok); L.obj('', null); A.door(.6); await J.ui.fade(1, .7);
  }); };
  EXIT(T1B, 'Kokpite git (koridorun batı ucu)', 'Kokpite geç', (L) => L.at(5, 5), 'Günler geçiyor. 11 Nisan sabahı Forrest herkesi kokpite çağırıyor.');
  EXIT(J.S_JUP, 'Sonda bölmesinin hava kilidine dön', 'Kıyafeti giy, dış kapağa geç', () => [14.6, 37.3], ['Gubby is gone. The next job is outside too: the relay satellite.', 'Gubby gitti. Sıradaki iş de dışarıda: röle uydusu.']);
  EXIT(S(5), 'Yuvarlak kapaktan yaşam modülüne in, kabinine git', 'Kabine in', () => [1.25, 10.6]);
  EXIT(T2A, 'Hava kilidine git (koridorun doğu ucu)', 'Hava kilidine gir', (L) => L.at(24, 6), 'Sonraki günlerde anten, röle ve işaret lambası tek tek arızalandı.');
  EXIT(T2C, 'Mürettebatla kenetlenme bölmesine dön, Odyssey\'ye geç', 'Odyssey\'ye geç', (L) => L.at(1, 9));
  // what happened between two parts, in one line (Case's log)
  const B = (d, s) => { if (d) d.bridge = s; };
  B(T1Ab, ['23 March, 01:30. Last checks done. Now the pad.', '23 Mart, 01:30. Son kontroller bitti. Şimdi rampa.']);
  B(S(2), '23 Mart, 03:15. Kuleyi geçtik, yükseliyoruz.');
  B(J.P_RAD, ['26 March, 06:40. Seventy-two hours after launch, an alarm wakes the whole ship.', '26 Mart, 06:40. Kalkıştan yetmiş iki saat sonra bir alarm bütün gemiyi uyandırıyor.']);
  B(T1B, '26 Mart akşamı. Üç gündür kimse doğru dürüst uyumadı.');
  B(J.S_JUP, '11 Nisan. Jüpiter yörüngesinde on altıncı günümüz.');
  B(J.P_JPL7, ['3 May. Through the airlock and along the hull to the bow.', '3 Mayıs. Hava kilidinden çıkıp gövde boyunca buruna.']);
  B(S(4), '12 Mayıs. Darren\'ın kamerası için dışarı çıkıyorum.');
  B(S(5), '31 Temmuz. Dünya\'ya aylık mesaj paketi bugün gidiyor.');
  B(T2A, '14 Ağustos gecesi. Joe\'nun ranzasındaki anahtarlar yediye çıktı.');
  B(T2E, '24 Ağustos. Üç gündür Dünya\'dan ses yok, dışarı çıkıp bakacağım.');
  B(S(6), '28 Ağustos. Europa\'dan önce Callisto\'ya iniyoruz, Mateo\'yla ben.');
  B(J.P_CAVE, ['The figure went into a cleft on the crater rim. Mateo wants to follow it. We have forty minutes of oxygen.', 'Figür krater kenarındaki bir yarığa girdi. Mateo peşinden gitmek istiyor. Kırk dakikalık oksijenimiz var.']);
  B(T2B, 'Callisto\'dan döndük. Sıradaki durak Europa İstasyonu.');
  B(T2C, '21:47. Kenetlendik, istasyonun kapısı açık.');
  B(J.P_DRILL, ['29 August, 02:50. Joe wakes me: there\'s a signal from drill site 7, down on the ice. We take the lander.', '29 Ağustos, 02:50. Joe beni uyandırıyor: aşağıda, buzun üstündeki sondaj sahası 7\'den sinyal var. İniş aracını alıyoruz.']);
  B(S(7), ['07:11. Back from the drill site. Nobody slept. Darren has just come off watch.', '07:11. Sondaj sahasından döndük. Kimse uyumadı. Darren nöbetten yeni geldi.']);
  B(S(8), '07:21. Darren laboratuvarda, biz kamera odasından izliyoruz.');
  B(T4A, '07:29:58. Cephaneliğin önündeyim.');
  B(T4C, '07:31. Kapsül hangarına ulaştım.');
  B(S(11), '07:31:40. Kapsül 2\'deyim. Pip kapının öbür tarafında.');
  B(J.P_HOUSTON, ['Houston, 29 August, 08:04 UTC. Everything from Jupiter reaches us thirty-five minutes late.', 'Houston, 29 Ağustos, 08:04 UTC. Jüpiter\'den gelen her şey bize otuz beş dakika geç ulaşıyor.']);
  B(J.P_DRIFT, ['Pod 2. The station is getting smaller in the window.', 'Kapsül 2. İstasyon pencerede küçülüyor.']);
  B(J.P_PACIFIC, ['The Pacific, April 2016. A salvage ship, four thousand metres of water.', 'Pasifik, Nisan 2016. Bir kurtarma gemisi, dört bin metre su.']);
  B(S(12), '2016. Houston.');
  const TUN = (a, b, en, tr, date, clock, mid) => CON(a, b, [en, tr], { date, clock, mid });
  // twenty-four tapes. 1–12 are shared; after Callisto the story splits: 13–16 the Jupiter route, 17–24 the Europa station route (lore: Atlas V 451 · 23 Mar 03:14 · 72 h · five months at Jupiter · 28 Aug Callisto ·
  // 29 Aug 07:11–07:30:39 · JPL-7 23:47:12 UTC · rescue lost 30 Aug · Pacific, April 2016)
  J.TAPES = [
    { n: 1, title: 'Hangar 39-B', date: '22.03.2011', place: 'Cape Canaveral', parts: [T1Aa, J.P_LANG] },
    { n: 2, title: 'Fırlatma', date: '23.03.2011', place: 'Cape Canaveral', parts: [T1Ab, S(2)] },
    { n: 3, title: '72 Saat', date: '26.03.2011', place: 'Odyssey 9 · Jüpiter yörüngesi', parts: [J.P_RAD, T1B, TUN('jupiter', 'Odyssey 9 · kabinlerden kokpite tünel', 'The tunnel from the cabins to the cockpit.', 'Kabinlerden kokpite giden tünel.', '11.04.2011', [13, 58, 0])] },
    { n: 4, title: 'Jüpiter', date: '11.04 – 03.05.2011', place: 'Jüpiter yörüngesi', parts: [J.S_JUP, J.P_JPL7] },
    { n: 5, title: 'Io', date: '09.05.2011', place: 'Odyssey 9 · Io yakın geçişi', parts: [J.P_IO, J.P_FRAMES] },
    { n: 6, title: 'Yörüngede', date: '12.05 – 31.07.2011', place: 'Jüpiter yörüngesi', parts: [S(4), S(5), TUN('jupiter', 'Odyssey 9 · kokpitten kabinlere tünel', 'The tunnel from the cockpit to the cabins.', 'Kokpitten kabinlere giden tünel.', '31.07.2011', [23, 58, 0])] },
    { n: 7, title: 'Kırmızı Leke', date: '03.08.2011', place: 'Odyssey 9 · Büyük Kırmızı Leke', parts: [J.P_SPOT, J.P_DIVE] },
    { n: 8, title: 'Ganymede', date: '07.08.2011', place: 'Ganymede yüzeyi', parts: [J.P_GANY, J.P_DECON] },
    { n: 9, title: 'Gece Nöbeti', date: '11.08.2011 · 03:10', place: 'Odyssey 9 · gece', parts: [J.P_NIGHT, J.P_BREAKFAST] },
    { n: 10, title: 'Ağustos', date: '14–24.08.2011', place: 'Odyssey 9 · Jüpiter yörüngesi', parts: [T2A, T2E] },
    { n: 11, title: 'Aerofren', date: '26.08.2011', place: 'Jüpiter\'in üst atmosferi', parts: [J.P_AERO, J.P_LIGHTS] },
    { n: 12, title: 'Callisto', date: '28.08.2011', place: 'Callisto · Valhalla', parts: [S(6), J.P_CAVE] },
    { n: 13, route: 'J', title: 'Jüpiter\'e Dönüş', date: '28.08.2011', place: 'Odyssey 9 · Jüpiter atmosferi', parts: [J.P_JPREP, J.P_DESC] },
    { n: 14, route: 'J', title: 'Bulutların Altında', date: '28–29.08.2011', place: 'Jüpiter · bulutların altındaki gövde', parts: [J.P_DECK, J.P_HULL] },
    { n: 15, route: 'J', title: 'Anahtar Odası', date: '29.08.2011', place: 'Jüpiter · gövdenin içi', parts: [J.P_CORE, J.P_ASCENT] },
    { n: 16, route: 'J', title: 'Son Karar', date: '29.08.2011 · 07:10', place: 'Europa İstasyonu', parts: [J.P_JST, J.P_JFIN] },
    { n: 17, route: 'S', title: 'Europa İstasyonu', date: '28.08.2011', place: 'Europa yörüngesi', parts: [T2B, TUN('europa', 'Kenetlenme tüneli · Odyssey 9 → Europa İstasyonu', 'We opened the hatch. Nobody on the other side. Who knocked?', 'Kapağı açtık. Öbür tarafta kimse yok. Kapıya kim vurdu?', '28.08.2011', [21, 52, 0], () => A.knock && A.knock(.3, .6)), T2C, TUN('europa', 'Kenetlenme tüneli · istasyondan Odyssey 9\'a', 'The crew went on ahead. Darren stayed on watch in the camera room.', 'Mürettebat önden gitti. Darren kamera odasında nöbette kaldı.', '28.08.2011', [22, 42, 0])] },
    { n: 18, route: 'S', title: 'Sondaj Sahası 7', date: '29.08.2011 · 02:50', place: 'Europa yüzeyi', parts: [J.P_DRILL, J.P_LANDER] },
    { n: 19, route: 'S', title: '29 Ağustos, 07:11', date: '29.08.2011 · 07:11–07:29', place: 'Odyssey 9 · Europa İstasyonu', parts: [S(7), S(8), T3A, TUN('europa', 'Kenetlenme tüneli · Odyssey 9 → istasyon', 'Darren\'s helmet is in my hands. Shouting on the radio.', 'Darren\'ın kaskı elimde. Telsizden bağırışlar geliyor.', '29.08.2011', [7, 29, 40], () => A.jingle && A.jingle(.4, .5))] },
    { n: 20, route: 'S', title: '07:30', date: '29.08.2011 · 07:30', place: 'Europa İstasyonu · cephanelik', parts: [T4A, J.FB_MATEO, T3B].filter(Boolean) },
    { n: 21, route: 'S', title: 'Kapsül 2', date: '29.08.2011 · 07:31', place: 'Europa İstasyonu · kapsül hangarı', parts: [T4C, T4B, S(11)] },
    { n: 22, route: 'S', title: 'Sonrası', date: '29.08.2011 → 13.01.2012', place: 'Houston · Kapsül 2', parts: [J.P_HOUSTON, J.P_DRIFT] },
    { n: 23, route: 'S', title: 'Karantina', date: '02.2012', place: 'Houston · karantina koğuşu', parts: [J.P_QUAR, J.P_PRESS, J.P_QUARN, J.P_PRESSN] },
    { n: 24, route: 'S', title: '2016', date: '04.2016', place: 'Pasifik → Houston', parts: [J.P_PACIFIC, S(12)] }
  ];
  // saves from the fourteen-tape cut: move progress to the new tape numbers
  if (!(J.save.tv >= 20)) {   // only saves older than the 20-tape cut (this used to rerun on every load)
    const M = { 1: 1, 2: 2, 3: 3, 4: 4, 5: 6, 6: 10, 7: 12, 8: 13, 9: 14, 10: 15, 11: 16, 12: 17, 13: 18, 14: 20 };
    const re = (o) => { const n = {}; for (const k in o || {}) n[M[k] || k] = o[k]; return n; };
    if (J.save.unlocked > 1 || Object.keys(J.save.done || {}).length) {
      J.save.done = re(J.save.done); J.save.gold = re(J.save.gold); J.save.reach = re(J.save.reach);
      J.save.unlocked = M[Math.min(14, J.save.unlocked)] || J.save.unlocked; J.save.last = M[J.save.last] || J.save.last;
      if (J.save.cp && M[J.save.cp.tape]) J.save.cp.tape = M[J.save.cp.tape];
    }
    J.save.tv = 20; J.saveNow();
  }
  // saves from the 20/24-tape cut: the station tapes move from 13–20 to 17–24; the 2027 tapes (21–24) are gone
  if (J.save.tv === 20) {
    const M2 = (n) => { n = +n; return n >= 13 && n <= 20 ? n + 4 : n >= 21 ? 0 : n; };
    const re = (o) => { const r = {}; for (const k in o || {}) { const m = M2(k); if (m) r[m] = o[k]; } return r; };
    J.save.done = re(J.save.done); J.save.gold = re(J.save.gold); J.save.reach = re(J.save.reach);
    if (J.save.unlocked > 12) J.save.unlocked = Math.min(24, J.save.unlocked >= 21 ? 24 : J.save.unlocked + 4);
    J.save.last = M2(J.save.last) || 1;
    if (J.save.cp) { const m = M2(J.save.cp.tape); if (m) J.save.cp.tape = m; else J.save.cp = null; }
    for (const k of Object.keys(J.save.flags || {})) if (/^dead_|^jDeep$|^jAnswer$|^jFinal$|^ending2$|^jKey$/.test(k)) delete J.save.flags[k];
    J.save.tv = 24; J.saveNow();
  }
})();const NT = () => J.TAPES.length;
const vis = (tape, pi) => tape.parts.slice(0, pi).filter(p => !p.connector).length;
const partCard = (tape, def, pi) => def.connector ? null : def.cardT ? ['KASET ' + tape.n + ' · BÖLÜM ' + (vis(tape, pi) + 1), T(...def.cardT[0]), T(...def.cardT[1]), T(...def.cardT[2])] : def.rt && def.title ? ['KASET ' + tape.n + ' · BÖLÜM ' + (vis(tape, pi) + 1), T(...def.title), 'Case O. · ' + T(...def.place), def.date]
  : def.lr ? ['SON KAYIT · ' + J.CREW[def.crew].name, def.card[1], 'Kaskının kamerası', def.card[3]]
  : ['KASET ' + tape.n + ' · BÖLÜM ' + (vis(tape, pi) + 1), def.card[1], def.card[2], def.card[3]];
/* ---------- menu scene (space, Jupiter, the ship) ---------- */
const MR = new THREE.Group();
let menuShip, menuJup, crewModel = null, crewSel = 'mateo';
(function buildMenuScene() {
  MR.add(J.makeStars(1600, 700));
  menuJup = J.makeJupiter(170); menuJup.position.set(-120, -60, -460); MR.add(menuJup);
  const eu = J.makeEuropa(14); eu.position.set(90, 40, -300); MR.add(eu);
  menuShip = J.makeShip(); menuShip.position.set(9, -3, -34); menuShip.rotation.set(.55, -.95, .2); MR.add(menuShip);
})();
const setLook = () => { J.wide = true; document.body.classList.remove('rt'); J.resize(); J.post.uMove.value = J.set.calm ? 0 : 1; };
G.toMenu = (panel = 'main') => {
  G.run = (G.run || 0) + 1;
  if (G.L) { G.L.destroy(); G.L = null; }
  G.mode = 'menu'; G.paused = true; A.hush(); J.wantLock = false; J.unlock(); G.camMode = null;
  setLook(); J.post.uMove.value = 0;
  J.scene.fog = null; J.scene.add(MR); MR.visible = true;
  J.hemi.color.set(0x9098a8); J.hemi.groundColor.set(0x202020); J.hemi.intensity = .5;
  J.sun.intensity = 1.1; J.sun.color.set(0xfff0dd); J.sun.position.set(60, 30, 40);
  J.flash.intensity = 0; J.pool.forEach(l => l.intensity = 0); J.fLight.intensity = 0;
  J.post.uTint.value.set(1, 1, 1); J.post.uRed.value = 0; J.post.uGl.value = 0; RT.playback(false);
  J.cam.position.set(0, 0, 0); J.cam.rotation.set(0, 0, 0);
  J.vmRoot.visible = false; $('hud').classList.add('hide'); $('sub').innerHTML = ''; J.ui.subs = [];
  ['hidev', 'crt', 'vf', 'title'].forEach(id => J.show(id, false)); $('fade').style.opacity = 0; $('keyrain').innerHTML = ''; G.clearFear();
  if (A.on) A.setAmb('menu');
  refreshMain();
  showMenu(panel);
  if (panel === 'crew') openCrew();
  if (panel === 'tapes') drawTapes();
};
function refreshMain() {
  const cp = J.save.cp, tape = cp && J.TAPES[cp.tape - 1];
  $('bPlay').textContent = tape ? 'Devam et · Kaset ' + cp.tape + ' · ' + tape.title : J.save.unlocked > 1 ? 'Devam et · Kaset ' + Math.min(NT(), J.save.unlocked) : 'Başla · Kaset 1';
  $('bListen').classList.add('hide');
}
function menuTick(dt) {
  menuShip.rotation.y += dt * .03; menuShip.position.y = -3 + Math.sin(J.T * .4) * .4;
  menuJup.rotation.y += dt * .01;
  if (crewModel) { crewModel.root.rotation.y += dt * .6; J.animHuman(crewModel, dt, 0, 'idle'); J.cam.position.set(0, 1.05, 3.2); J.cam.lookAt(0, .95, 0); }
  else { J.cam.position.set(Math.sin(J.T * .05) * 1.5, 0, 0); J.cam.lookAt(4, -1, -34); }
}

/* ---------- tapes list with chapter select ---------- */
function drawTapes() {
  const list = $('tapeList'); list.innerHTML = '';
  const reach = J.save.reach || {};
  J.TAPES.forEach((t) => {
    const lock = t.n > J.save.unlocked;
    const card = document.createElement('div'); card.className = 'tape' + (lock ? ' lock' : '') + (t.rt ? ' rtt' : '');
    const b = document.createElement('button'); b.className = 'tapeMain'; b.disabled = lock;
    const lab = document.createElement('div'); lab.className = 'lab'; lab.textContent = 'KASET ' + t.n + ' · ' + t.title;
    const crews = t.parts.map(p => J.CREW[p.crew].short).filter((v, i, a) => a.indexOf(v) === i).join(' → ');
    const sm = document.createElement('small'); sm.textContent = lock ? 'Kurtarılmadı' : crews + ' · ' + t.date; lab.appendChild(sm);
    const reels = document.createElement('div'); reels.className = 'reels'; reels.innerHTML = '<i></i><i></i>';
    const stt = document.createElement('div'); stt.className = 'st'; stt.textContent = lock ? '— — —' : t.place + (t.route ? (t.route === 'J' ? ' · Jüpiter yolu' : ' · Europa yolu') : '') + (J.save.done[t.n] ? ' · izlendi' : '');
    const g = document.createElement('div'); g.className = 'g'; g.textContent = J.save.gold[t.n] ? '◆ altın anahtar bulundu' : (lock ? '' : '◇ altın anahtar: ?');
    b.append(lab, reels, stt, g);
    b.onclick = () => startFromMenu(t.n, 0);
    card.appendChild(b);
    if (!lock) {
      const row = document.createElement('div'); row.className = 'chaps';
      const maxP = J.save.done[t.n] ? t.parts.length - 1 : (reach[t.n] || 0);
      t.parts.forEach((p, pi) => {
        if (p.connector) return;
        const cb = document.createElement('button'); cb.className = 'chap';
        const c = partCard(t, p, pi);
        cb.textContent = 'Bölüm ' + (vis(t, pi) + 1) + (c ? ' · ' + c[1] : '') + ' · ' + J.CREW[p.crew].short;
        cb.disabled = pi > maxP; if (pi > maxP) cb.title = 'Önceki bölümü oynayınca açılır';
        cb.onclick = () => startFromMenu(t.n, pi);
        row.appendChild(cb);
      });
      card.appendChild(row);
    }
    list.appendChild(card);
  });
}
/* ---------- crew + costumes ---------- */
function openCrew() {
  const l = $('crewList'); l.innerHTML = '';
  J.CREW_ORDER.forEach(id => { const b = document.createElement('button'); b.textContent = J.CREW[id].name; b.className = id === crewSel ? 'on' : ''; b.onclick = () => { crewSel = id; openCrew(); }; l.appendChild(b); });
  const cr = J.CREW[crewSel];
  $('crName').textContent = cr.name; $('crRole').textContent = cr.role; $('crBio').textContent = cr.bio;
  const cl = $('cosList'); cl.innerHTML = '';
  const cur = J.cosOf(crewSel);
  J.COS.forEach(c => {
    const ok = J.cosUnlocked(c);
    const b = document.createElement('button'); b.className = c.id === cur.id ? 'on' : ''; b.disabled = !ok;
    const sw = document.createElement('i'); sw.style.background = '#' + new THREE.Color(c.suit).getHexString(); b.append(sw, document.createTextNode(ok ? c.name : c.name + ' (kilitli)'));
    b.title = c.note || '';
    b.onclick = () => { J.save.cos[crewSel] = c.id; J.saveNow(); openCrew(); };
    cl.appendChild(b);
  });
  const locked = J.COS.filter(c => !J.cosUnlocked(c)).map(c => c.name + ': ' + c.note);
  $('cosNote').textContent = locked.join(' · ') + (locked.length ? '' : 'Tüm kostümler açık.') + ' Altın anahtar: ' + Object.keys(J.save.gold).length + '/' + (J.GOLD_TOTAL || 8);
  if (crewModel) MR.remove(crewModel.root);
  crewModel = J.makeHuman(crewSel, { helmet: false });
  crewModel.root.position.set(0, 0, 0); MR.add(crewModel.root);
}
function closeCrew() { if (crewModel) { MR.remove(crewModel.root); crewModel = null; } }

/* ---------- settings ---------- */
const SET = [['sRes', 'res', 'n'], ['sSens', 'sens', 'n'], ['sVol', 'vol', 'n'], ['sFov', 'fov', 'n'], ['sJit', 'jit', 'n'], ['sDit', 'dit', 'n'], ['sBri', 'bri', 'n'], ['sCct', 'cctv', 'n'],
  ['sLang', 'lang', 's'], ['sTxt', 'textSpd', 'n'], ['sDiff', 'diff', 's'], ['sSubs', 'subs', 'n'], ['sScope', 'scope', 'n'], ['sCalm', 'calm', 'n'], ['sHold', 'holdToggle', 'n'], ['sMark', 'marker', 'n']];
function bindSettings() {
  if (![200, 270, 360, 480].includes(+J.set.res)) J.set.res = 270;
  if (![0.85, 1.2, 1.6, 2.2].includes(+J.set.textSpd)) J.set.textSpd = 1.2;
  for (const [id, k] of SET) $(id).value = String(J.set[k]);
  const apply = () => {
    for (const [id, k, ty] of SET) J.set[k] = ty === 's' ? $(id).value : +$(id).value;
    J.saveSet(); J.resize(); A.vol(J.set.vol); J.ui.drawSubs();
    if (J.i18nReset) { J.i18nReset(); J.i18nApply(); }
    if (G.mode === 'game' && G.L && !(G.L.def && G.L.def.rt)) J.post.uMove.value = J.set.calm ? 0 : 1;
    $('diffNote').textContent = ({ easy: 'Kolay: ipuçları erken gelir, toleranslar geniştir, Keis\'ler yavaştır ve az duyar.', normal: 'Normal: tasarlanan denge.', hard: 'Zor: ipuçları geç gelir, toleranslar dardır, Keis\'ler hızlıdır ve çok duyar.' })[J.set.diff];
  };
  SET.forEach(([id]) => $(id).addEventListener('input', apply));
  apply();
}
bindSettings();
let settingsBack = 'main';

/* ---------- the Keis recording: built in (local copy) or the player's file (kept in this browser, IndexedDB) ---------- */
const idb = (mode, fn) => new Promise((res, rej) => {
  try {
    const rq = indexedDB.open('j2011', 1);
    rq.onupgradeneeded = () => rq.result.createObjectStore('files');
    rq.onsuccess = () => { const tx = rq.result.transaction('files', mode), st = tx.objectStore('files'), r = fn(st); tx.oncomplete = () => res(r && r.result); tx.onerror = () => rej(tx.error); };
    rq.onerror = () => rej(rq.error);
  } catch (e) { rej(e); }
});
// the Keis sound is the recording built into the local and desktop builds (audio/kies_audio.js); there is no upload any more

/* ---------- help: H ---------- */
const HELP_OLD = {
  1: 'Kaset 1 (Mateo): fırlatma hazırlığı ve yolculuğun ilk günleri. Görev yazısını izle; sarı elmas gideceğin yeri gösterir. Daire içindeki E olan her şeyle etkileşebilirsin.',
  2: 'Kaset 2 (Joe): güç kesintisi, dış gövde yürüyüşü, kenetlenme ve istasyon. Oksijen çubuğuna dikkat et; koşmak ve zıplamak oksijen harcar. Kenetlenmede A/D/W/S ile halkayı ortaya getir.',
  3: 'Kaset 3 (Darren, Joe): kamera odası. Kamera görüntülerinde A/D ile kamera değiştir, E ile seç. Keis\'ler sesi duyar: koşma, dolaplara (E) saklan.',
  4: 'Kaset 4 (Case, Pip): cephanelik ve kaçış kapsülleri. Silahlar 1–3 tuşlarında, R şarjör. Büyük Keis ışıktan kaçar: F ile feneri tut ya da işaret fişeği at.'
};
const HELP_RT = {
  0: 'Fırlatma gecesi hangardasın. Dolabında kıyafetini giy ve doğu duvarındaki uçuş listesine bak (sarı elmas yolu gösterir). Altıncı isim, ordudan John B. Lang, hâlâ gelmedi. Sonra mürettebatla mekiğe yürü.',
  1: 'Kalkıştan önce koltuğa bağlısın. Yer kontrol ALTI ses duyuyor ama gemide beş kişi var. Her mürettebata bakıp E ile yokla, kayıt cihazını geri dinle, ORTAK ve YAKIN tuşlarını dene. Sahte ses yanan TEST RETURN tuşundan geliyor: kapat.',
  2: 'Yükseliş. Dolaplardan biri güç çekiyor: sol konsoldaki iki etiketten birini seç (denetime işaretle / özelden sor). Yörüngede kemerini çöz (aşağı bak) ve kalemi yakala.',
  3: 'Kahvaltı. Kayıt cihazını MASA ya da PENCERE klipsine tak, ikisini de dinle, KAYIT ve KAYDI TUT. Bu kayıt en sonda geri gelecek.',
  4: 'Servis rayı. Kapaktan çık, tırabzanı izleyip laboratuvar penceresindeki kameraya git, E ile içinden bak. Fare ya da WASD ile iki kırmızı kareyi köşeye ve karta hizala. Sonra vizörünü cama daya ve kapağa dön.',
  5: 'Joe\'nun mesajı 12 saniye, Dünya\'ya giden zarf 8 saniye alıyor. Mutfak telsizine git; iki versiyon kendiliğinden çalar, sonra birini seç. Ardından kokpitte Mateo\'nun yanına otur.',
  6: 'Callisto. Cihazdaki iki düğmeye bas: önce BEARING, sonra RETURN. Mateo kanadı çevirirken izle. Sonra direk kamerasından bak: kamera kendi eğilir, sen E / Boşluk / tık ile iki kez yakınlaştır. En sonda merdivenden geri bin.',
  7: 'Dört beyaz bardağı sol duvardaki rafa tak. Dolapta kaşık vurunca dolabı aç, kaşığı masaya koy, kapat. Tekrar vurunca mutfak telsizinde YAKIN düğmesine bas. Keis gelince: feneri kapat (F; ışığı görür), mutfak telsizinin sağdaki GALLEY/COCKPIT tuşuna bak ve E ya da tıkla KOKPİT seç. Keis sesi duyar: kıpırdama, kokpite geçmesini bekle, sonra T\'deki kamera odası kapısına git. Yakalanmak üzereysen dolaba saklan (E).',
  8: 'İki Darren var. Laboratuvar penceresine gidip kareyi tut, yeni bir hareket iste. Gerçeği yapar, sahtesi eski vuruşu tekrarlar. Sonra geçiş yolunu seç.',
  9: 'Kapsül kolu: A/D ile ufku düz tut ya da salma kolunu çek. Mutfakta: tabureyi çek, lombozdan Mateo\'ya bak, kapağı kaldır, beyaz fişi al.',
  10: 'Tünelin sonundaki kapsül kapağına sürün. Telsizdeki seslerin hepsi gerçek değil; burada hiçbir şey seni öldüremez. 1/2: ORTAK/YAKIN, L: kayıt.',
  11: 'Koltuğu çevir, iki pimi oturt, kayıştaki eşyayı yokla. Sonra paneldeki iki düğmeden birinde E\'yi basılı tut: BEARING kurtarıcılara iz bırakır, RETURN direkteki sese cevap verir. Tek gönderim hakkın var.',
  12: 'Nick\'i dinle, kapıyı sabitle, sandalyeyi düzelt ve Joe\'nun annesine mesajını çal.'
};
function toggleHelp(on) {
  if (G.mode !== 'game') return; const open = on === undefined ? $('help').classList.contains('hide') : on;
  if (open) {
    const o = $('obj').textContent, def = G.L && G.L.def;
    $('hNow').textContent = o ? '▸ ' + o : '▸ Şu an yapacak bir şey yok: dinle, sahne oynuyor.';
    $('hWhy').textContent = def ? (def.helpT ? T(...def.helpT) : (def.help || HELP_RT[def.n] || '')) : '';
    G.paused = true; J.unlock(); showMenu('help');
  } else { showMenu(null); G.paused = false; prepLock(); }
}

/* ---------- buttons ---------- */
const prepLock = () => { J.wantLock = true; J.lock(); };
const click = (id, fn) => $(id).addEventListener('click', () => { A.init(); if (A.deck) A.deck(); fn(); });
click('bPlay', () => { const cp = J.save.cp; if (cp && J.TAPES[cp.tape - 1]) { prepLock(); closeCrew(); J.startTape(cp.tape, cp.part, cp.stage, cp); } else startFromMenu(Math.min(NT(), J.save.unlocked)); });
click('bTapes', () => { drawTapes(); showMenu('tapes'); });
click('bCrew', () => { showMenu('crew'); openCrew(); });
click('bListen', listenAgain);
click('bSet', () => { settingsBack = 'main'; showMenu('settings'); });
click('bKeys', () => showMenu('controls'));
document.querySelectorAll('.back').forEach(b => b.addEventListener('click', () => { closeCrew(); if (settingsBack === 'pause' && !$('settings').classList.contains('hide')) { settingsBack = 'main'; showMenu('pause'); return; } showMenu('main'); refreshMain(); }));
click('pRes', () => resume());
click('pCk', () => { showMenu(null); prepLock(); G.restart(); });
click('pSet', () => { settingsBack = 'pause'; showMenu('settings'); });
click('pQuit', () => G.toMenu('tapes'));
click('hOk', () => toggleHelp(false));
async function listenAgain() {
  const take = (J.save.flags && J.save.flags.played) || RT.f('breakfast');
  await J.renderTakes(); if (!J.takes) return;
  $('bListen').disabled = true;
  A.playBuf(J.takes[take], { vol: .9, dry: true, onend: () => { $('bListen').disabled = false; } });
}
function pause() {
  if (G.mode !== 'game' || G.paused || G.camMode || G.termKey || P.dead || !$('choice').classList.contains('hide') || !$('editor').classList.contains('hide') || !$('log').classList.contains('hide') || !$('help').classList.contains('hide')) return;
  G.paused = true; showMenu('pause'); $('hud').classList.add('hide');
  if (A.ctx) A.ctx.suspend(); A.hush();
}
function resume() {
  showMenu(null); $('hud').classList.remove('hide'); prepLock(); G.paused = false;
  if (A.ctx) A.ctx.resume();
}
const choose0 = G.choose; G.choose = (t, o) => { G.quietUnlock = performance.now() + 600; return choose0(t, o).then(v => { G.quietUnlock = performance.now() + 600; return v; }); };
J.onUnlock = () => { if (performance.now() < (G.quietUnlock || 0) || !$('help').classList.contains('hide')) return; if (G.mode === 'game' && !G.paused && !J.lockFailed && !G.camMode) pause(); };
J.onKey = (e) => {
  if (G.termKey) { G.termKey(e); return; }
  if (G.mode === 'game' && G.L && G.L.onKey && G.L.onKey(e)) return;
  if (e.code === 'KeyH' && G.mode === 'game' && !G.camMode && $('pause').classList.contains('hide')) { toggleHelp(); return; }
  if (e.code === 'Enter' && G.mode === 'game' && !G.paused && !G.camMode && G.canSkip()) { G.skip(); return; }
  if (e.code === 'Escape' || e.code === 'KeyP') {
    if (G.camMode) return;
    if (!$('credits').classList.contains('hide')) { endCredits(); return; }
    if (G.mode === 'game') { if (G.paused && !$('pause').classList.contains('hide')) resume(); else pause(); }
  }
};

/* ---------- skip button: shown while a line is on screen or a scene plays ---------- */
$('skip').addEventListener('click', (e) => { e.stopPropagation(); G.skip(); $('skip').blur(); });
$('skip').addEventListener('pointerdown', (e) => e.stopPropagation());
// a click (or, during a scene, a tap) on the picture makes the line being spoken type out fast; with a weapon in hand a click still fires
addEventListener('pointerdown', (e) => {
  if (G.mode !== 'game' || G.paused || e.button !== 0 || !G.L) return;
  if (e.target.closest && e.target.closest('button, .menu:not(.hide), #tcl.c-play *, input, select')) return;
  if (e.pointerType === 'touch' && !G.L.cine) return;   // taps in play are read by the touch controls
  if (!G.L.cine && ((J.WPN && J.WPN[P.cur]) || $('prompt').textContent)) return;
  G.talkFast();
}, true);
setInterval(() => {
  const L = G.L, can = G.canSkip(), cine = !!(L && L.cine && G.mode === 'game');
  J.show('skip', can && !G.ff);
  const t = cine ? T('Skip scene', 'Sahneyi atla') : T('Skip', 'Atla'); if ($('skipT').textContent !== t) $('skipT').textContent = t;
  document.body.classList.toggle('cine', cine);
}, 120);

/* ---------- tape flow (a tape = several parts, each part its own map) ---------- */
function startFromMenu(n, part = 0) { A.init(); prepLock(); closeCrew(); J.startTape(n, part, 0, null); }
J.startTape = async (n, part = 0, stage = 0, cp = null) => {
  const tape = J.TAPES[n - 1]; if (!tape) return;
  const myRun = G.run = (G.run || 0) + 1;
  G.quietUnlock = performance.now() + 2500;   // a late pointer-unlock from the previous screen must not open the pause menu
  showMenu(null);
  G.mode = 'game'; G.tape = n; J.save.last = n;
  if (tape.route) { J.save.flags.route = tape.route; if (tape.route === 'J' && n === 13 && part === 0 && !cp) for (const k of Object.keys(J.save.flags)) if (/^dead_|^jDeep$|^jAnswer$|^jFinal$|^ending2$|^jKey$/.test(k)) delete J.save.flags[k]; }
  J.saveNow();
  MR.visible = false; J.scene.remove(MR);
  for (let pi = part; pi < tape.parts.length; pi++) {
    const def = tape.parts[pi], first = pi === part, st0 = first ? stage : 0, cpx = first ? cp : null;
    if (def.skipIf && def.skipIf()) continue;
    G.paused = true; P.dead = false; A.hush(); G.camMode = null;
    $('fade').style.opacity = 1;
    if (G.L) { G.L.destroy(); G.L = null; }
    G.part = pi;
    J.save.reach = J.save.reach || {}; if ((J.save.reach[n] || 0) < pi) { J.save.reach[n] = pi; J.saveNow(); }
    G.resetPlayer(def.crew);
    setLook();
    J.post.uGl.value = 0; J.post.uRed.value = 0; J.post.uRoll.value = 0; $('dmg').style.opacity = 0; $('keyrain').innerHTML = '';
    ['hidev', 'crt', 'vf', 'title', 'play'].forEach(id => J.show(id, false)); G.clearFear();
    J.ui.subs = []; J.ui.drawSubs(); J.ui.obj(''); J.ui.toast('', 0); $('prompt').textContent = '';
    const L = G.L = new J.Level(def, st0, cpx ? cpx.flags : {});
    L.tape = tape; L.part = pi;
    def.build(L);
    if (L.autoCols && !def.noAutoCol) L.autoCols();
    L.finalizeNav();
    if (J.settleProps) J.settleProps(L);
    if (cpx) { G.restore(cpx.p); if (def.resume) def.resume(L, st0); }
    else { G.equip(null); if (def.setup) def.setup(L); if (st0 > 0 && def.resume) def.resume(L, st0); }
    if (!P.cur && P.weapons.length) G.equip(P.weapons[P.weapons.length - 1]); else if (!P.cur) G.equip(null);
    if (def.rt || def === J.HANGAR) { RT.hands(null); if (cpx && def.n === 10) RT.hands('plug'); }
    $('camName').textContent = 'CAM-' + String(n).padStart(2, '0') + ' · ' + J.CREW[def.crew].name;

    $('hud').classList.remove('hide'); $('hud').style.opacity = 1; J.vmRoot.visible = true;
    if (A.on) A.setAmb(def.amb === undefined ? 'ship' : def.amb);
    G.t0 = J.T;
    G.paused = false;
    J.cam.position.set(P.x, P.y + (P.eye || 1.6), P.z);
    J.ui.fade(0, 1.2);
    J.ui.toast('');
    const card = partCard(tape, def, pi);
    if (!cpx && st0 === 0 && card) await J.ui.card(...card, J.auto ? .2 : 3.2);
    if (!cpx && st0 === 0 && def.bridge) { const br = Array.isArray(def.bridge) ? T(...def.bridge) : def.bridge; J.ui.toast(br, J.readTime(br)); }
    if (!J.auto && !cpx && st0 === 0 && !def.connector) { const key = n + '.' + pi; if (!J.save.seenHelp[key]) { J.save.seenHelp[key] = 1; J.saveNow(); setTimeout(() => { if (G.run === myRun && G.mode === 'game' && !G.paused && G.L === L) toggleHelp(true); }, 300); } }
    for (let i = st0; i < def.stages.length; i++) {
      if (G.run !== myRun || L.dead) return;
      L.stage = i;
      G.cp = { tape: n, part: pi, stage: i, p: i === st0 && cpx ? cpx.p : G.snapshot(), flags: Object.assign({}, L.flags) };
      if (i === st0 && cpx) { P.x = cpx.p.x; P.z = cpx.p.z; P.y = cpx.p.y; P.yaw = cpx.p.yaw; }
      J.save.cp = G.cp; J.saveNow();
      G.log && G.log('stage', n, pi, i);
      await def.stages[i](L);
    }
    if (G.run !== myRun || L.dead) return;
    G.lastL = L;
    if (pi < tape.parts.length - 1) await J.ui.fade(1, 1);
  }
  if (G.run !== myRun) return;
  tapeDone(n, G.lastL || G.L);
};
G.restart = () => { if (!G.cp) return; J.startTape(G.cp.tape || G.tape, G.cp.part || 0, G.cp.stage, G.cp); };
async function tapeDone(n, L) {
  G.paused = true; J.unlock(); J.wantLock = false; A.hush();
  const route = (J.save.flags && J.save.flags.route) || 'S';
  const nextN = (() => { for (let m = n + 1; m <= NT(); m++) { const tt = J.TAPES[m - 1]; if (!tt.route || tt.route === route) return m; } return 0; })();
  J.save.done[n] = 1; J.save.unlocked = Math.max(J.save.unlocked, nextN || n); J.save.cp = null; J.saveNow();
  G.log && G.log('tapeDone', n);
  $('fade').style.opacity = 1; $('hud').classList.add('hide'); J.vmRoot.visible = false; G.clearFear(); RT.playback(false);
  if (!nextN) { finish(); return; }
  const t = J.TAPES[n - 1], next = J.TAPES[nextN - 1];
  let title = 'Kaset ' + n + ' sonu', body = ['"' + t.title + '" kaydı burada bitiyor.'];
  if (next) body.push('Sıradaki kaset: ' + next.title + (next.rt ? ' · Case Baker' : ' · ' + next.parts.map(p => J.CREW[p.crew].short).filter((v, i, a) => a.indexOf(v) === i).join(', ')));
  $('enT').textContent = title; const eb = $('enB'); eb.innerHTML = '';
  body.filter(Boolean).forEach(s => { const p = document.createElement('p'); p.textContent = s; eb.appendChild(p); });
  $('enOk').textContent = 'Sonraki kaset';
  $('enOk').onclick = () => { A.init(); prepLock(); J.startTape(nextN); };
  showMenu('endscr');
}

/* ---------- the end of the last tape: credits on the eighth second of the take ---------- */
const CREDITS = () => [
  ['JÜPİTER 2011', 'h'], ['KARA KUTU', 's'], ['Fauw© için', ''], ['', ''],
  ...(RT.f('route') === 'J' ? [[T('ENDING · JUPITER', 'SON · JÜPİTER'), 's'], [(() => { const e = RT.f('ending2'); return e && J.ENDINGS[e] ? T(...J.ENDINGS[e]) : '-'; })(), '']]
    : [[T('ENDING · EUROPA', 'SON · EUROPA'), 's'], [(() => { const e = RT.f('ending') || (J.endingOf && J.endingOf()) || 'ALONE', gold = Object.keys(J.save.gold || {}).length >= (J.GOLD_TOTAL || 8); return T(...J.ENDINGS[gold && e !== 'NOBODY' ? 'GOLD' : e]); })(), '']]), [T('Endings found: ', 'Bulunan sonlar: ') + Object.keys(J.save.endings || {}).length + '/' + Object.keys(J.ENDINGS).length, 'd'], ['', ''],
  ['ODYSSEY 9', 's'], ['Case O. · Forrest Waldron · Darren Watkins Jr.', ''], ['Joe Bartolozzi · Mateo O. Algo · Pip', ''], ['ve gelemeyen John B. Lang', 'd'], ['Nick Stewart · uçuş direktörü', ''], ['', ''],
  ['KEİS SESİ', 's'], ['kara kutu kaydı', ''], ['', ''],
  ['ESİNLENME', 's'], ['2011 Jüpiter Olayı internet hikâyesi', ''], ['Kurgudur. Gerçek bir görev değildir.', ''], ['', ''],
  [(() => { const c = J.bond ? J.bond.close() : []; return c.length ? T('The ones you really knew: ', 'Gerçekten tanıdıkların: ') + c.map(id => J.CREW[id].short).join(', ') : T('You never really got to know them.', 'Onları hiç gerçekten tanıyamadın.'); })(), 'd'],
  [T('Your choices: Joe\'s message ', 'Senin seçimlerin: Joe\'nun mesajı ') + (RT.f('joeCut') === 'GOODBYE' ? T('goodbye', 'veda') : T('tea', 'çay')) + T(', last send ', ', son gönderim ') + (RT.f('lastSend') || '-') + ', Darren ' + (RT.f('crossing') === 'OUTER' ? T('took the outer rail', 'dış raydan geçti') : T('took the inner door', 'iç kapıdan geçti')), 'd']
];
function finish() {
  J.save.finished = 1; J.saveNow();
  const box = $('crRoll'); box.innerHTML = '';
  CREDITS().forEach(([t, k]) => { const d = document.createElement('div'); d.textContent = t || ' '; if (k) d.className = k; box.appendChild(d); });
  box.style.animation = 'none'; void box.offsetHeight; box.style.animation = '';
  showMenu('credits'); G.log && G.log('credits');
  clearTimeout(G._crT); G._crT = setTimeout(endCredits, J.auto ? 1500 : 46000);
}
function endCredits() { clearTimeout(G._crT); G.toMenu('main'); setTimeout(() => A.on && A.hinge(.08, false, 0), 600); }
$('credits').addEventListener('click', endCredits);

/* ---------- autoplay (test pilot): ?auto=1 ---------- */
const AU = { t: 0, uses: new Map(), ed: 0 };
const approach = (tx, tz, ty, dist = 1.2) => { const dx = P.x - tx, dz = P.z - tz, d = Math.hypot(dx, dz) || 1; let x = tx + dx / d * dist, z = tz + dz / d * dist; for (let k = 0; k < 3; k++) { const c = J.collide(x, z, .33, P.y, 1.75); x = c.x; z = c.z; } P.x = x; P.z = z; P.y = J.groundAt(x, z, P.y + 1.2); P.vx = P.vz = 0; P.yaw = Math.atan2(x - tx, z - tz); const h = Math.hypot(x - tx, z - tz); P.pitch = ty !== undefined && h > .05 ? J.clamp(Math.atan2(ty - (P.y + (P.eye || 1.62)), h), -1.1, 1.1) : 0; };
J.autoTick = (dt) => {
  AU.t += dt; if (AU.t < .25) return; AU.t = 0;
  if (!$('endscr').classList.contains('hide')) { $('enOk').click(); return; }
  if (!$('pause').classList.contains('hide')) { resume(); return; }
  const L = G.L; if (!L || G.mode !== 'game') return;
  L.autoOn = true; if (!L.def.rt) P.fl = true; P.god = true; P.hp = 100; P.o2 = 100; P.bat = 100; G.autoDock = true;
  if (!$('help').classList.contains('hide')) { toggleHelp(false); return; }
  if (!$('choice').classList.contains('hide')) {
    const title = $('chT').textContent, bs = $('chB').children; let idx = 0;
    for (const [re, i] of (J.autoChoices || [])) if (re.test(title)) idx = i;
    bs[Math.min(idx, bs.length - 1)].click(); G.log && G.log('choice', title, idx); return;
  }
  if (!$('editor').classList.contains('hide')) { const bs = $('edB').children; if (!bs[2].disabled) { bs[2].click(); AU.ed = 0; } else if (!AU.ed) { AU.ed = 1; bs[J.autoJoe === 'GOODBYE' ? 1 : 0].click(); } return; }
  if (G.termKey) { for (const ch of 'ODYSSEY9') if (G.termKey) G.termKey({ key: ch }); return; }
  if (G.camMode) {
    if (RT._ov) { if (RT._ov.t > .8) RT._ov.end('done'); return; }
    if (!$('camv').classList.contains('hide')) { if ($('cvT').textContent.includes('HAREKET')) J.pressed.KeyE = true; else J.pressed.KeyD = true; if (G.camMode) G.camMode.tick(1 / 30); J.pressed = {}; }
    return;
  }
  if (L.cine || P.frozen || G.paused || +$('card').style.opacity > .5) return;
  for (const e of G.ens) if (e.alive && e.state !== 'script' && !e.o.invuln && Math.random() < .3) e.hurt(400, 'head');
  if (L.auto && L.auto()) return;
  const lab = (it) => { try { return typeof it.label === 'function' ? it.label() : it.label; } catch (e) { return ''; } };
  const cand = L.ints.filter(it => { if (!it.on || (it.cond && !it.cond()) || (AU.uses.get(it) || 0) >= 12) return false; const l = lab(it); if (/Dolaba saklan|saklan/.test(l)) return false; if (/kayd|notu|manifesto|Revir|Ses/.test(l) && !L.def.rt) return false; if (J.autoAvoid && J.autoAvoid.test(l)) return false; return true; });
  if (cand.length) {
    cand.sort((a, b) => (AU.uses.get(a) || 0) - (AU.uses.get(b) || 0));
    const it = cand[0]; AU.uses.set(it, (AU.uses.get(it) || 0) + 1);
    if (it.once || (it.hold && it.once !== false)) it.on = false;
    if (AU.uses.get(it) <= 2) G.log && G.log('use', lab(it));
    if (!P.seat && Math.hypot(P.x - it.x, P.z - it.z) > 1.6) approach(it.x, it.z, it.y);
    it.fn(it); return;
  }
  const pk = L.picks && L.picks.find(p => p.on); if (pk) { P.x = pk.x; P.z = pk.z; return; }
  if (L.goalFn && !P.seat) { const g = L.goalFn(); if (g) { const gx = g[0], gz = g.length === 2 ? g[1] : g[2]; if (Math.hypot(P.x - gx, P.z - gz) > 1.1) approach(gx, gz, g.length === 3 ? g[1] : undefined, .8); } }
};

/* ---------- loop ---------- */
let last = performance.now();
function frame(now) {
  if (J.VR && J.VR.on) J.VR.pre();
  const dt = Math.min(.05, Math.max(0, (now - last) / 1000)); last = now;
  if (!J.manual) step(dt);
}
function step(dt) {
  if (G.mode === 'game') { if (!G.paused) { J.T += dt; G.update(dt); } if (J.auto) J.autoTick(dt); }
  else { J.T += dt; menuTick(dt); if (J.auto) J.autoTick(dt); }
  J.render();
  J.endFrameInput();
}
J.step = step;
J.sim = (dt) => { if (G.mode === 'game') { if (!G.paused) { J.T += dt; G.update(dt); } } if (J.auto) J.autoTick(dt); J.endFrameInput(); };

/* ---------- boot ---------- */
setLook();
G.resetPlayer('mateo');
$('load').remove();
G.toMenu('main');
// the renderer's loop: the browser's frames on a screen, the headset's frames in VR
J.R.setAnimationLoop(frame);
J.renderTakes();
try {
  const q = new URLSearchParams(location.search);
  if (q.get('auto')) J.auto = true;
  if (q.get('tape')) { J.save.unlocked = NT(); J.startTape(+q.get('tape'), +(q.get('part') || 0), +(q.get('stage') || 0), null); }
} catch (e) { }
})();
