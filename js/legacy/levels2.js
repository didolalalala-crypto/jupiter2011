'use strict';
/* Jüpiter 2011, tapes 3–4: the night of 2 November 2011, in the order of the 79-second black-box cut:
   camera room (Darren, then Joe) → near the armory (Mateo, Case) → escape pods (Parappa, Forrest) → the survivor (Case). */
(() => {
const G = J.G, P = G.P, A = J.A, LV = J.LV, CS = J.CS;

/* ======================================================================
   TAPE 3, KAMERA ODASI · Darren Watkins Jr. → Joe Bartolozzi · 2 Kasım 2011
   ====================================================================== */
const sleepers = (L, who) => {
  const [d1, d2, d3, d4] = L.bunks;
  const out = {};
  if (who.includes('case')) out.case = LV.npc(L, 'case', d1[0], d1[1] + .85, 0, { lie: true, y: .8 });
  if (who.includes('parappa')) out.parappa = LV.npc(L, 'parappa', d2[0], d2[1] + .85, 0, { lie: true, y: 1.8 });
  if (who.includes('forrest')) out.forrest = LV.npc(L, 'forrest', d3[0], d3[1] + .85, 0, { lie: true, y: .8 });
  if (who.includes('mateo')) out.mateo = LV.npc(L, 'mateo', d4[0] - .5, d4[1] - .2, -Math.PI / 2, { mode: 'sit', y: -.26, look: true });
  return out;
};
const T3A = {
  crew: 'darren', cam: 3, date: '29.08.2011', clock: [7, 27, 30], amb: 'station', place: 'Europa İstasyonu · kamera odası',
  card: ['KASET 3 · BÖLÜM 1', 'Kamera Odası', 'Darren Watkins Jr. · Kamera ve güvenlik', '29 Ağustos 2011 · 07:27 · Europa Araştırma İstasyonu'],
  build(L) {
    LV.buildStation(L, {});
    const at = (a, b) => L.at(a, b);
    L.pickup(at(17, 4)[0], at(17, 4)[1], 'gold', 1, { id: 'gold3' });
    L.pickup(at(8, 16)[0], at(8, 16)[1], 'ammo', 3, { ammo: 'flare', id: 'fa1' });
    L.pickup(at(21, 16)[0], at(21, 16)[1], 'med', 40, { id: 'm1' });
    L.pickup(at(17, 16)[0], at(17, 16)[1], 'bat', 1, { id: 'b1' });
  },
  stages: [
    async (L) => {
      LV.setPos(L.at(11, 6)[0], L.at(11, 6)[1], 0);
      P.fl = false;
      A.radio(); await L.say('Mateo O. Algo', 'Darren, kamera odasına mı döndün? Ben istasyonun kargosuna iniyorum.', 3);
      await L.say('Mateo O. Algo', 'Yatakhanedeki anahtarları saydım. Dün akşam on ikiydi. Şimdi on dokuz.', 4);
      await L.say('Darren Watkins Jr.', 'Saymayı bırak, Mateo. Ben kameralardayım.', 2.5);
      await L.say('Joe Bartolozzi', 'Darren, ben iskeledeyim, Odyssey\'yle bağlantıyı tutuyorum. Kameralar sende.');
      await L.say('Darren Watkins Jr.', 'Tamam. Altı kamera çalışıyor. Bakalım ne var.');
      L.obj('Kamera monitörlerini kontrol et', [L.at(11, 4)[0], 1.4, L.at(11, 4)[1] - .2]);
      let ok = false;
      L.interact(L.at(11, 4)[0], 1.2, L.at(11, 4)[1] - .2, 'Kamera monitörleri', async () => {
        const cams = L.camFeedsList().slice(0, 6);
        cams[3].name = 'LAB B · !! HAREKET ALGILANDI !!';
        const k = LV.ghost(L, 'keis', L.at(29, 5)[0], L.at(29, 5)[1], Math.atan2(-4, -4));
        let tt = 0;
        cams[3].tick = (dt) => { tt += dt; if (tt > 2.5 && !k.moved) { k.moved = 1; A.static(.4, .3); k.x -= 1.5; k.z -= 1.5; } if (tt > 5 && k.moved === 1) { k.moved = 2; A.static(.4, .3); k.x -= 1.2; k.z -= 1.2; A.jingle(.2); } };
        for (let i = 0; i < 6; i++) if (i !== 3) cams[i].reject = () => J.ui.toast('Hareket yok. Başka kameraya bak.', 2);
        J.ui.toast('A / D ile kameralar arasında geç · HAREKET yazan kamerada E tuşuna bas', 6);
        const sel = await G.camFeeds(cams);
        LV.remove(k);
        if (sel === 3) ok = true; else L.ints.forEach(it => { if (it.label === 'Kamera monitörleri') it.on = true; });
      }, { r: 2.4, once: true });
      await L.until(() => ok);
      await L.say('Darren Watkins Jr.', 'Kapının hemen önünden geçti. Uzun... çok uzun. Şimdi Lab B kamerasında.');
      await L.say('Joe Bartolozzi', 'Personelden biri olabilir. Dikkatli ol Darren.');
      await L.say('Darren Watkins Jr.', 'Gidip bakacağım. Kayıt açık kalsın.');
    },
    async (L) => {
      L.obj('Güvenlik dolabından işaret tabancasını al', [L.secLocker[0] - .1, 1.2, L.secLocker[1]]);
      let got = false;
      L.interact(L.secLocker[0] - .1, 1.2, L.secLocker[1], 'Güvenlik dolabı', () => { G.give('flare', 1); P.ammo.flare += 3; got = true; J.ui.toast('İşaret tabancası · Keis\'ler ışığından kaçar', 4); }, { once: true, r: 2 });
      await L.until(() => got);
      L.obj('Lab B\'ye git (kuzeydoğu)', L.at(27, 4));
      const pts = [[12, 9], [22, 10], [22, 4], [16, 10], [19, 14], [10, 14]].map(([a, b]) => L.at(a, b));
      L.st = L.spawn('keis', ...L.at(22, 7), { stalker: true, patrol: pts, sight: 15, spdMul: .95, retreat: true, drop: false, lightFlee: true });
      await L.until(() => P.x > L.at(24, 4)[0] && P.z < L.at(24, 7)[1]);
    },
    async (L) => {
      L.obj('Buz çekirdeğini incele', [L.core[0], 1.3, L.core[1] + .6]);
      if (!L.st) L.st = L.spawn('keis', ...L.at(12, 10), { stalker: true, sight: 15, drop: false, lightFlee: true });
      let ok = false;
      L.interact(L.core[0], 1.3, L.core[1] + .6, 'Buz çekirdeği', () => { ok = true; }, { once: true, r: 2.2 });
      await L.until(() => ok);
      await L.say('Darren Watkins Jr.', 'Buzun içinde... bir anahtar deliği. Kırmızı. Sanki nefes alıyor.');
      A.kiesChant(.4, 0, 3, .8); L.glitch = .4; await L.wait(2);
      L.power = false; A.boom(.4); A.stinger(.7);
      if (L.st) LV.remove(L.st);
      const ch = L.spawn('keis', L.at(27, 6)[0], L.at(27, 6)[1], { state: 'chase', hunt: true, drop: false, spdMul: .82, dmgMul: .6, invuln: true, sight: 40 });
      L.obj('KAMERA ODASINA KOŞ!', L.at(11, 6));
      await L.say('Darren Watkins Jr.', 'Joe! Arkamda! Kamera odasına dönüyorum!', 2);
      const [tx, tz] = L.at(11, 6);
      await L.until(() => Math.hypot(P.x - tx, P.z - tz) < 3);
      await LV.cine(L, true);
      L.doors.forEach(d => { if (d.cx === 10 && d.cz === 8) d.forceClosed = true; });
      LV.remove(ch);
      J.cam.position.set(tx, 1.62, tz); J.cam.lookAt(tx, 1.5, tz + 3);
      await L.say('Darren Watkins Jr.', 'Kapı kapalı. Kapı kapalı... nefes al.', 2.5);
      for (let i = 0; i < 40; i++) { J.cam.rotation.y += .045; await L.wait(1 / 60); }
      const k = LV.ghost(L, 'keis', tx + Math.sin(J.cam.rotation.y + Math.PI) * 1.4, tz + Math.cos(J.cam.rotation.y + Math.PI) * 1.4, 0);
      k.yaw = Math.atan2(tx - k.x, tz - k.z); k.scriptMode = 'attack';
      L.light(tx, 2.6, tz, 0xff2010, 1.5, 8, { always: true });
      A.stinger(.9); A.shriek(.6); A.kiesChant(.9, 0, 3, 1); J.post.uGl.value = 1; L.glitch = 1;
      await L.wait(.7);
      A.static(3, .6); await J.ui.fade(1, .2);
      await J.ui.card('SİNYAL KAYBI', 'Darren Watkins Jr.', 'Kamera beslemesi 07:28:51\'de kesildi', '', 3);
      L.glitch = 0;
      await LV.cine(L, false);
    }
  ]
};
const T3B = {
  crew: 'joe', cam: 2, date: '29.08.2011', clock: [7, 29, 0], amb: 'station', place: 'Europa İstasyonu · kamera odası',
  card: ['KASET 3 · BÖLÜM 2', 'Darren\'ı Aramak', 'Joe Bartolozzi', '29 Ağustos 2011 · 07:29'],
  build(L) {
    LV.buildStation(L, {});
    const at = (a, b) => L.at(a, b);
    L.flickAll = false;
    L.trail = { headset: at(11, 5), flare: at(18, 9), cam: at(28, 16) };
    J.box(.18, .05, .14, J.col(0x1a1a1a), L.trail.headset[0] + .4, .03, L.trail.headset[1] + .3, L.root);
    const fg = J.box(.07, .09, .26, J.col(0xd46a1c), L.trail.flare[0], .05, L.trail.flare[1], L.root); fg.rotation.y = .7;
    J.makeHangingKeys(L.root, 22, 1.2, 3.3, J.seed(9)).position.set(L.trail.cam[0], 0, L.trail.cam[1]);
    for (let i = 0; i < 40; i++) { const k = J.prop.goldKey(L.root); k.scale.setScalar(.7); k.position.set(L.trail.cam[0] + J.rnd(-.8, .8), .05, L.trail.cam[1] + J.rnd(-.8, .8)); k.rotation.set(Math.PI / 2, 0, J.rnd(0, 6)); k.children.forEach(c => c.material = J.M('dkey', { color: 0x9a8248, spec: 0x554422, shin: 20 })); }
    J.box(.12, .08, .16, J.col(0x222222), L.trail.cam[0], .14, L.trail.cam[1], L.root);
    L.pickup(at(21, 16)[0], at(21, 16)[1], 'med', 40, { id: 'm2' });
    L.pickup(at(14, 12)[0], at(14, 12)[1], 'bat', 1, { id: 'b2' });
    LV.log(L, at(29, 13)[0], .82, at(29, 13)[1], 'İstasyon müdürü · 28 Ağustos', ['Kalan 41 kişiyi kapsül hangarına topluyorum. Kapsüller tek kişilik, sadece üç tane. Biz kırk bir kişiyiz.', 'Telsizlerden kendi sesimiz geliyor. Sesin söylediği yere gitmeyin.', 'Anahtarlar kapıları açabiliyor. Hepsini.']);
  },
  resume(L, i) { if (i >= 1 && !P.weapons.includes('flare')) { G.give('flare', 1); P.ammo.flare = Math.max(P.ammo.flare, 2); } },
  stages: [
    async (L) => {
      LV.setPos(L.at(10, 9)[0], L.at(10, 9)[1] + .6, 0);
      let spin = 0; L.every((dt) => { if (L.camChair && spin < 9) { spin += dt; L.camChair.rotation.y += dt * (4 - spin * .4); } });
      await L.say('Joe Bartolozzi', 'Darren? Darren, kamera odasındayım. Neredesin?', 3);
      await L.say('Joe Bartolozzi', 'Sandalyen hâlâ dönüyor...', 2.5);
      L.obj('Kamera odasını incele', [L.trail.headset[0] + .4, .5, L.trail.headset[1] + .3]);
      let ok = false;
      L.interact(L.trail.headset[0] + .4, .4, L.trail.headset[1] + .3, 'Darren\'ın kulaklığı', () => { ok = true; A.static(.6, .2); }, { once: true, r: 2.2 });
      await L.until(() => ok);
      await L.say('Joe Bartolozzi', 'Kulaklığı burada. Hâlâ açık. İçinden... şıngırtı geliyor.', 3.5);
    },
    async (L) => {
      L.obj('Kayıtları geri sar (monitörler)', [L.at(11, 4)[0], 1.4, L.at(11, 4)[1] - .2]);
      let ok = false;
      L.interact(L.at(11, 4)[0], 1.2, L.at(11, 4)[1] - .2, 'Kayıtları geri sar', async () => {
        const all = L.camFeedsList(), cams = [all[6], all[1], all[3]];
        cams[0].name = 'KAMERA ODASI · 07:28:47 · !! HAREKET !!'; cams[1].name = 'ANA KORİDOR · 07:28:20'; cams[2].name = 'LAB B · 07:27:52';
        const k = LV.ghost(L, 'keis', L.at(11, 5)[0] - 1, L.at(11, 5)[1] - .3, Math.PI / 2);
        cams[1].reject = cams[2].reject = () => J.ui.toast('Darren burada koşuyor. Daha sonrasına bak.', 2);
        J.ui.toast('A / D: kayıtlar · HAREKET yazan kayıtta E', 5);
        await G.camFeeds(cams);
        LV.remove(k); ok = true;
      }, { once: true, r: 2.4 });
      await L.until(() => ok);
      await L.say('Joe Bartolozzi', 'Bu... bu kamera odası. Saat 07:28. Darren\'ın arkasında biri duruyor.', 3.5);
      P.yaw += Math.PI; A.stinger(.6); A.jingle(.7);
      await L.say('Joe Bartolozzi', '...Burada kimse yok.', 2.5);
    },
    async (L) => {
      L.obj('Darren\'ın izini sür: koridorda bir şey parlıyor', [L.trail.flare[0], .5, L.trail.flare[1]]);
      let ok = false;
      L.interact(L.trail.flare[0], .4, L.trail.flare[1], 'Darren\'ın işaret tabancası', () => { ok = true; G.give('flare', 1); P.ammo.flare += 2; J.ui.toast('İşaret tabancası (2 fişek)', 3); }, { once: true, r: 2.2 });
      L.spawn('keis', ...L.at(24, 15), { state: 'lurk', sight: 14, drop: false, lightFlee: true });
      await L.until(() => ok);
      await L.wait(1.2);
      L.flickAll = true; A.static(.5, .3);
      await L.say('Darren Watkins Jr.?', 'Joe... Lab A\'dayım. Yaralıyım. Gel.', 3);
      L.flickAll = false;
      await L.say('Joe Bartolozzi', 'Darren! Geliyorum!', 2);
    },
    async (L) => {
      L.obj('Lab A\'ya git', [L.trail.cam[0], 1, L.trail.cam[1]]);
      let ok = false;
      L.interact(L.trail.cam[0], .5, L.trail.cam[1], 'Anahtar yığınındaki kamera', () => { ok = true; }, { once: true, r: 2.4 });
      await L.until(() => ok);
      A.static(.8, .3); L.glitch = .6;
      await L.say('Joe Bartolozzi', 'Darren\'ın vücut kamerası. Anahtarların arasında. Darren yok.', 3);
      await L.say('Kamera (son kayıt 07:28:51)', '...kapı kapalı... kapı kapalı... nefes al...', 3);
      L.glitch = .1;
      await L.say('Joe Bartolozzi', 'Telsizden gelen ses Darren değildi.', 2.5);
      const a = L.spawn('keis', ...L.at(24, 13), { state: 'chase', sight: 30, drop: false, lightFlee: true });
      a.lastX = P.x; a.lastZ = P.z; A.stinger(.6); A.kiesChant(.7, 0, 3, 1);
      L.glitch = 0;
    },
    async (L) => {
      L.obj('Kamera odasına dön, istasyon alarmını çalıştır', [L.at(12, 4)[0], 1.3, L.at(12, 4)[1] - .3]);
      let ok = false;
      L.interact(L.at(12, 4)[0], 1.2, L.at(12, 4)[1] - .2, 'İSTASYON ALARMI', () => { ok = true; }, { once: true, r: 2.4 });
      await L.until(() => ok);
      L.flickAll = true;
      for (const l of L.lights) l.color.set(0xff2010);
      L.every((dt) => { L.sir = (L.sir || 0) - dt; if (L.sir <= 0) { L.sir = 1.1; A.tone(620, .5, 'square', .05, 0, 900); A.tone(900, .5, 'square', .05, 0, 620, .01, .55); } });
      await L.wait(.6); L.flickAll = false;
      await L.say('Joe Bartolozzi', 'Herkes dinlesin! Darren gitti! Bir şey istasyonda!', 3);
      await L.say('Case O.', 'Ne oluyor Joe?! İskeleden geçiyorum!');
      await L.say('Parappa', 'Forrest\'la kapsül hangarına gidiyoruz. Gerekirse tahliye!');
      await L.say('Joe Bartolozzi', 'Mateo nerede? Telsize cevap vermiyor!');
      await L.say('Case O.', 'Kargoya gitti... seni arıyordu, Joe. Cephaneliğin yanında.');
      A.radio(); await L.wait(.6);
      await L.say('Mateo O. Algo', '...Keis... Keis beni kovalıyor... cephaneliğin yanındayım...', 3.5);
      await L.say('Joe Bartolozzi', 'Case! Cephaneliğe! Mateo cephaneliğin yanında!', 3);
      await LV.cine(L, true);
      const [x, z] = L.at(11, 6); J.cam.position.set(x, 1.62, z); J.cam.lookAt(x, 1.6, z + 4);
      A.kiesChant(.6, -.5, 3, .9); await L.wait(1.6);
      for (let i = 0; i < 50; i++) { J.cam.rotation.y += .06; await L.wait(1 / 60); }
      A.kiesChant(.9, 0, 3, 1); A.stinger(.7); L.glitch = 1; J.post.uGl.value = 1;
      await L.wait(.8);
      A.static(2.5, .5); await J.ui.fade(1, .2);
      await J.ui.card('CAM-02 · SİNYAL ZAYIF', 'Joe Bartolozzi', 'Son kayıt 07:30:11 · kamera odası', '', 3);
      L.glitch = 0;
      await LV.cine(L, false);
    }
  ]
};
// not in the demo: kept for the full game (10+ tapes)
J.LATER = J.LATER || []; J.LATER.push({ n: 3, title: 'Kamera Odası', date: '02.11.2011 · 01:17', place: 'Europa İstasyonu', parts: [T3A, T3B] });

/* ======================================================================
   TAPE 4, CEPHANELİK VE KAPSÜLLER · Case O. → Parappa → Case O. · 2 Kasım 2011
   ====================================================================== */
const ARM = LV.carve(34, 22, (c) => {
  c.rect(2, 9, 30, 10, '.');                         // main corridor
  c.rect(4, 3, 11, 7, 'a'); c.set(7, 8, 'D');         // armory
  c.rect(14, 2, 21, 7, 'f'); c.set(17, 8, 'D');       // mess
  c.rect(23, 3, 26, 6, 'z'); c.set(22, 5, 'D');       // freezer
  c.rect(6, 12, 24, 19, 'K'); c.set(10, 11, 'D'); c.set(20, 11, 'D');  // cargo bay
  c.rect(32, 8, 32, 11, 'p'); c.set(31, 9, 'L');      // to the pods
  c.rect(26, 12, 28, 17, 'm'); c.set(27, 11, 'D');    // maintenance
  c.lights(2, 9, 30, 9, 4, 1); c.lights(4, 3, 11, 7, 3); c.lights(14, 2, 21, 7, 3); c.lights(6, 12, 24, 19, 4); c.lights(26, 12, 28, 17, 3);
  for (let x = 8; x <= 22; x++) { c.set(x, 20, 'W'); c.set(x, 21, ' '); } for (let x = 15; x <= 20; x++) { c.set(x, 1, 'W'); c.set(x, 0, ' '); }
});
const T4A = {
  crew: 'case', cam: 4, date: '29.08.2011', clock: [7, 29, 58], amb: 'armory', place: 'Europa İstasyonu · cephanelik',
  card: ['KASET 4 · BÖLÜM 1', 'Cephanelik', 'Case O. · Silah sorumlusu', '29 Ağustos 2011 · 07:30 · cephaneliğin yanı'],
  build(L) {
    LV.env({ fog: [0x050404, 6, 44], hemi: [0x403434, 0x0c0808, .2] });
    LV.sky(L, {}); LV.europaSky(L);
    L.grid(ARM, Object.assign({}, LV.stationZones, {
      a: { floor: 'grate', wall: 'panel', ceil: 'dark', h: 3.2, lc: 0xffe0c0 },
      f: { floor: 'tile', wall: 'wall', ceil: 'panel', h: 3.2, flick: true },
      z: { floor: 'white', wall: 'white', ceil: 'white', h: 2.8, lc: 0xc0e8ff },
      K: { floor: 'concrete', wall: 'corr', ceil: 'dark', h: 6.5, li: 1.4, ld: 18 },
      p: { floor: 'grate', wall: 'hull', ceil: 'panel', h: 3 },
      m: { floor: 'grate', wall: 'rust', ceil: 'dark', h: 3, flick: true }
    }), {}); LV.dress(L, { pipes: '.Km', seed: 55 });
    L.surf = () => 'metal';
    const r = J.seed(505), at = (a, b) => L.at(a, b);
    for (let i = 0; i < 3; i++) { const [x, z] = at(5 + i * 3, 3); const rk = new THREE.Group(); J.box(2, 2, .4, J.col(0x3a3c40), 0, 1, 0, rk); for (let k = 0; k < 4; k++) J.box(.08, .9, .06, J.col(0x1a1a1a), -.7 + k * .45, 1.2, .22, rk); L.solid(rk, x, z - .9, 2, .4, 2); }
    L.racks = [['pistol', at(5, 4)], ['shotgun', at(8, 4)], ['rifle', at(11, 4)]];
    LV.panel(L, ['CEPHANELİK · İSTASYON GÜVENLİĞİ'], at(7, 8)[0], 2.85, at(7, 8)[1] + .17, 0, 2.4, .22, { tw: 256, th: 22, bg: '#7a1c1c', fg: '#fff', size: 13 });
    L.solid(J.prop.table(L.root, 2.4, 1), at(7, 6)[0], at(7, 6)[1], 2.4, 1, .8);
    for (const [cx, cz] of [[15, 4], [18, 4], [15, 6], [18, 6]]) L.solid(J.prop.table(L.root, 2, 1), at(cx, cz)[0], at(cx, cz)[1], 2, 1, .8);
    LV.scatter(L, r, [[16, 3], [19, 5], [20, 7], [14, 2]], 'chair');
    L.pickup(at(23, 3)[0], at(23, 3)[1], 'med', 40, { id: 'mz' });
    for (const [cx, cz, s] of [[8, 14, 1.6], [12, 17, 1.4], [16, 13, 1.5], [21, 16, 1.6], [9, 18, 1.2], [18, 18, 1.3], [23, 13, 1.2]]) { const [x, z] = at(cx, cz); L.solid(J.prop.crate(L.root, s, s, s), x, z, s, s, s, r() * .4); }
    L.helmet = at(15, 16);
    J.sph(.22, 8, 6, J.col(0xe4e2da), L.helmet[0], .2, L.helmet[1], L.root); J.sph(.18, 8, 5, J.M('visor', { color: 0xb88a2a, spec: 0xffffff, shin: 60 }), L.helmet[0] + .08, .22, L.helmet[1] + .08, L.root);
    J.box(.4, .3, .02, J.M('orangeTag', { basic: true, po: true, tex: J.textTex('MATEO', 64, 16, '#d0602a', '#fff', 'bold 11px monospace') }), L.helmet[0] - .5, .04, L.helmet[1], L.root).rotation.x = -Math.PI / 2;
    LV.scatter(L, r, [[10, 14], [14, 15], [19, 14], [12, 18]], 'keys');
    L.pickup(at(27, 16)[0], at(27, 16)[1], 'ammo', 6, { ammo: 'shell', id: 'ms' });
    L.pickup(at(28, 13)[0], at(28, 13)[1], 'ammo', 30, { ammo: 'rifle', id: 'mr' });
    for (let i = 0; i < 5; i++) { const [x, z] = at(3 + i * 6, 10); J.makeHangingKeys(L.root, 5, .8, 3.04, r).position.set(x, 0, z); }
    L.locker(at(30, 10)[0], at(30, 10)[1] + .5, Math.PI);
    L.locker(at(2, 9)[0], at(2, 9)[1] - .5, 0);
    LV.log(L, at(19, 3)[0], .82, at(19, 3)[1], 'Yemekhane · 27 Ağustos', ['Aşçı burada, tencerenin başında anahtar sayıyor. On iki, on üç, on dört...', 'Ona kimin sayı söylediğini sorduk. Duvar, dedi.']);
  },
  resume(L, i) {
    if (i >= 1) ['pistol', 'shotgun', 'rifle'].forEach(w => { if (!P.weapons.includes(w)) G.give(w); });
    if (i >= 2) P.limp = 1;
  },
  stages: [
    async (L) => {
      LV.setPos(L.at(3, 9)[0], L.at(3, 9)[1] + 1, -Math.PI / 2);
      A.radio(); await L.wait(.5);
      // 07:30:00, the black box's thirty-nine seconds, heard live on the radio while you fight (printed transcript order)
      { let t39 = 0, ci = 0; const T39 = [[3, () => { J.ui.say('???', 'Kies... Kies... O Algo...', 2.6, 'COMMON'); A.kies({ seg: 'FULL', vol: .7, filter: 'radio', label: 'telsiz · bilinmeyen ses' }); }], [7, () => { J.ui.say('MATEO', 'Ne...', 1.4, 'COMMON'); A.static(.6, .25); }], [9, () => J.ui.say('DARREN', 'Az önce ne oldu?', 2.2, 'COMMON')], [11, () => J.ui.say('JOE', 'Alo? ... Alo?', 2.4, 'COMMON')], [15, () => { J.ui.say('FORREST', 'O bir Gubby miydi? ...Havalandırmada...', 2.6, 'COMMON'); A.static(.5, .2); }], [19, () => J.ui.say('DARREN', 'Karanlık bir şey var, şeye benziyor...', 2.4, 'COMMON')], [24, () => J.ui.say('JOE', 'Case! Silah!', 1.8, 'COMMON')], [39, () => { A.static(.8, .3); J.ui.toast('Kara kutu kaydı burada bitiyor · 07:30:39', 4); }]];
        L.every((dt) => { if (ci >= T39.length) return; t39 += dt; while (ci < T39.length && t39 >= T39[ci][0]) { T39[ci][1](); ci++; } }); }
      await L.say('Mateo O. Algo', 'Case, Kies\'ler peşimde! Cephaneliğin yanındayım... Her yerdeler...', 3);
      A.kiesChant(.6, .4, 3, 1); await L.wait(1.6); A.kiesChant(.5, -.4, 3, .8);
      A.static(1.2, .4);
      await L.say('Case O.', 'Mateo! Geliyorum! Cephaneliği açıyorum!');
      L.obj('Cephaneliğe gir ve silahlan', () => { const r = L.racks.find(([w]) => !P.weapons.includes(w)); return r ? [r[1][0], 1.2, r[1][1] - .3] : null; });
      let took = 0;
      for (const [w, [x, z]] of L.racks) L.interact(x, 1.2, z - .3, J.WPN[w].name + ' al', () => {
        G.give(w); took++; const a = J.WPN[w].ammo; P.ammo[a] += { pistol: 36, shell: 12, rifle: 60 }[a]; A.shot('reload');
        if (took === 1) { L.say('Case O.', 'Silah bende!', 2); A.burst(.4); }
      }, { once: true, r: 2.2 });
      await L.until(() => took >= 3);
      J.ui.toast('1, 2, 3: silahlar · Q: önceki silah · R: şarjör', 4);
    },
    async (L) => {
      L.obj('Koridoru temizle', () => LV.nearestEnemy());
      L.flickAll = true; A.jingle(.7, -.6); A.jingle(.7, .6);
      let kills = 0; const need = 2 + 4 + 5 + 5;
      const sp = (type, cx, cz) => L.spawn(type, ...L.at(cx, cz), { state: 'chase', hunt: true, sight: 40, ttl: 0, onDie: () => { kills++; J.ui.obj('Koridoru temizle (' + kills + '/' + need + ')'); } });
      const swarm = (n, cells) => { for (let i = 0; i < n; i++) { const c = cells[i % cells.length]; sp('kucuk', c[0] + (i % 2), c[1] + ((i >> 1) % 2)); } A.kiesChant(.5, 0, 3, 1.4); };
      await L.wait(1.5); L.flickAll = false;
      swarm(2, [[26, 9]]);
      await L.until(() => kills >= 2);
      swarm(3, [[26, 9], [17, 9]]); sp('keis', 28, 10);
      await L.until(() => kills >= 6);
      G.damage(14); P.limp = 1; P.shake = .5;
      await L.say('Case O.', 'Ah! Bacağım! Kıyafet yırtıldı... bir çizik. Sadece bir çizik, devam.', 3);
      swarm(4, [[20, 9], [25, 9], [3, 9], [13, 9]]); sp('keis', 2, 9);
      await L.until(() => kills >= 11);
      sp('keis', 29, 9); sp('keis', 13, 9); sp('kucuk', 25, 9); sp('kucuk', 21, 10); sp('kucuk', 8, 9);
      await L.until(() => kills >= need);
      await L.say('Case O.', 'Temiz. Şimdilik. Mateo! Mateo, beni duyuyor musun?');
      await L.say('Mateo O. Algo?', '...kargo... kargo bölümü... anahtarı geri istiyorlar...', 3);
    },
    async (L) => {
      P.limp = 1;
      L.obj('Mateo\'yu bul (kargo bölümü)', [L.helmet[0], .6, L.helmet[1]]);
      let ok = false;
      L.interact(L.helmet[0], .4, L.helmet[1], 'Kask', () => { ok = true; }, { once: true, r: 2.2 });
      await L.until(() => ok);
      await L.say('Case O.', 'Bu Mateo\'nun kaskı. İçinde bir anahtar... Joe\'nun fırlatma gecesi kargodan aldığı anahtarın aynısı.');
      await L.say('Case O.', 'Mateo yok. Sadece kask.');
      A.boom(.6); A.stinger(.6);
      const [bx, bz] = L.at(15, 13);
      const boss = L.spawn('kilit', bx, bz, { state: 'chase', hunt: true, sight: 40, drop: false });
      L.obj('Kargodaki dev Keis\'i (Asma Kilit) durdur', () => boss.alive ? [boss.x, 2, boss.z] : null);
      let t = 0;
      L.every((dt) => { if (!boss.alive) return; t += dt; if (t > 9) { t = 0; if (G.ens.filter(e => e.alive).length < 4) { const [x, z] = L.at(J.pick([7, 23]), J.pick([12, 19])); L.spawn('kucuk', x, z, { state: 'chase', hunt: true, sight: 40 }); } } });
      for (const [cx, cz] of [[7, 12], [23, 19], [7, 19]]) L.pickup(...L.at(cx, cz), 'ammo', 0, { ammo: J.pick(['pistol', 'shell', 'rifle']) });
      await L.until(() => !boss.alive);
      await L.wait(1.5);
    },
    async (L) => {
      P.limp = 1;
      await L.say('Parappa', 'Case! Burası Parappa. Kapsül hangarındayız. Marşları birisi sökmüş, arıyorum!');
      await L.say('Parappa', 'Forrest Kapsül 1\'le çıktı, sonra sesi kesildi. Case, çabuk gel!');
      L.unlock(L.doors.findIndex(d => d.locked));
      L.obj('Kaçış kapsüllerine git (doğu kapısı)', L.at(32, 10));
      const [px, pz] = L.at(32, 10);
      for (let i = 0; i < 3; i++) L.spawn('kucuk', ...L.at(24 + i, 9), { state: 'chase', hunt: true, sight: 40 });
      await L.until(() => Math.hypot(P.x - px, P.z - pz) < 2.5);
    },
    async (L) => { if (J.RELIC_TWO) await J.RELIC_TWO(L); }
  ]
};
const PODS = LV.carve(34, 24, (c) => {
  c.rect(8, 2, 25, 11, 'P');                          // pod bay
  c.rect(4, 13, 29, 14, '.'); c.set(12, 12, 'D'); c.set(21, 12, 'D');  // corridor
  c.rect(2, 16, 9, 21, 'e'); c.set(5, 15, 'D');        // engine room
  c.rect(13, 16, 19, 21, 's'); c.set(16, 15, 'D');     // storage
  c.rect(23, 16, 31, 22, 'r'); c.set(26, 15, 'D');     // reactor
  c.lights(8, 2, 25, 11, 4); c.lights(4, 13, 29, 13, 4, 1); c.lights(2, 16, 9, 21, 3); c.lights(13, 16, 19, 21, 3); c.lights(23, 16, 31, 22, 3);
  for (let z = 4; z <= 9; z++) { c.set(7, z, 'W'); c.set(26, z, 'W'); for (let x = 0; x <= 6; x++) c.set(x, z, ' '); for (let x = 27; x <= 33; x++) c.set(x, z, ' '); }
});
const buildPods = (L) => {
  LV.env({ fog: [0x050506, 6, 50], hemi: [0x34383e, 0x0c0c0c, .2] });
  LV.sky(L, {}); LV.europaSky(L);
  L.grid(PODS, Object.assign({}, LV.stationZones, {
    P: { floor: 'floor', wall: 'hull', ceil: 'dark', h: 8, li: 1.5, ld: 20, trim: 'hazard' },
    e: { floor: 'grate', wall: 'rust', ceil: 'dark', h: 3.6, lc: 0xffd090, flick: true },
    s: { floor: 'floor', wall: 'panel', ceil: 'dark', h: 3.2 },
    r: { floor: 'grate', wall: 'dark', ceil: 'dark', h: 4, lc: 0xff3020, li: 1.2 }
  }), {}); LV.dress(L, { pipes: '.erP', seed: 66 });
  L.surf = () => 'metal';
  const r = J.seed(606), at = (a, b) => L.at(a, b);
  L.pods = [];
  for (let i = 0; i < 3; i++) {
    const [x, z] = at(11 + i * 5, 2); const p = J.makePod(i + 1); L.place(p, x, z + 1.3, 0);
    p.userData.col = J.addCol(x - 1.5, z - 1.25, x + 1.5, z + 3.0, -1, 3.2);
    LV.panel(L, ['KAPSÜL ' + (i + 1)], x, 3.6, z - 1.19, 0, 1.4, .4, { tw: 96, th: 22, bg: '#d4a41e', fg: '#111', size: 15 });
    L.pods.push({ x, z: z + 3.7, g: p });
  }
  for (let i = 0; i < 3; i++) J.cyl(.6, .6, 3.6, 8, J.col(0x5a4a3a), at(3 + i * 2, 17)[0], 1.8, at(3 + i * 2, 17)[1] - .6, L.root);
  J.addCol(at(3, 17)[0] - .7, at(3, 17)[1] - 1.3, at(7, 17)[0] + .7, at(3, 17)[1] + .1, -1, 4);
  L.solid(J.prop.console(L.root), at(8, 20)[0], at(8, 20)[1], 1.4, .6, 1.5, -Math.PI / 2);
  for (const [cx, cz] of [[14, 18], [18, 18], [14, 21], [18, 20]]) L.solid(J.prop.crate(L.root, 1.3, 1.2, 1.3), ...at(cx, cz), 1.3, 1.3, 1.2);
  J.cyl(1.4, 1.4, 4, 10, J.M('reac', { color: 0x401010, emissive: 0x501008, spec: 0xff6040, shin: 30 }), at(27, 19)[0], 2, at(27, 19)[1], L.root);
  J.addCol(at(27, 19)[0] - 1.4, at(27, 19)[1] - 1.4, at(27, 19)[0] + 1.4, at(27, 19)[1] + 1.4, -1, 4);
  L.light(at(27, 19)[0], 3, at(27, 19)[1], 0xff3010, 1.6, 14, { always: true, flick: true });
  LV.scatter(L, r, [[10, 6], [20, 8], [15, 4], [6, 13], [27, 14], [16, 19]], 'keys');
  L.locker(at(4, 13)[0] - .5, at(4, 13)[1], Math.PI / 2);
  L.locker(at(25, 10)[0] + .5, at(25, 10)[1], -Math.PI / 2);
  LV.panel(L, ['TAHLİYE: 3 KAPSÜL × 1 KİŞİ', 'PERSONEL: 238', 'KALAN: ...'], at(8, 6)[0] - 1.2, 2.2, at(8, 6)[1], Math.PI / 2, 2.4, 1, { size: 15 });
};
const T4B = {
  crew: 'parappa', cam: 5, date: '29.08.2011', clock: [7, 29, 40], amb: 'station', place: 'Europa İstasyonu · kapsül hangarı',
  card: ['KASET 4 · BÖLÜM 2', 'Kaçış Kapsülleri', 'Parappa · Makine mühendisi', '29 Ağustos 2011 · 07:29 · kapsül hangarı'],
  build(L) {
    buildPods(L);
    const at = (a, b) => L.at(a, b);
    L.breakable(at(16, 16)[0], at(16, 16)[1], 2.4, .8, 3.2, 90, 'rust');
    L.pickup(at(24, 3)[0], at(24, 3)[1], 'gold', 1, { id: 'gold4' });
    L.pickup(at(9, 10)[0], at(9, 10)[1], 'ammo', 24, { ammo: 'pistol', id: 'a1' });
    L.pickup(at(29, 13)[0], at(29, 13)[1], 'med', 40, { id: 'm1' });
    L.pickup(at(19, 21)[0], at(19, 21)[1], 'weapon', 1, { w: 'shotgun', ammoAmt: 12, id: 'wsg' });
    L.parts = [['Ateşleme bobini', at(3, 20), 'p1'], ['Kontrol kartı', at(16, 20), 'p2'], ['Yakıt hücresi', at(30, 17), 'p3']];
    L.forrest = LV.npc(L, 'forrest', L.pods[0].x, L.pods[0].z - .2, 0, { look: true, helmet: true, helmetOff: true });
    LV.log(L, at(20, 9)[0], .02, at(20, 9)[1], 'İstasyon müdürü · son kayıt', ['Kırk bir kişi buradaydık. Kapsülleri açamadık. Marş motorları yoktu.', 'Biri hepsini sökmüş ve depoya, makine dairesine, reaktöre saklamış.', 'Anahtarlar biz kaçalım istemiyor.']);
  },
  setup(L) { G.give('cutter'); G.give('pistol'); P.ammo.pistol = 36; },
  stages: [
    async (L) => {
      LV.setPos(L.at(16, 10)[0], L.at(16, 10)[1], 0);
      await L.say('Forrest Waldron', 'Parappa, Kapsül 1\'deyim. Marş motoru yok, ateşleme ölü.', 3);
      await L.say('Parappa', 'Biri sökmüş. Üç parça lazım: makine dairesi, depo, reaktör. Bul, getiriyorum.');
      await L.say('Forrest Waldron', 'Acele et. Gövdeye bir şeyler vuruyor.', 2.5);
      LV.knock(L.pods[0].x, L.pods[0].z - 3, 5);
    },
    async (L) => {
      const n = () => L.parts.filter(p => L.flags[p[2]]).length;
      const upd = () => L.obj('Marş motoru parçalarını bul (' + n() + '/3) · makine dairesi, depo, reaktör', () => LV.nearestPick(L, 'part'));
      upd();
      for (const [name, [x, z], id] of L.parts) L.pickup(x, z, 'part', 1, { id, onTake: () => { L.flags[id] = 1; J.ui.toast(name + ' alındı', 2.5); upd(); } });
      J.ui.toast('Depo kapısı enkazla kapalı: plazma kesiciyle (1) kes · mermisi sınırsız', 5);
      L.spawn('keis', ...L.at(5, 19), { sight: 14 });
      L.spawn('keis', ...L.at(20, 13), { patrol: [L.at(6, 13), L.at(28, 14), L.at(16, 8)], sight: 16 });
      L.spawn('kilit', ...L.at(28, 21), { sight: 12 });
      L.spawn('kucuk', ...L.at(15, 19), {}); L.spawn('kucuk', ...L.at(26, 17), {}); L.spawn('kucuk', ...L.at(8, 17), {});
      await L.until(() => n() >= 3);
      await L.say('Parappa', 'Hepsi bende. Forrest, geliyorum!');
    },
    async (L) => {
      const pod = L.pods[0];
      L.obj('Marş motorunu Kapsül 1\'e tak (Forrest)', [pod.x, 1.4, pod.z - .6]);
      let ok = false;
      L.interact(pod.x, 1.4, pod.z - .6, 'Marş motorunu tak (basılı tut)', () => { ok = true; }, { hold: 3, r: 2.6 });
      await L.until(() => ok);
      A.boom(.4); await L.wait(.5);
      await L.say('Parappa', 'Motor çalıştı! Çalıştı Forrest!', 2.5);
      await L.say('Forrest Waldron', 'Teşekkürler dostum. Siz de hemen arkamdan gelin.', 3);
      await L.forrest.go(pod.x, pod.z - 1.6, 1.4); L.forrest.hide();
      await LV.cine(L, true);
      J.cam.position.set(pod.x + 5, 2.4, pod.z + 6); J.cam.lookAt(pod.x, 1.5, pod.z - 2);
      A.door(.6); A.boom(.8); P.shake = 1;
      pod.g.userData.col.on = false;
      for (let i = 0; i < 120; i++) { pod.g.position.z -= i * .004; pod.g.position.y += .012; await L.wait(1 / 60); }
      pod.g.visible = false;
      await L.say('Forrest Waldron', 'Burası Forrest Waldron, Odyssey 9. Çıktım. Kim duyuyorsa... Europa İstasyonu düştü.', 4);
      await L.say('Forrest Waldron', 'Bir şey var... kapsülün üstünde. Camda bir yüz. Şıngırtı...', 3);
      A.kiesChant(.5, .3, 3, .9);
      await L.say('Forrest Waldron', 'Hayır, hayır, hayır...', 2);
      A.static(3, .6); L.glitch = .7;
      await L.wait(2.5); L.glitch = 0;
      await L.say('Forrest Waldron', 'O bir Gubby miydi? ...Havalandırmada...', 2.6);
      A.static(1, .3);
      J.ui.toast('Kapsül 1 · iletişim kesildi · 07:30:15', 3.5);
      await LV.cine(L, false);
      LV.setPos(pod.x, pod.z + 2, Math.PI);
      await L.say('Parappa', 'Forrest? ...Forrest!', 2.5);
      await L.say('Parappa', 'İstasyon tamamen sessiz.', 2.5);
    },
    async (L) => {
      await L.say('Parappa', 'Kapsül 2. Kendi ateşlemesi var ama ısınması lazım. Elle başlatacağım.');
      const pod = L.pods[1];
      L.obj('Kapsül 2\'nin ateşlemesini başlat', [pod.x, 1.4, pod.z - .6]);
      let ok = false;
      L.interact(pod.x, 1.4, pod.z - .6, 'Ateşlemeyi başlat (basılı tut)', () => { ok = true; }, { hold: 2.5, r: 2.6 });
      await L.until(() => ok);
      A.boom(1); P.shake = 1.5; L.glitch = .5; A.kiesChant(.9, 0, 3, .5);
      const [bx, bz] = L.at(16, 7);
      const hole = new THREE.Mesh(new THREE.CircleGeometry(3.2, 12), J.M('hole', { basic: true, po: true, color: 0x050000 })); hole.rotation.x = -Math.PI / 2; hole.position.set(bx, .05, bz); L.root.add(hole);
      const boss = L.spawn('ana', bx, bz, { drop: false, scale: .78, state: 'script' }); boss.cd = 999;
      boss.y = -9; L.every((dt) => { if (boss.y < -4) boss.y = Math.min(-4, boss.y + dt * 2); });
      await L.wait(2);
      await L.say('Parappa', 'Yerden bir şey çıkıyor... dev bir anahtar...', 3);
      await L.say('Parappa', 'Case! Kapsül hangarına gel! Kapsül 2 ısınıyor, beni koru!', 3);
      await J.ui.fade(1, 1.2);
    }
  ]
};
const T4C = {
  crew: 'case', cam: 4, date: '29.08.2011', clock: [7, 31, 0], amb: 'armory', place: 'Europa İstasyonu · kapsül hangarı',
  card: ['KASET 4 · BÖLÜM 3', 'Tek Kurtulan', 'Case O.', '29 Ağustos 2011 · 07:31 · kapsül hangarı'],
  build(L) {
    buildPods(L);
    L.pods[0].g.visible = false; L.pods[0].g.userData.col.on = false;
    L.pickup(L.at(9, 10)[0], L.at(9, 10)[1], 'ammo', 30, { ammo: 'rifle', id: 'c1' });
    L.pickup(L.at(24, 10)[0], L.at(24, 10)[1], 'ammo', 12, { ammo: 'shell', id: 'c2' });
    L.pickup(L.at(16, 11)[0], L.at(16, 11)[1], 'med', 40, { id: 'c3' });
    L.par = LV.npc(L, 'parappa', L.pods[1].x + 1.2, L.pods[1].z - .3, Math.PI, { look: true });
  },
  setup(L) { ['pistol', 'shotgun', 'rifle'].forEach(w => G.give(w)); P.ammo.pistol = 36; P.ammo.shell = 12; P.ammo.rifle = 60; P.limp = 1; },
  resume(L) { P.limp = 1; },
  stages: [
    async (L) => {
      const pod = L.pods[1];
      LV.setPos(L.at(12, 13)[0], L.at(12, 13)[1], 0);
      A.boom(1); P.shake = 1; A.kiesChant(.8, 0, 3, .5);
      const [bx, bz] = L.at(16, 7);
      const hole = new THREE.Mesh(new THREE.CircleGeometry(3.2, 12), J.M('hole', { basic: true, po: true, color: 0x050000 })); hole.rotation.x = -Math.PI / 2; hole.position.set(bx, .05, bz); L.root.add(hole);
      const boss = L.spawn('ana', bx, bz, { drop: false, scale: .78, spawner: (b, dt) => { b.sp = (b.sp || 0) + dt; if (b.sp > 9) { b.sp = 0; b.batch = Math.min(3, (b.batch || .5) * 2); A.kiesChant(.7, 0, 3, 1.4); const room = (({ easy: 3, normal: 5, hard: 8 })[J.set.diff] || 5) - G.ens.filter(e => e.alive && e.type === 'kucuk').length; for (let k = 0; k < Math.min(b.batch, room); k++) { const a = Math.random() * 6.28; L.spawn('kucuk', b.x + Math.sin(a) * 4, b.z + Math.cos(a) * 4, { state: 'chase', hunt: true, sight: 40 }); } } } });
      J.addCol(bx - 1.4, bz - 1.4, bx + 1.4, bz + 1.4, -1, 9).noRay = true;
      boss.y = -6; L.every((dt) => { if (boss.y < 0) boss.y = Math.min(0, boss.y + dt * 3); });
      L.light(bx, 2, bz, 0xff2010, 1.6, 18, { always: true });
      L.boss = boss;
      await L.say('Case O.', 'Parappa! Geldim! Bacağım berbat ama geldim!', 2.5);
      await L.say('Parappa', 'Yüzüne ateş et! Kapsül ısınana kadar dayan!', 2.5);
      let t = ({ easy: 45, normal: 60, hard: 75 })[J.set.diff] || 60;
      J.ui.toast('Yüzü parladığında ateş et: o an iki kat hasar alır. Turuncu halka gelince zıpla, sarı işaretlerden ve kırmızı çizgiden çekil.', 6);
      L.obj('Kapsül 2 ısınana kadar dayan · ' + t + ' sn', () => boss.alive && boss.y > -1 ? [boss.x, 6.5, boss.z] : null);
      const drops = [[10, 9], [22, 9], [16, 11], [9, 5], [24, 5]];
      let dropT = 0;
      await new Promise(res => L.every((dt) => {
        if (t <= 0) return; t -= dt; dropT += dt;
        J.ui.obj('Kapsül 2 ısınana kadar dayan · ' + Math.ceil(t) + ' sn' + (boss.alive ? '' : ' · Ana Anahtar düştü'));
        if (dropT > 12) { dropT = 0; const [x, z] = L.at(...J.pick(drops)); L.pickup(x, z, J.pick(['ammo', 'ammo', 'med']), 0, { ammo: J.pick(['pistol', 'rifle', 'shell']) }); }
        if (t <= 0) res();
      }));
      L.obj('', null);
    },
    async (L) => {
      const pod = L.pods[1];
      G.ens.forEach(e => { if (e.type === 'kucuk' && e.alive) e.die(); });
      if (L.boss && L.boss.alive) L.boss.cd = 99;
      await L.say('Parappa', 'Hazır. Ama bu kapsül tek kişilik, motor zor dayanıyor.', 3);
      await L.say('Case O.', 'Ne yapıyoruz Parappa?', 2);
      const ch = await G.choose('Kapsüle kim binecek?', ['Ben binerim, Parappa kapağı tutsun', 'İkimiz birlikte binelim']);
      await LV.cine(L, true);
      L.ending = ch === 0 ? 'A' : 'B';
      J.cam.position.set(pod.x + 4, 2.2, pod.z + 5); J.cam.lookAt(pod.x, 1.5, pod.z - 1);
      if (ch === 0) {
        await L.say('Parappa', 'Sen bin. Biri bu kaydı dışarı çıkarmalı. Al, kaskımı da götür; her şey içinde. Ben kapağı tutarım.', 4.5);
        await L.say('Case O.', 'Parappa... tamam. Seni unutmayacağım.', 3);
        J.cam.position.set(pod.x, 1.6, pod.z - 1.2); J.cam.lookAt(pod.x, 1.6, pod.z + 4);
        A.door(.6); await L.wait(.8);
        await L.say('Parappa', 'Kapağı kapatıyorum. Burası Parappa. Kaskım sende, Case. Onlar... kapıdalar.', 3.5);
        await L.wait(.8);
      } else {
        await L.say('Parappa', 'Sığarız. Sığmak zorundayız.', 2.5);
        J.cam.position.set(pod.x, 1.5, pod.z - .8); J.cam.lookAt(pod.x, 1.5, pod.z + 4);
        A.door(.6); A.boom(.8); P.shake = 1;
        await L.say('Case O.', 'Motor çalışıyor! Çalışıyor!', 2);
        await L.wait(1.5);
        await L.say('Parappa', 'Hayır, hayır... basınç düşüyor... fazla ağırız...', 2.5);
      A.boom(.6);
      await L.say('Parappa', 'Ben iniyorum. Al, kaskımı götür. Biri bu kaydı dışarı çıkarmalı.', 3.5);
      await L.say('Case O.', 'Parappa!', 1.4);
      A.door(.6);
      }
      A.static(3, .6); L.glitch = 1; await J.ui.fade(1, .3);
      L.glitch = 0; J.post.uTint.value.set(1, 1, 1);
      await LV.cine(L, false);
    }
  ]
};
J.LATER.push({ n: 4, title: 'Cephanelik ve Kapsüller', date: '02.11.2011 · 01:45', place: 'Europa İstasyonu', parts: [T4A, T4B, T4C] });
})();
