'use strict';
/* "Son kayıt": Case finds a crewmate's helmet (mandatory E) and the tape plays that person's last minutes, from their eyes.
   Deaths stay non-graphic: the recording ends in signal loss. */
(() => {
const G = J.G, P = G.P, A = J.A, RT = J.RT, T = J.tx;
const say = (L, who, en, tr, ch, dur) => RT.say(L, who, en, tr, ch, dur);
const near = (x, z, r) => Math.hypot(P.x - x, P.z - z) < r;

// a helmet lying on the floor, in the owner's colours
RT.helmet = (L, id, x, y, z) => {
  const g = new THREE.Group(); L.root.add(g); g.position.set(x, y, z); g.rotation.set(.4, Math.random() * 6, .9);
  const hm = new THREE.Mesh(new THREE.OctahedronGeometry(.2, 0), J.M('helm8', { color: 0xe4e1d8, flat: true })); hm.scale.set(1, 1.18, 1.08); g.add(hm);
  J.box(id === 'forrest' ? .15 : .22, id === 'forrest' ? .2 : .12, .03, J.M('visorRT', { color: 0x2a2620, spec: 0xffffff, shin: 70, emissive: 0x0a0806 }), 0, 0, .19, g);
  if (id === 'joe') for (let i = 0; i < 4; i++) J.box(.006, .14, .006, J.col(0x777777), -.09 + i * .06, 0, .208, g);
  const ring = new THREE.Mesh(new THREE.TorusGeometry(.15, .04, 4, 10), J.col(J.cosOf(id).suit)); ring.rotation.x = Math.PI / 2; ring.position.y = -.2; g.add(ring);   // the collar ring in the suit colour
  J.cyl(.12, .12, .02, 8, J.col(0x0a0a0a), 0, -.205, 0, g);                                // the dark opening
  L.light(x, y + .8, z, 0xffe8c8, .6, 3, { always: true });
  return g;
};
// the mandatory find: a stage that only ends when Case picks it up
RT.relicStage = (id, pos, en, tr) => async (L) => {
  const [x, z, y = .2] = pos; RT.helmet(L, id, x, y, z);
  const name = J.CREW[id].name;
  J.ui.toast(T('Something on the floor: ', 'Yerde bir şey var: ') + name + T('\'s helmet.', ' kaskı.'), 4);
  L.obj(T('Examine ', 'İncele: ') + name + T('\'s helmet (E)', ' kaskı (E)'), [x, y + .3, z]);
  let ok = false;
  L.interact(x, y + .3, z, () => T(en, tr), () => { ok = true; A.clip(.3); }, { r: 2.4, once: true });
  RT.hint(L, 25, () => !ok, () => J.ui.toast(T('The helmet\'s recorder is still running. Pick it up.', 'Kaskın kayıt cihazı hâlâ çalışıyor. Al onu.'), 4));
  await L.until(() => ok);
  L.obj('', null);
  A.static(.8, .2); J.post.uGl.value = .7; RT.roll();
  J.ui.toast(T('The helmet camera\'s last recording starts to play...', 'Kask kamerasının son kaydı oynamaya başlıyor...'), 3);
  await L.wait(2.2); J.post.uGl.value = 0;
};
// the end of a last recording: no blood, just the signal going
RT.signalLoss = async (L, id, last) => {
  G.clearFear(); J.post.uGl.value = .9; A.kies({ seg: 'FULL', vol: .8, filter: 'radio', label: T('helmet radio', 'kask telsizi') }); A.static(2.2, .35);
  if (last) J.ui.say(J.CREW[id].short.toUpperCase(), last, 2, 'SUIT');
  P.frozen = true; await L.wait(1.6);
  await J.ui.fade(1, .3); J.post.uGl.value = 0; P.frozen = false;
  await J.ui.card(T('SIGNAL LOST', 'SİNYAL KAYBI'), J.CREW[id].name, T('The helmet\'s recording ends here.', 'Kaskın kaydı burada bitiyor.'), '29.08.2011', 2.6);
};
const ringOfSeven = (L, r = 2.4) => { for (let i = 0; i < 7; i++) { const a = i / 7 * Math.PI * 2, e = L.spawn('kucuk', P.x + Math.sin(a) * (r + 3), P.z + Math.cos(a) * (r + 3), { state: 'script', ttl: 0, invuln: true }); e.goal = [P.x + Math.sin(a) * r, P.z + Math.cos(a) * r, 1.4]; } };

/* ---------- Darren · 07:27 · the lab ---------- */
J.FB_DARREN = {
  flash: true, crew: 'darren', cam: 3, title: ['Last recording: Darren', 'Son kayıt: Darren'], date: '02.11.2011', clock: [7, 27, 10], place: ['The lab', 'Laboratuvar'], amb: 'ship',
  card: ['SON KAYIT', 'Darren Watkins Jr.', 'Kaskının kamerası · laboratuvar', '2 Kasım 2011 · 07:27'],
  help: 'Darren\'ın son dakikaları. Case\'in seçtiği yoldan geç: İÇ KAPI ise kapanan kapağa git ve kalemi raya sıkıştır; DIŞ RAY ise laboratuvarın dış kapağına git. Küçük Keis\'lerden uzak dur.',
  build(L) {
    RT.ship(L, {}); RT.exterior(L, 'europa');
    L.hatch = L.doors.find(d => d.cx === 2 && d.cz === 17); if (L.hatch) { L.hatch.target = .35; L.hatch.keepShut = true; }
    for (const [x, z] of [[-13.6, 51], [-13.6, 46.5]]) { const e = L.spawn('kucuk', x, z, { state: 'script', ttl: 0, invuln: true }); e.scriptMode = 'still'; }
  },
  stages: [
    async (L) => {
      RT.setPos(-10.6, 50.6, RT.yawTo(-10.6, 50.6, -8.75, 44)); P.fl = true;
      const cross = RT.f('crossing');
      await say(L, 'case', 'Which way, Darren?', 'Hangi yoldan, Darren?', 'COMMON', 2);
      await say(L, 'darren', cross === 'INNER' ? 'The inner door. I\'ve got Forrest\'s pencil.' : 'Outer rail. Hold my mug, Joe... no, I\'ll take it.', cross === 'INNER' ? 'İç kapı. Forrest\'ın kalemi bende.' : 'Dış ray. Kupamı tut Joe... yok, ben alırım.', 'COMMON', 3);
      J.ui.say('JOE', T('Darren, this way. Over here.', 'Darren, bu taraf. Buraya.'), 2.4, 'COMMON'); J.ui.scope(-.9, T('behind you · not Joe', 'arkanda · Joe değil'));
      // the small ones creep in from the outer windows
      for (const e of G.ens) e.goal = [-11.2 + Math.random(), 48 + Math.random() * 3, .25];
      let ok = false;
      if (cross === 'INNER') {
        L.obj('Kapanan kapağa git ve kalemi raya sıkıştır', [-8.75, 1.2, 44.6]);
        L.interact(-8.75, 1.2, 44.6, () => 'Kalemi kapı rayına sıkıştır', async () => { ok = true; if (L.hatch) L.hatch.target = .2; await L.wait(1.4); A.pencilSnap(); if (L.hatch) L.hatch.target = 0; }, { r: 2.4, once: true });
      } else {
        L.obj('Laboratuvarın dış kapağına git', [-12.2, 1.2, 47.5]);
        L.interact(-12.2, 1.2, 47.5, () => 'Dış kapağı aç', async () => { ok = true; A.door(.6); A.nz(.3, .25, 3500, 2); A.tone(2200, .3, 'triangle', .08, -.3, 900); }, { r: 2.4, once: true });
      }
      RT.hint(L, 30, () => !ok, () => J.ui.toast('Sarı elmas yolu gösteriyor. Yanlış yönden gelen sesi takip etme.', 4));
      await L.until(() => ok);
      L.obj('', null);
      await L.wait(1.6);
      if (cross === 'INNER') await say(L, 'darren', 'It held a second. Tell Forrest I\'ve made him three pencils.', 'Bir saniye dayandı. Forrest\'a söyle, ona üç kalem yaptım.', 'COMMON', 3.5);
      else await say(L, 'darren', 'Tea\'s everywhere. You should see it. Little planets.', 'Her yer çay. Görmen lazım. Küçük gezegenler.', 'COMMON', 3.5);
      if (J.bond.is('darren_shot')) await say(L, 'darren', 'Case. The bridge photo. It\'s on the card. Both of us. Don\'t let them crop me out.', 'Case. Köprüdeki fotoğraf. Kartta. İkimiz. Beni kırpmalarına izin verme.', 'COMMON', 4);
      else if (J.bond.heard('darren')) await say(L, 'darren', 'Still behind the camera, Dad. Sorry.', 'Hâlâ kameranın arkasındayım, baba. Kusura bakma.', 'COMMON', 3.2);
      ringOfSeven(L);
      await say(L, 'darren', 'Joe? There\'s seven of them. Round me. Like a ring.', 'Joe? Yedi tane. Etrafımda. Halka gibi.', 'COMMON', 3);
      await RT.signalLoss(L, 'darren', T('I can see somebody wearing my...', 'Birini görüyorum, üstünde benim...'));
    }
  ]
};

/* ---------- Joe · 07:29 · back for Darren ---------- */
J.FB_JOE = {
  flash: true, crew: 'joe', cam: 3, title: ['Last recording: Joe', 'Son kayıt: Joe'], date: '02.11.2011', clock: [7, 29, 20], place: ['The T and the camera room', 'T ve kamera odası'], amb: 'ship',
  card: ['SON KAYIT', 'Joe Bartolozzi', 'Kaskının kamerası · T koridoru', '2 Kasım 2011 · 07:29'],
  help: 'Joe, Darren\'ı almaya geri dönüyor. Kapsül bölmesinden çık, T\'den batıya, kamera odasına git. T\'de bir Keis var: sesi duyar, koşma; feneri kapalı tutmak seni gizler.',
  build(L) {
    RT.ship(L, {}); RT.exterior(L, 'europa');
    L.kei = L.spawn('keis', 13.5, 31.2, { yaw: -Math.PI / 2, sight: ({ easy: 2.5, normal: 3.5, hard: 5 })[J.set.diff] || 3.5, invuln: true, ttl: 0, patrol: [[13.5, 31.2], [6.5, 31.2]] });
    L.locker(-4.5, 32.1, Math.PI);
  },
  stages: [
    async (L) => {
      RT.setPos(1.25, 36.6, 0); P.fl = false;
      J.ui.toast(T('Joe has just set the object in the pod recess. "I\'m right behind you."', 'Joe eşyayı kapsül girintisine yeni bıraktı. "Hemen arkandayım."'), 4);
      await say(L, 'joe', 'Darren. I\'m coming back for you.', 'Darren. Seni almaya geliyorum.', 'COMMON', 2.6);
      J.ui.say('DARREN', T('Joe? I\'m in the camera room. Bring the light.', 'Joe? Kamera odasındayım. Işığı getir.'), 3, 'COMMON');
      L.obj('Kamera odasına git (T\'den batıya)', [-8.75, 1.2, 36.5]);
      RT.hint(L, 40, () => !near(-8.75, 36.5, 1.8), () => say(L, 'joe', 'Walk. Don\'t run. It hears feet.', 'Yürü. Koşma. Ayak sesini duyuyor.', 'ROOM', 3));
      await L.until(() => near(-8.75, 36.5, 1.8));
      L.obj('', null);
      J.ui.say('DARREN', T('Did you hear my door?', 'Kapımı duydun mu?'), 2.4, 'COMMON');
      await L.wait(2.6);
      await say(L, 'joe', 'Hello? ... Hello?', 'Alo? ... Alo?', 'COMMON', 3);
      if (J.bond.heard('joe')) await say(L, 'joe', 'Mum? It\'s Joey. Six years. Don\'t stop now. Keep going.', 'Anne? Benim, Joey. Altı yıl. Şimdi bırakma. Devam et.', 'COMMON', 4);
      J.ui.toast(T('The monitors show the camera room. There is someone in it, standing exactly where Joe is standing.', 'Monitörler kamera odasını gösteriyor. İçeride biri var, tam Joe\'nun durduğu yerde duruyor.'), 4.5);
      ringOfSeven(L, 2.2);
      await L.wait(2.5);
      await RT.signalLoss(L, 'joe', T('Case. The gun.', 'Case. Silah.'));
    }
  ]
};

/* ---------- Forrest · 07:30 · holding it straight ---------- */
J.FB_FORREST = {
  flash: true, crew: 'forrest', cam: 1, title: ['Last recording: Forrest', 'Son kayıt: Forrest'], date: '02.11.2011', clock: [7, 30, 30], place: ['The cockpit', 'Kokpit'], amb: 'ship',
  card: ['SON KAYIT', 'Forrest Waldron', 'Kaskının kamerası · kokpit', '2 Kasım 2011 · 07:30'],
  help: 'Forrest kapsülün ayrılabilmesi için gemiyi düz tutuyor. A / D ile ufku düz tut; çubuk dolana kadar. Arkana bakma.',
  build(L) {
    RT.ship(L, {}); RT.exterior(L, 'europa');
    RT.label(L, ['', '  ___/\\__   ', ' ~~~~~~~~~~ ', '  (dad)'], 1.0, 1.35, 3.25, 0, .22, .16, { tw: 96, th: 72, bg: '#c8b890', fg: '#2a2010', size: 12 }).rotation.x = -.35;
    L.k = []; for (let i = 0; i < 3; i++) { const e = L.spawn(i ? 'kucuk' : 'keis', 1.25, 13.5 + i, { state: 'script', ttl: 0, invuln: true }); e.scriptMode = 'still'; L.k.push(e); }
  },
  stages: [
    async (L) => {
      RT.seat(1.3, 0, 4.3, 0, .6, 1.18);
      await say(L, 'forrest', 'Pod\'s on the arm. Hold her straight, Waldron. Just hold her straight.', 'Kapsül kolda. Düz tut onu, Waldron. Sadece düz tut.', 'CABIN', 3.5);
      J.ui.toast('A / D: ufku düz tut. Kapsül ancak gemi sabitken ayrılabilir.', 5);
      let roll = .3, v = 0, steady = 0, step = 0; const need = 7 * ({ easy: .6, normal: 1, hard: 1.4 })[J.set.diff], tol = .1 * RT.tol();
      await new Promise(res => {
        L.every((dt) => {
          if (steady >= need) return;
          v += (Math.sin(J.T * 1.1) * .3 + (Math.random() - .5) * 1.0) * dt; if (J.keys.KeyA) v += 1.0 * dt; if (J.keys.KeyD) v -= 1.0 * dt; v *= .97; roll = J.clamp(roll + v * dt * 2, -.6, .6);
          P.roll = roll * .6; L.ext.rotation.z = -roll;
          if (Math.abs(roll) < tol) steady += dt; else steady = Math.max(0, steady - dt * .4);
          J.ui.obj('Ufku düz tut · ' + '▮'.repeat(Math.round(steady / need * 12)) + '▯'.repeat(12 - Math.round(steady / need * 12)));
          // behind him the round hatch opens; they come in slowly
          const k = steady / need; if (k > .25 && step === 0) { step = 1; L.doors.forEach(d => d.forceOpen = true); A.door(.4, .6); L.k.forEach((e, i) => e.goal = [1.25 + (i - 1) * .8, 9.5, .25]); }
          if (k > .6 && step === 1) { step = 2; L.k.forEach((e, i) => e.goal = [1.25 + (i - 1) * .8, 6.4, .2]); say(L, 'forrest', 'Don\'t look round. A fellow could get all the way home looking at a wall.', 'Arkana bakma. Adam eve kadar duvara bakarak gidebilir.', 'CABIN', 4); }
          if (L.autoOn) steady = need;
          if (steady >= need) { P.roll = 0; L.ext.rotation.z = 0; res(); }
        });
      });
      J.ui.obj('');
      A.thud(.6); J.ui.toast(T('POD AWAY. Through the side window a small light goes, straight as a ruler.', 'KAPSÜL AYRILDI. Yan pencereden küçük bir ışık gidiyor, cetvel gibi dümdüz.'), 4.5);
      await L.wait(1.5);
      await say(L, 'forrest', 'There. Straight. Dad would like that one.', 'İşte. Dümdüz. Babam bunu beğenirdi.', 'CABIN', 3.5);
      if (J.bond.is('forrest_promise')) await say(L, 'forrest', 'Left pocket, Case. The drawing. You promised.', 'Sol cep, Case. Çizim. Söz vermiştin.', 'CABIN', 3.5);
      else if (J.bond.heard('forrest')) await say(L, 'forrest', 'Tell Junie it wasn\'t angry. It was beautiful.', 'Junie\'ye söyle, kızgın değildi. Çok güzeldi.', 'CABIN', 3.5);
      await RT.signalLoss(L, 'forrest', T('Go anyway.', 'Yine de git.'));
    }
  ]
};

// the finds. Darren's helmet lies in the spine after the camera room (then his last recording: the station camera room).
J.SCENES[7].stages.push(async (L) => {
  await J.ui.fade(1, .4); await J.ui.card('07:29', T('Darren is not answering', 'Darren cevap vermiyor'), T('The Odyssey end of the dock', 'İskelenin Odyssey ucu'), '29.08.2011', J.auto ? .2 : 2.4); RT.setPos(.9, 28.2, 0); RT.setClock && RT.setClock(L, 7, 29, 0); await J.ui.fade(0, .5);
  J.ui.toast(T('Whoever carried it here was walking from the station toward the Odyssey.', 'Kim getirdiyse istasyondan Odyssey\'ye doğru yürüyormuş.'), 4.5);
  await RT.relicStage('darren', [.9, 25.4], 'Examine Darren\'s helmet', 'Darren\'ın kaskını incele')(L);
});
// a helmet found in front of wherever Case is standing (old station maps)
RT.relicFront = (id, en, tr) => async (L) => { const f = 1.7; await RT.relicStage(id, [P.x - Math.sin(P.yaw) * f, P.z - Math.cos(P.yaw) * f, (P.y || 0) + .2], en, tr)(L); };
J.RELIC_JOE = RT.relicFront('joe', 'Examine Joe\'s helmet', 'Joe\'nun kaskını incele');
J.RELIC_PARAPPA = async (L) => {
  await J.ui.fade(0, .6);
  J.ui.toast('Kapak kapanmadan önce Parappa kaskını içeri attı. Ayağının dibinde duruyor.', 4);
  await RT.relicFront('parappa', 'Examine Parappa\'s helmet', 'Parappa\'nın kaskını incele')(L);
};
// Joe's helmet keeps recording after his radio goes quiet: 07:30:11, "tries twice to greet or contact something"
J.JOE_REVEAL = async (L) => {
  await J.ui.card('KAYIT DEVAM EDİYOR', 'Joe Bartolozzi', 'Telsiz kapalı · kask kamerası açık', '29.08.2011 · 07:30', 2.4);
  await J.ui.fade(0, .8);
  P.frozen = true; G.clearFear();
  for (const e of G.ens) if (e.alive) { e.state = 'script'; e.scriptMode = 'still'; e.goal = null; }
  const ring = []; for (let i = 0; i < 7; i++) { const a = i / 7 * Math.PI * 2, e = L.spawn('kucuk', P.x + Math.sin(a) * 7, P.z + Math.cos(a) * 7, { state: 'script', ttl: 0, invuln: true }); e.goal = [P.x + Math.sin(a) * 4, P.z + Math.cos(a) * 4, .8]; ring.push([e, a]); }
  A.kies({ seg: 'A', vol: .5, label: 'etrafında, sessizce' }); await L.wait(2.4);
  const say = (t, d) => L.say('Joe Bartolozzi', t, d);
  await say('Tamam. Alarm çaldı, herkes dışarıda. İstediğiniz gibi.', 3.2);
  await say('B-7\'yi rampaya ben koydum. Kimse bakmadan önce. Anahtarı ben aldım, dün gece de kuyuya ben geri verdim.', 3.8);
  await say('Lang o gece kasayı gördü. Ona da söz vermiştiniz. Nerede şimdi?', 3.8);
  await say('Havalandırma kapaklarını ben söktüm. Odyssey\'nin kapsül marşlarını da. İstasyonunkileri sizden önce sökmüşlerdi zaten. Parappa hiçbir şey bilmiyor.', 4.2);
  await say('İstasyonun kapısını ben açtım. Odyssey\'ninkini de.', 3.2);
  await say('Söz vermiştiniz. Beni almayacaktınız.', 3);
  for (const [e, a] of ring) e.goal = [P.x + Math.sin(a) * 1.6, P.z + Math.cos(a) * 1.6, .9];
  A.kies({ seg: 'FULL', vol: .8, label: 'hepsi birden' }); J.post.uGl.value = .4; await L.wait(1.6);
  await say('Alo? ...', 1.6);
  await say('Alo?', 1.4);
  J.post.uGl.value = 0; P.frozen = false;
  await RT.signalLoss(L, 'joe', null);
};
// two helmets at the pod door: Mateo's (found in cargo) and Joe's. Played in the order they died: Mateo 07:30:07, Joe 07:30:11
J.RELIC_TWO = async (L) => {
  const f = 1.7, x = P.x - Math.sin(P.yaw) * f, z = P.z - Math.cos(P.yaw) * f, y = (P.y || 0) + .2;
  RT.helmet(L, 'mateo', x - Math.cos(P.yaw) * .45, y, z + Math.sin(P.yaw) * .45); RT.helmet(L, 'joe', x + Math.cos(P.yaw) * .45, y, z - Math.sin(P.yaw) * .45);
  J.ui.toast('Kapının önünde iki kask: Mateo\'nunkini kargodan getirdin, Joe\'nunki burada, yerde. İkisinin de kaydı hâlâ çalışıyor.', 6);
  L.obj('Kasklardaki kayıtları dinle (E)', [x, y + .3, z]);
  let ok = false; L.interact(x, y + .3, z, () => 'Kasklardaki kayıtları dinle', () => { ok = true; A.clip(.3); }, { r: 2.4, once: true });
  RT.hint(L, 25, () => !ok, () => J.ui.toast('İki kask, iki kayıt. E ile dinle.', 3));
  await L.until(() => ok);
  L.obj('', null); A.static(.8, .2); J.post.uGl.value = .7; RT.roll();
  J.ui.toast('Önce Mateo\'nun kaydı. Sonra Joe\'nunki.', 3); await L.wait(2.4); J.post.uGl.value = 0;
};
// Mateo's last recording: the cargo bay, 07:29:50 → 07:30:07 (he calls for help; an unknown voice calls "O Algo"; his reply breaks)
{
  const t4 = (J.LATER || []).find(t => t.n === 4), T4A = t4 && t4.parts[0], LV = J.LV;
  if (T4A) J.FB_MATEO = {
    lr: true, crew: 'mateo', cam: 4, date: '29.08.2011', clock: [7, 29, 50], amb: 'armory', place: 'Europa İstasyonu · kargo',
    card: ['SON KAYIT', 'Kargo', 'Mateo O. Algo', '29 Ağustos 2011 · 07:29:50'],
    help: 'Mateo\'nun kaskındaki son kayıt. Kies\'ler peşinde: kargo bölümüne kaç (sarı elmas gösterir). Koşmak onları çeker ama durursan yetişirler.',
    build(L) {
      T4A.build(L);
      for (const o of L.root.children) if (o.position && o.position.y < .5 && Math.hypot(o.position.x - L.helmet[0], o.position.z - L.helmet[1]) < .8) o.visible = false;   // his own helmet is still on his head
    },
    stages: [async (L) => {
      LV.setPos(L.at(3, 9)[0], L.at(3, 9)[1] + 1, -Math.PI / 2); P.fl = true;
      J.ui.toast('Mateo istasyonun kargosuna bakmaya gelmişti. Şıngırtı onu cephaneliğin yanına çekti.', 4);
      const [hx, hz] = L.helmet;
      for (let i = 0; i < 3; i++) L.spawn('kucuk', ...L.at(2 + i, 10), { state: 'chase', hunt: true, sight: 40, ttl: 0, dmgMul: .35, spdMul: ({ easy: .6, normal: .72, hard: .85 })[J.set.diff] || .72 });
      A.radio(); await L.say('Mateo O. Algo', 'Case, Kies\'ler peşimde! Cephaneliğin yanındayım!', 2.8);
      L.obj('Kargo bölümüne kaç', [hx, 1, hz]);
      await L.until(() => Math.hypot(P.x - hx, P.z - hz) < 2.4);
      L.obj('', null); P.frozen = true;
      for (const e of G.ens) if (e.alive) { e.state = 'script'; e.scriptMode = 'still'; e.goal = null; }
      for (let i = 0; i < 7; i++) { const a = i / 7 * Math.PI * 2, e = L.spawn('kucuk', P.x + Math.sin(a) * 6, P.z + Math.cos(a) * 6, { state: 'script', ttl: 0, invuln: true }); e.goal = [P.x + Math.sin(a) * 2, P.z + Math.cos(a) * 2, 1.2]; }
      await L.wait(1.2);
      J.ui.say('???', 'Kies... Kies... O Algo...', 2.8, 'COMMON'); A.kies({ seg: 'FULL', vol: .8, filter: 'radio', label: 'telsiz · bilinmeyen ses' });
      await L.wait(3.2);
      await L.say('Mateo O. Algo', 'Ne...', 1.2, 'COMMON');
      P.frozen = false;
      await RT.signalLoss(L, 'mateo', null);
    }]
  };
}})();