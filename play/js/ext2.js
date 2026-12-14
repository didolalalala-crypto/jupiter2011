'use strict';
/* Tapes 15–20 of the twenty-tape cut, written into the gaps of the timeline:
   Io (9 May), the Great Red Spot and the D-3 probe (3 Aug), Ganymede (7 Aug), night watch (11 Aug),
   aerobraking in Jupiter's upper atmosphere (26 Aug), quarantine (Feb 2012).
   Also J.steer: the steering minigame used by the aerobrake and by Pod 2's re-entry. */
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
const unlockAll = (L) => L.doors.forEach((d, i) => { if (d.locked) L.unlock(i); });
const dim = (L, k) => { for (const l of L.lights) if (!l.always) l.i *= k; };
const shipLight = (L, k = 1) => { LV.env({ fog: [0x07080c, 10, 70], hemi: [0x8a94a8, 0x202024, .8 * k] }); for (const l of L.lights) if (!l.always) l.i *= 1.25; };

/* ---------------------------------------------------------------------
   J.steer · keep the marker in the moving green box with A/D and W/S.
   The pod shakes, rolls and turns with you. Progress only drains slowly when you slip out.
   --------------------------------------------------------------------- */
J.steer = (L, o = {}) => new Promise(res => {
  const cv = document.createElement('canvas'); cv.width = 320; cv.height = 240;
  cv.style.cssText = 'position:fixed;left:50%;top:47%;transform:translate(-50%,-50%);width:min(58vw,66vh);image-rendering:pixelated;pointer-events:none;z-index:30';
  document.body.appendChild(cv); const x = cv.getContext('2d');
  const need = (o.secs || 9) * (({ easy: .7, normal: 1, hard: 1.25 })[J.set.diff] || 1), tol = .3 * Math.min(1.5, RT.tol());
  let px = .55, py = -.35, vx = 0, vy = 0, prog = 0, best = 0, t = 0, done = false, thudT = 0;
  const y0 = P.yaw, p0 = P.pitch; P.frozen = true;
  const iv = setInterval(() => { if (G.L !== L) kill(); else cv.style.display = G.paused ? 'none' : ''; }, 200);
  const kill = () => { if (cv.parentNode) cv.remove(); clearInterval(iv); };
  const X = (v) => 160 + v * 132, Y = (v) => 124 + v * 92;
  L.every((dt) => {
    if (done) return;
    t += dt; const turb = o.turb || 1;
    const tx = Math.sin(t * .37) * .42 + Math.sin(t * .93 + 1) * .14, ty = Math.cos(t * .31) * .3;
    vx += (Math.sin(t * 1.7) * .7 + (Math.random() - .5) * 2.4) * dt * turb; vy += (Math.cos(t * 1.3) * .5 + (Math.random() - .5) * 2.4) * dt * turb;
    const k = J.keys, acc = 2.7 * dt;
    if (k.KeyA || k.ArrowLeft) vx -= acc; if (k.KeyD || k.ArrowRight) vx += acc; if (k.KeyW || k.ArrowUp) vy -= acc; if (k.KeyS || k.ArrowDown) vy += acc;
    if (J.set.diff === 'easy') { vx += (tx - px) * dt * .9; vy += (ty - py) * dt * .9; }
    vx *= Math.pow(.25, dt); vy *= Math.pow(.25, dt);
    px = J.clamp(px + vx * dt * 1.5, -1, 1); py = J.clamp(py + vy * dt * 1.5, -1, 1);
    const dx = px - tx, dy = py - ty, inside = Math.abs(dx) < tol && Math.abs(dy) < tol;
    prog = inside ? prog + dt : Math.max(0, prog - dt * .3); if (L.autoOn) prog = need; best = Math.max(best, prog);
    P.yaw = y0 + dx * .12; P.pitch = p0 - dy * .07; P.roll = dx * .25;
    P.shake = Math.max(P.shake || 0, (o.shake || .25) + Math.hypot(dx, dy) * .3);
    thudT -= dt; if (thudT <= 0) { thudT = .25 + Math.random() * .6; A.thud(.06 + Math.random() * .12); }
    if (o.onFrame) o.onFrame(best / need, inside, dt);
    // the HUD: corner brackets, the corridor box, the marker, the bar
    x.clearRect(0, 0, 320, 240);
    x.strokeStyle = 'rgba(232,226,208,.55)'; x.lineWidth = 2;
    for (const [a, b, c, d] of [[6, 22, 1, 1], [314, 22, -1, 1], [6, 212, 1, -1], [314, 212, -1, -1]]) { x.beginPath(); x.moveTo(a, b + d * 16); x.lineTo(a, b); x.lineTo(a + c * 16, b); x.stroke(); }
    const bw = tol * 132, bh = tol * 92, col = inside ? '#40ff70' : '#ffb040';
    x.strokeStyle = col; x.lineWidth = 2; x.strokeRect(X(tx) - bw, Y(ty) - bh, bw * 2, bh * 2);
    x.fillStyle = inside ? 'rgba(64,255,112,.12)' : 'rgba(255,176,64,.08)'; x.fillRect(X(tx) - bw, Y(ty) - bh, bw * 2, bh * 2);
    x.strokeStyle = '#f0ead8'; x.beginPath(); x.arc(X(px), Y(py), 7, 0, 7); x.moveTo(X(px) - 13, Y(py)); x.lineTo(X(px) - 4, Y(py)); x.moveTo(X(px) + 4, Y(py)); x.lineTo(X(px) + 13, Y(py)); x.moveTo(X(px), Y(py) - 13); x.lineTo(X(px), Y(py) - 4); x.moveTo(X(px), Y(py) + 4); x.lineTo(X(px), Y(py) + 13); x.stroke();
    RT.font(x, 10, '#e8e2d0'); x.fillText(T(...(o.title || ['ENTRY ANGLE', 'GİRİŞ AÇISI'])), 10, 4);
    x.fillStyle = 'rgba(0,0,0,.55)'; x.fillRect(10, 222, 300, 9); x.fillStyle = col; x.fillRect(11, 223, 298 * Math.min(1, prog / need), 7);
    RT.font(x, 9, '#e8e2d0'); x.fillText(T('A/D · W/S: steer. Keep the marker in the box.', 'A/D · W/S: yönlendir. İşareti kutuda tut.'), 10, 208);
    if (prog >= need) { done = true; P.frozen = false; P.roll = 0; P.shake = 0; P.yaw = y0; P.pitch = p0; kill(); res(); }
  });
});

/* ---------- Io ---------- */
const ioTex = () => {
  if (J._tex.io) return J._tex.io;
  const c = document.createElement('canvas'); c.width = 512; c.height = 256; const x = c.getContext('2d'), r = J.seed(509); x.scale(2, 2);
  x.fillStyle = '#d8c060'; x.fillRect(0, 0, 256, 128);
  const cols = ['#e8d880', '#c89a40', '#f0e8b0', '#a86a30', '#b8b070', '#e0b050'];
  for (let i = 0; i < 160; i++) { x.globalAlpha = .45; x.fillStyle = cols[i % cols.length]; x.beginPath(); x.ellipse(r() * 256, r() * 128, 2 + r() * 12, 2 + r() * 7, r() * 3, 0, 7); x.fill(); }
  x.globalAlpha = 1;
  for (let i = 0; i < 28; i++) { const px = r() * 256, py = 12 + r() * 104; x.strokeStyle = 'rgba(190,60,30,.65)'; x.lineWidth = 1.5; x.beginPath(); x.arc(px, py, 4 + r() * 7, 0, 7); x.stroke(); x.fillStyle = '#2a1a10'; x.beginPath(); x.arc(px, py, 1.5 + r() * 2.5, 0, 7); x.fill(); }
  x.fillStyle = 'rgba(240,240,230,.3)'; x.fillRect(0, 0, 256, 9); x.fillRect(0, 119, 256, 9);
  return (J._tex.io = J.smoothTex(c));
};
J.makeIo = (r = 40) => {
  const g = new THREE.Group();
  g.add(new THREE.Mesh(new THREE.SphereGeometry(r, 44, 30), new THREE.MeshBasicMaterial({ map: ioTex(), fog: false })));
  const pl = new THREE.Mesh(new THREE.SphereGeometry(r * .3, 16, 8, 0, Math.PI * 2, 0, Math.PI / 2), new THREE.MeshBasicMaterial({ color: 0xdfe6ff, transparent: true, opacity: .3, fog: false, depthWrite: false }));
  pl.position.set(0, r * .97, 0); pl.scale.set(1.4, 1.2, 1.4); g.add(pl); g.userData.plume = pl;
  return g;
};
J.P_IO = {
  crew: 'case', cam: 5, date: '09.05.2011', clock: [16, 5], amb: 'ship', place: 'Odyssey 9',
  cardT: [['Io', 'Io'], ['Case O. · Commander', 'Case O. · Komutan'], ['9 May 2011 · Io flyby, 900 km', '9 Mayıs 2011 · Io yakın geçişi, 900 km']],
  helpT: ['Io flyby. Go to the observation deck (through the airlock, south). When the hull is hit, follow the hiss to the leak in the greenhouse and patch it, then go back to Darren.', 'Io yakın geçişi. Gözlem güvertesine git (hava kilidinden güneye). Gövde vurulunca ıslık sesini takip edip seradaki sızıntıyı bul ve yamala, sonra Darren\'ın yanına dön.'],
  bridge: ['9 May. Io, Jupiter\'s volcanic moon. We pass it at nine hundred kilometres.', '9 Mayıs. Jüpiter\'in yanardağlı uydusu Io. Dokuz yüz kilometreden geçiyoruz.'],
  build(L) {
    LV.buildShip(L, { calm: true, sky: { jup: [-520, 6, 14, 170] } }); shipLight(L, 1.2);
    unlockAll(L);
    const at = (a, b) => L.at(a, b);
    L.light(at(2, 5)[0] + 1.5, 2.6, at(2, 5)[1], 0xcfe0ff, 1.3, 10, { always: true });
    L.io = J.makeIo(52); L.io.position.set(at(24, 13)[0] + 40, -6, 190); L.root.add(L.io);
    L.every((dt) => { L.io.rotation.y += dt * .01; L.io.userData.plume.material.opacity = .26 + Math.sin(J.T * .8) * .05; });
    L.forrest = LV.npc(L, 'forrest', at(2, 5)[0] + .3, at(2, 5)[1], -Math.PI / 2, { mode: 'sit', y: -.26 });
    L.darren = LV.npc(L, 'darren', ...at(24, 15), 0, { look: true });
    L.mateo = LV.npc(L, 'mateo', at(21, 3)[0] - .2, at(21, 3)[1] + .2, -Math.PI / 2, { look: true });   // out of Parappa's way
    L.joe = LV.npc(L, 'joe', ...at(24, 2), Math.PI, { look: true });
    // Parappa's greenhouse: a row of potted flowers under the north wall; when the hull is holed he carries them out of the draught
    L.parappa = LV.npc(L, 'parappa', at(19, 3)[0] + .4, at(19, 3)[1] - .3, Math.PI, { look: true });
    { const potM = J.col(0xb5562a, { spec: 0x332211, shin: 8 }), soil = J.col(0x3a2a1c), stemM = J.col(0x3f7a2a), cols = [0xe8d040, 0xd84a6a, 0xf0f0e8, 0x9a5ad8, 0xe88a30, 0xd84a6a];
      L.pots = cols.map((c, i) => {
        const g = new THREE.Group(); L.root.add(g);
        J.cyl(.13, .1, .22, 8, potM, 0, .11, 0, g); J.cyl(.115, .115, .02, 8, soil, 0, .21, 0, g);
        const st = new THREE.Group(); st.position.y = .22; g.add(st);
        J.box(.025, .34, .025, stemM, 0, .17, 0, st);
        for (const [lx, ly, a] of [[-.06, .12, .6], [.06, .2, -.6]]) J.box(.1, .015, .05, stemM, lx, ly, 0, st).rotation.z = a;
        const fl = J.M('flw' + c, { color: c, emissive: c, ei: .15 });
        for (let k = 0; k < 5; k++) { const a = k / 5 * Math.PI * 2; J.box(.06, .02, .06, fl, Math.cos(a) * .05, .35, Math.sin(a) * .05, st); }
        J.box(.04, .03, .04, J.col(0x5a3a10), 0, .36, 0, st);
        g.position.set(at(19, 1)[0] - .2 + i * .48, 0, at(19, 1)[1] - .55); g.userData.st = st; g.userData.ph = Math.random() * 6;
        g.userData.dest = [at(17, 3)[0] - .5 + (i % 3) * .48, at(17, 3)[1] + .35 + (i / 3 | 0) * .45];
        return g;
      });
      // the draught bends every stem toward the hole; once it starts, they never quite straighten again
      L.lean = 0;
      L.every((dt) => {
        if (L.leaking) L.lean = Math.min(.55, L.lean + dt * .8);
        const n = L.parappa;
        for (const g of L.pots) {
          if (g.userData.carry) { g.position.set(n.x + Math.sin(n.yaw) * .36, .72, n.z + Math.cos(n.yaw) * .36); g.userData.st.rotation.x = 0; continue; }
          g.userData.st.rotation.x = -L.lean * (L.leaking ? 1 : .6) + (L.leaking ? Math.sin(J.T * 9 + g.userData.ph) * .06 : 0);
        }
      });
      L.rescue = async () => {
        const n = L.parappa; n.look = false;
        for (const g of L.pots) {
          if (L.dead) return;
          await n.go(g.position.x, g.position.z + .5, 2.4); n.yaw = Math.PI; await L.wait(.3); if (L.dead) return;
          g.userData.carry = true; A.clip(.12);
          const [dx, dz] = g.userData.dest; await n.go(dx, dz - .5, 2.0); if (L.dead) return;
          n.yaw = 0; await L.wait(.2); g.userData.carry = false; g.position.set(dx, 0, dz); A.clip(.1); await L.wait(.25);
        }
        n.look = true; L.rescued = true;
      };
    }
    // the leak: high on the greenhouse's north wall
    L.leak = [at(20, 1)[0], 1.7, at(20, 1)[1] - CS / 2 + .15];
    L.patch = J.box(.5, .5, .04, J.M('patchY', { tex: 'hazard' }), L.leak[0], L.leak[1], L.leak[2] + .02, L.root); L.patch.visible = false;
    L.motes = []; for (let i = 0; i < 26; i++) { const m = J.box(.03, .03, .03, J.M('mote', { basic: true, color: 0xf0f0f0 }), 0, -50, 0, L.root); L.motes.push({ m, k: Math.random() }); }
    L.press = 101; L.leaking = false;
    L.every((dt) => {
      if (!L.leaking) { for (const o of L.motes) o.m.position.y = -50; return; }
      L.press = Math.max(71, L.press - dt * .55);
      const [lx, ly, lz] = L.leak;
      for (const o of L.motes) { o.k += dt * .5; if (o.k > 1) o.k = 0; const s = o.k; o.m.position.set(lx + (1 - s) * Math.sin(o.k * 40) * 2.2, ly - (1 - s) * .9, lz + (1 - s) * 2.4); }
      L.hissT = (L.hissT || 0) - dt;
      if (L.hissT <= 0) { L.hissT = .45; const [v, p] = A.at(lx, lz, 26); A.nz(.5, .03 + v * .2, 5200, .8, p, 'highpass'); }
      if (L.objBase) J.ui.obj(T(...L.objBase) + ' · ' + L.press.toFixed(1) + ' kPa');
    });
  },
  stages: [
    async (L) => {
      LV.setPos(L.at(3, 6)[0] + .9, L.at(3, 6)[1] + .4, Math.PI / 2 + .25);
      await radio(L, 'forrest', 'Io in ten minutes. Closest approach nine hundred kilometres. Darren\'s already in the observation deck with the camera.', 'Io\'ya on dakika. En yakın geçiş dokuz yüz kilometre. Darren kamerayla gözlem güvertesinde bile.');
      await radio(L, 'darren', 'Case, come and see this. Pele is erupting. The plume is three hundred kilometres high.', 'Case, gel de bak. Pele patlıyor. Duman üç yüz kilometre yükseğe çıkıyor.');
      const [ox, oz] = L.at(24, 13); await walkTo(L, 'Go to the observation deck (through the airlock)', 'Gözlem güvertesine git (hava kilidinden geç)', ox, oz, 2.6);
    },
    async (L) => {
      toast('Io fills the south window: yellow, orange and black, like burnt sulphur. A pale umbrella of gas stands on its edge.', 'Io güney penceresini dolduruyor: sarı, turuncu ve siyah, yanmış kükürt gibi. Kenarında soluk bir gaz şemsiyesi duruyor.', 5);
      await say(L, 'darren', 'Four hundred volcanoes. The whole moon is turning itself inside out.', 'Dört yüz yanardağ. Bütün uydu kendini ters yüz ediyor.');
      await say(L, 'darren', 'I\'m filming the plume. Stand there, you\'re in the shot.', 'Dumanı çekiyorum. Şuraya dur, kadraja giriyorsun.');
      await L.wait(1.5);
      A.boom(.7); P.shake = .9; J.post.uGl.value = .5; await L.wait(.2); J.post.uGl.value = 0;
      for (let i = 0; i < 4; i++) { A.tone(880, .3, 'square', .05, 0, 880, .01, i * .5); A.tone(660, .3, 'square', .05, 0, 660, .01, i * .5 + .25); }
      await radio(L, 'joe', 'Impact! A grain of sulphur went through the hull. We\'re losing pressure. It\'s in the greenhouse.', 'Çarpma! Bir kükürt tanesi gövdeyi delip geçti. Basınç kaybediyoruz. Serada.');
      L.leaking = true;
    },
    async (L) => {
      L.objBase = ['Find the leak in the greenhouse. Follow the hiss', 'Seradaki sızıntıyı bul. Islık sesini takip et'];
      L.rescue();
      say(L, 'parappa', 'My flowers! The draught is pulling them toward the hole. I\'ll carry them clear, you find the leak!', 'Çiçeklerim! Hava akımı onları deliğe doğru çekiyor. Ben onları kenara taşıyorum, sen sızıntıyı bul!');
      const [lx, ly, lz] = L.leak;
      const hint = setTimeout(() => { if (L.leaking && G.L === L) L.goal([lx, ly, lz]); }, 25000);
      let w = false;
      await use(L, lx, ly, lz + .3, 'Patch the hole (hold)', 'Deliği yamala (basılı tut)', { hold: 1.6, r: 2.4 });
      clearTimeout(hint); w = true;
      L.leaking = false; L.objBase = null; L.obj('', null); L.patch.visible = true; A.clip(.5); A.thud(.3);
      await radio(L, 'joe', 'Pressure holding at ' + Math.round(L.press) + '. Nice work.', 'Basınç ' + Math.round(L.press) + '\'te sabit. İyi iş.');
      await say(L, 'parappa', L.rescued ? 'Every pot is clear. Not one petal lost. Thank you, Commander.' : 'I\'ve nearly got them all. Thank you, Commander.', L.rescued ? 'Saksıların hepsi kenarda. Tek bir yaprak bile kopmadı. Sağ ol, komutanım.' : 'Neredeyse hepsini kurtardım. Sağ ol, komutanım.');
      await say(L, 'mateo', 'Case. Look at the plants.', 'Case. Bitkilere bak.');
      toast('Every leaf in the greenhouse is turned toward the hole you just patched. Toward Io.', 'Seradaki bütün yapraklar az önce yamaladığın deliğe dönmüş. Io\'ya doğru.', 4.5);
      await say(L, 'mateo', 'Plants follow light. There\'s no light out there.', 'Bitkiler ışığı takip eder. Orada ışık yok.');
    },
    async (L) => {
      await radio(L, 'darren', 'Case. Come back. I have something on the film.', 'Case. Geri gel. Filmde bir şey var.');
      const [ox, oz] = L.at(24, 14); await walkTo(L, 'Go back to Darren in the observation deck', 'Gözlem güvertesindeki Darren\'a dön', ox, oz, 2.4);
      await RT.overlay((x, st) => {
        x.fillStyle = '#05050a'; x.fillRect(0, 0, 320, 240);
        x.fillStyle = '#c8a850'; x.beginPath(); x.arc(160, 330, 210, 0, 7); x.fill();
        x.fillStyle = 'rgba(200,210,255,.25)'; x.beginPath(); x.ellipse(196, 122, 46, 28, 0, Math.PI, 0); x.fill();
        x.fillStyle = '#3a2412'; x.beginPath(); x.arc(196, 128, 6, 0, 7); x.fill();
        if (st.t > 1.5) { x.strokeStyle = '#ff5040'; x.strokeRect(205, 112, 14, 16); }
        x.fillStyle = '#111'; x.fillRect(211, 116, 2, 7); x.fillRect(210, 114, 4, 3);
        for (let i = 0; i < 300; i++) { x.fillStyle = `rgba(255,255,255,${Math.random() * .07})`; x.fillRect(Math.random() * 320, Math.random() * 240, 1, 1); }
        RT.font(x, 9, '#e8e2d0'); x.fillText('ODYSSEY 9 · CAM 2 · 09.05.2011 16:21:40', 6, 6);
        if (st.t > 1.5) { RT.font(x, 9, '#ff8070'); x.fillText(T('ENLARGED x40', 'BÜYÜTME x40'), 6, 226); }
      }, (dt, st) => { if ((J.pressed.KeyQ || J.pressed.KeyE || J.pressed.Escape) && st.t > 1) st.end(); if (st.t > 6) st.end(); });
      await say(L, 'darren', 'Next to the vent. Nine hundred kilometres away, one pixel. Standing upright.', 'Bacanın yanında. Dokuz yüz kilometreden, tek bir piksel. Dik duruyor.');
      await say(L, 'case', 'Dust on the lens.', 'Lenste toz.');
      await say(L, 'darren', 'It\'s in the next frame too. Three metres to the left.', 'Sonraki karede de var. Üç metre solda.');
      await say(L, 'case', 'Send it to Houston. Then get some sleep.', 'Houston\'a gönder. Sonra biraz uyu.');
      await L.wait(1);
    }
  ]
};

/* ---------- 3 August · the Great Red Spot · Mateo's D-3 probe goes in and dies ---------- */
J.P_SPOT = {
  crew: 'case', cam: 7, date: '03.08.2011', clock: [10, 30], amb: 'ship', place: 'Odyssey 9',
  cardT: [['The Red Spot', 'Kırmızı Leke'], ['Case O. · Commander', 'Case O. · Komutan'], ['3 August 2011 · above the Great Red Spot', '3 Ağustos 2011 · Büyük Kırmızı Leke\'nin üstünde']],
  helpT: ['Go to the observation deck, then launch Mateo\'s D-3 probe from the airlock panel. Fly it from the comms room console: keep the camera inside the bright eye of the storm with A/D.', 'Gözlem güvertesine git, sonra hava kilidi panelinden Mateo\'nun D-3 sondasını fırlat. Haberleşme odasındaki konsoldan uçur: A/D ile kamerayı fırtınanın parlak gözünün içinde tut.'],
  bridge: ['3 August. For three days we have been circling over the Great Red Spot.', '3 Ağustos. Üç gündür Büyük Kırmızı Leke\'nin üstünde dönüyoruz.'],
  build(L) {
    LV.buildShip(L, { calm: true, sky: { jup: [60, -14, 300, 190] } }); shipLight(L);
    unlockAll(L);
    const at = (a, b) => L.at(a, b);
    // the Great Red Spot, painted on the planet, turned to face the observation deck
    if (L.jup) J.faceSpot(L.jup, new THREE.Vector3(at(24, 13)[0], 1.6, at(24, 13)[1]));
    L.crew = [['mateo', 22, 15, 0], ['forrest', 26, 15, 0], ['parappa', 26, 12, -Math.PI / 2], ['joe', 22, 12, Math.PI * .8]].map(([id, cx, cz, y]) => LV.npc(L, id, ...at(cx, cz), y, { look: true }));
    L.darren = LV.npc(L, 'darren', ...at(19, 8), Math.PI, { look: true });
    L.pad = [at(25, 8)[0] + .8, 1.3, at(25, 8)[1]];
    const pg = new THREE.Group(); pg.position.set(L.pad[0] + .35, L.pad[1], L.pad[2]); L.root.add(pg);
    J.box(.1, .6, .5, J.col(0x2a2c30), 0, 0, 0, pg); L.padL = J.box(.04, .1, .1, J.M('padR', { basic: true, color: 0xff3020 }), -.06, .18, 0, pg);
    LV.panel(L, ['D-3'], L.pad[0] + .28, 1.75, L.pad[2], -Math.PI / 2, .5, .18, { tw: 64, th: 22, bg: '#d4a41e', fg: '#111', size: 14 });
    L.probe = J.sph(.6, 8, 6, J.M('probeDot', { basic: true, color: 0xfff0c0, fog: false }), 0, -100, 0, L.root);
  },
  stages: [
    async (L) => {
      LV.setPos(L.at(12, 5)[0], L.at(12, 5)[1], -Math.PI / 2);
      await radio(L, 'mateo', 'Everyone to the observation deck. It\'s right underneath us.', 'Herkes gözlem güvertesine. Tam altımızda.');
      const [ox, oz] = L.at(24, 13); await walkTo(L, 'Go to the observation deck', 'Gözlem güvertesine git', ox, oz, 2.6);
    },
    async (L) => {
      toast('Through the south window: a red storm wider than Earth, turning slowly. It has been turning for three hundred years.', 'Güney penceresinden: Dünya\'dan geniş kırmızı bir fırtına, yavaşça dönüyor. Üç yüz yıldır dönüyor.', 5);
      await say(L, 'mateo', 'The Great Red Spot. D-3 goes into the middle of it. A thousand kilometres down, if the shell holds.', 'Büyük Kırmızı Leke. D-3 tam ortasına giriyor. Kabuk dayanırsa bin kilometre aşağı.');
      await say(L, 'joe', 'Houston said wait for their go.', 'Houston onay bekleyin dedi.');
      await say(L, 'mateo', 'Houston is thirty-five minutes away. The storm\'s eye is under us now.', 'Houston otuz beş dakika uzakta. Fırtınanın gözü şimdi altımızda.');
      await say(L, 'parappa', 'I checked the heat shield twice last night. It\'ll hold.', 'Isı kalkanını dün gece iki kez kontrol ettim. Dayanır.');
      await say(L, 'mateo', 'Case. The launch key is yours.', 'Case. Fırlatma anahtarı sende.');
    },
    async (L) => {
      const [x, y, z] = L.pad;
      await use(L, x, y, z, 'Launch D-3 (hold)', 'D-3\'ü fırlat (basılı tut)', { hold: 1.2, r: 2.4 });
      L.padL.material = J.M('padG', { basic: true, color: 0x40ff60 }); A.thud(.6); P.shake = .5; A.nz(1.2, .2, 300, 1, 0, 'lowpass');
      toast('D-3 drops away. A small light falls toward the storm.', 'D-3 ayrılıyor. Küçük bir ışık fırtınaya doğru düşüyor.', 3.5);
      const p = L.probe, s = new THREE.Vector3(L.at(24, 17)[0], -2, L.at(24, 17)[1] + 6), e = new THREE.Vector3(70, -40, 200);
      for (let i = 0; i <= 200; i++) { p.position.lerpVectors(s, e, i / 200); p.scale.setScalar(1 - i / 240); await L.wait(1 / 60); }
      p.visible = false;
      await say(L, 'mateo', 'D-3 away. You\'re flying it, Case. The console in the comms room.', 'D-3 gitti. Onu sen uçuracaksın, Case. Haberleşme odasındaki konsol.');
    },
    async (L) => {
      const [cx, cz] = L.at(19, 7);
      await use(L, cx, 1.2, cz - .3, 'Take the probe camera', 'Sonda kamerasını al', { r: 2.6 });
      let depth = 0, xP = 160, cor = 160, sig = 1, t = 0, flash = 0, knocks = 0, dead = 0;
      const tol = 44 * Math.min(1.4, RT.tol());
      await RT.overlay((x, st) => {
        const k = Math.min(1, depth / 1000);
        const c1 = [226 - k * 200, 190 - k * 180, 150 - k * 140];
        x.fillStyle = `rgb(${c1[0] | 0},${c1[1] | 0},${c1[2] | 0})`; x.fillRect(0, 0, 320, 240);
        // cloud bands rising past the lens
        for (let i = 0; i < 22; i++) {
          const yy = ((i * 23 - depth * 3.4) % 300 + 300) % 300 - 30, xx = ((i * 67) % 360) - 20;
          x.fillStyle = `rgba(${200 - k * 160},${120 - k * 100},${80 - k * 70},${.35 + (i % 3) * .1})`;
          x.beginPath(); x.ellipse(xx, yy, 60 + (i % 4) * 20, 7 + (i % 3) * 3, 0, 0, 7); x.fill();
        }
        // the storm's eye: the clearer column
        const gr = x.createLinearGradient(cor - 70, 0, cor + 70, 0); gr.addColorStop(0, 'rgba(255,230,200,0)'); gr.addColorStop(.5, `rgba(255,236,210,${.42 - k * .2})`); gr.addColorStop(1, 'rgba(255,230,200,0)');
        x.fillStyle = gr; x.fillRect(cor - 70, 0, 140, 240);
        // past 700 km: pale shapes in the dark, key-shaped, standing
        if (depth > 700) {
          const a = Math.min(1, (depth - 700) / 250);
          for (let i = 0; i < 6; i++) { const sx = (i * 61 + 30 - (xP - 160) * .4) % 340, sy = 150 + (i % 2) * 18, s = .6 + (i % 3) * .3 + a * .6; x.strokeStyle = `rgba(230,220,200,${.12 + a * .25})`; x.lineWidth = 3 * s; x.beginPath(); x.arc(sx, sy - 40 * s, 12 * s, 0, 7); x.moveTo(sx, sy - 28 * s); x.lineTo(sx, sy + 20 * s); x.lineTo(sx + 10 * s, sy + 20 * s); x.stroke(); }
        }
        if (flash > 0) { x.fillStyle = `rgba(255,250,235,${flash})`; x.fillRect(0, 0, 320, 240); }
        // the probe's crosshair
        x.strokeStyle = sig > .6 ? '#9fffb0' : '#ffb040'; x.lineWidth = 1; x.strokeRect(xP - 20, 104, 40, 32); x.beginPath(); x.moveTo(xP - 6, 120); x.lineTo(xP + 6, 120); x.moveTo(xP, 114); x.lineTo(xP, 126); x.stroke();
        for (let i = 0; i < (1 - sig) * 900 + dead * 4000; i++) { x.fillStyle = `rgba(255,255,255,${Math.random() * .5})`; x.fillRect(Math.random() * 320, Math.random() * 240, 1, 1); }
        RT.font(x, 9, '#e8e2d0');
        x.fillText('D-3 · ' + T('DEPTH', 'DERİNLİK') + ' ' + Math.floor(depth) + ' km · ' + (0.1 + k * k * 22).toFixed(1) + ' MPa · ' + Math.floor(160 + k * 1700) + ' K', 6, 6);
        x.fillText(T('SIGNAL', 'SİNYAL') + ' ' + '▮'.repeat(Math.round(sig * 8)) + '▯'.repeat(8 - Math.round(sig * 8)), 6, 18);
        if (dead > .8) { RT.font(x, 14, '#ff5040'); x.fillText(T('SIGNAL LOST · D-3', 'SİNYAL KAYBI · D-3'), 80, 112); }
        else if (depth < 980) { RT.font(x, 9, '#e8e2d0'); x.fillText(T('A / D: keep the camera in the bright eye of the storm', 'A / D: kamerayı fırtınanın parlak gözünde tut'), 6, 226); }
      }, (dt, st) => {
        t += dt;
        cor = 160 + Math.sin(t * .45) * 85 + Math.sin(t * 1.2) * 25;
        if (knocks === 0 && dead === 0) {
          let v = (Math.random() - .5) * 220 * dt + Math.sin(t * 1.7) * 40 * dt;
          if (J.keys.KeyA || J.keys.ArrowLeft) v -= 170 * dt; if (J.keys.KeyD || J.keys.ArrowRight) v += 170 * dt;
          if (J.set.diff === 'easy') v += (cor - xP) * dt * .8;
          xP = J.clamp(xP + v, 20, 300);
          const inside = Math.abs(xP - cor) < tol;
          sig = inside ? Math.min(1, sig + dt) : Math.max(.15, sig - dt * .5);
          depth = Math.min(1000, depth + dt * (inside ? 42 : 22) * (L.autoOn ? 12 : 1));
        }
        flash = Math.max(0, flash - dt * 3); if (Math.random() < dt * .35 && depth < 900) { flash = .8; A.static(.2, .15); }
        if (depth >= 1000 && knocks < 7) { st.kt = (st.kt || 0) - dt; if (st.kt <= 0) { st.kt = .5; knocks++; A.tone(70, .3, 'sine', .3, 0, 50, .002); A.nz(.12, .2, 300, 1.5, 0, 'lowpass'); P.shake = .2; } }
        if (knocks >= 7) { dead = Math.min(1, dead + dt * .6); if (dead > .3 && !st.st) { st.st = 1; A.static(2.5, .35); } if (dead >= 1) { st.e = (st.e || 0) + dt; if (st.e > 2) st.end(); } }
      });
      await say(L, 'mateo', 'Did it break up?', 'Parçalandı mı?');
      await say(L, 'joe', 'Pressure. A thousand kilometres down, it crushed. That\'s all.', 'Basınç. Bin kilometre aşağıda ezildi. Bu kadar.');
      await say(L, 'mateo', 'Before it went, something knocked on it. Seven times.', 'Gitmeden önce bir şey ona vurdu. Yedi kez.');
      await say(L, 'mateo', 'Pressure doesn\'t knock, Joe.', 'Basınç vurmaz, Joe.');
      await say(L, 'case', 'Log the last frames. All of them.', 'Son kareleri kayda geç. Hepsini.');
      await L.wait(1);
    }
  ]
};

/* ---------- 7 August · Ganymede · seismometers, the seven knocks, somebody else's footprints ---------- */
J.P_GANY = {
  crew: 'case', cam: 8, date: '07.08.2011', clock: [13, 40], amb: null, place: 'Ganymede',
  cardT: [['Ganymede', 'Ganymede'], ['Case O. · Ganymede surface', 'Case O. · Ganymede yüzeyi'], ['7 August 2011 · Uruk Sulcus', '7 Ağustos 2011 · Uruk Sulcus']],
  helpT: ['Ganymede. Set up the three seismometers (orange flags), listen to them, then follow the footprints north. Go back to the lander at the end.', 'Ganymede. Üç sismometreyi kur (turuncu bayraklar), onları dinle, sonra kuzeye giden ayak izlerini takip et. Sonunda iniş aracına dön.'],
  bridge: ['7 August. Ganymede, the largest moon in the solar system. Mateo and I take the lander down.', '7 Ağustos. Güneş sisteminin en büyük uydusu Ganymede. Mateo\'yla iniş aracıyla iniyoruz.'],
  build(L) {
    LV.env({ fog: null, hemi: [0xa8aab0, 0x303030, 1.05], sun: [0xf0e8d8, 1.0, [70, 40, -60]], tint: [1, .99, .97] });
    LV.sky(L, { n: 1800 });
    const jup = J.makeJupiter(230); jup.position.set(-180, 70, -900); L.root.add(jup);
    const eu = J.makeEuropa(10); eu.position.set(160, 140, -760); L.root.add(eu);
    // clean, bright icy regolith: fine grain, a few pebbles, frost glints and faint groove lines (no big dark blotches)
    const gt = (() => {
      const W = 256, c = document.createElement('canvas'); c.width = c.height = W; const x = c.getContext('2d'), rr = J.seed(4711);
      x.fillStyle = '#bdbcb6'; x.fillRect(0, 0, W, W);
      const wrap = (fn) => { for (const ox of [-W, 0, W]) for (const oy of [-W, 0, W]) fn(ox, oy); };
      for (let i = 0; i < 26; i++) { const px = rr() * W, py = rr() * W, rad = 18 + rr() * 40, lum = rr() < .5 ? '255,255,255' : '120,118,112', a = .035 + rr() * .03; wrap((ox, oy) => { const g = x.createRadialGradient(px + ox, py + oy, 0, px + ox, py + oy, rad); g.addColorStop(0, 'rgba(' + lum + ',' + a + ')'); g.addColorStop(1, 'rgba(' + lum + ',0)'); x.fillStyle = g; x.fillRect(px + ox - rad, py + oy - rad, rad * 2, rad * 2); }); }
      x.strokeStyle = 'rgba(90,90,86,.05)'; x.lineWidth = 2; for (let i = 0; i < 7; i++) { const y = rr() * W; x.beginPath(); x.moveTo(0, y); for (let k = 1; k <= 8; k++) x.lineTo(k * W / 8, y + Math.sin(k * 1.3 + i) * 2); x.stroke(); }
      const img = x.getImageData(0, 0, W, W), d = img.data; for (let i = 0; i < d.length; i += 4) { const v = (rr() - .5) * 18; d[i] += v; d[i + 1] += v; d[i + 2] += v * .9; } x.putImageData(img, 0, 0);
      for (let i = 0; i < 160; i++) { const px = rr() * W | 0, py = rr() * W | 0, sz = rr() < .85 ? 1 : 2; x.fillStyle = 'rgba(96,92,86,.55)'; x.fillRect(px, py, sz, sz); x.fillStyle = 'rgba(235,235,230,.5)'; x.fillRect(px, py - 1, sz, 1); }
      for (let i = 0; i < 120; i++) { x.fillStyle = 'rgba(255,255,255,' + (.45 + rr() * .5) + ')'; x.fillRect(rr() * W | 0, rr() * W | 0, 1, 1); }
      return J.canvasTex(c, true);
    })();
    const ground = J.M('ganyGround', { tex: gt, flat: false, spec: 0x2a2c30, shin: 12 });
    LV.ground(L, ground, -220, -220, 220, 220, 0, 24, 7);
    L.bounds = [-60, -78, 60, 60]; L.surf = () => 'snow'; P.lowG = true;
    const r = J.seed(708), rock = J.M('ganyR', { tex: gt, color: 0xa9a7a0 }), ice = J.M('ganyI', { tex: gt, color: 0xe4e8ea, spec: 0x445566, shin: 24 });
    // grooved terrain: long parallel ridges to the east and west
    for (let i = 0; i < 9; i++) for (const s of [-1, 1]) {
      const x = s * (22 + i * 9 + r() * 2), w = 3 + r() * 2, h = 1.4 + r() * 2.2, len = 90 + r() * 60;
      const rg = J.box(w * 1.1, w * 1.1, len, i % 2 ? rock : ice, x, -w * .25, -20, L.root); rg.rotation.z = Math.PI / 4; rg.scale.y = h / w; J.addCol(x - w * .55, -20 - len / 2, x + w * .55, -20 + len / 2, -1, h);
    }
    // bright fresh craters
    // bright young craters: a raised rim with sloped sides, a darker floor and a ray of ejecta
    for (let i = 0; i < 12; i++) {
      const R = 2 + r() * 5, cx = (r() - .5) * 36, cz = -70 + r() * 110; if (Math.hypot(cx, cz - 24) < 10 || Math.abs(cx) < 3.5 && cz < -30) continue;
      const rim = new THREE.Mesh(new THREE.LatheGeometry([new THREE.Vector2(R * .55, .02), new THREE.Vector2(R * .85, .28), new THREE.Vector2(R, .34), new THREE.Vector2(R * 1.35, .02)], 18), ice); rim.position.set(cx, 0, cz); L.root.add(rim);
      const fl = new THREE.Mesh(new THREE.CircleGeometry(R * .6, 16), J.M('craterF3', { tex: gt, color: 0xdedcd6, flat: false, spec: 0x2a2c30, shin: 12, po: true })); fl.rotation.x = -Math.PI / 2; fl.position.set(cx, .015, cz); L.root.add(fl);
      const ej = new THREE.Mesh(new THREE.RingGeometry(R * 1.3, R * 2.1, 18), J.M('ejecta2', { color: 0xf0f2f2, op: .14, dw: false, po: true })); ej.rotation.x = -Math.PI / 2; ej.position.set(cx, .012, cz); L.root.add(ej);
    }
    const ld = J.makeShuttle(); ld.position.set(0, 0, 24); ld.rotation.y = Math.PI; ld.userData.noCol = true; L.root.add(ld); J.addCol(-2.1, 18.4, 2.1, 28.2, -1, 4.5);
    L.mateo = LV.npc(L, 'mateo', 2.4, 15.5, Math.PI, { helmet: true, look: true });
    // seismometer flags
    L.sens = [[-9, 4], [11, -12], [-2, -30]].map(([x, z]) => {
      J.cyl(.03, .03, 1.6, 4, J.col(0x888888), x, .8, z, L.root); const f = J.box(.4, .25, .02, J.col(0xff7a20), x + .2, 1.45, z, L.root);
      const dev = new THREE.Group(); dev.position.set(x, 0, z + .6); L.root.add(dev); dev.visible = false;
      for (let k = 0; k < 3; k++) { const a = k * 2.094, lg = J.box(.03, .5, .03, J.col(0x9a9c9e), Math.sin(a) * .2, .22, Math.cos(a) * .2, dev); lg.rotation.set(Math.cos(a) * .35, 0, -Math.sin(a) * .35); }
      J.cyl(.14, .16, .22, 10, J.col(0xd8d4c8), 0, .5, 0, dev); J.cyl(.16, .16, .03, 10, J.col(0xd4a41e), 0, .62, 0, dev);
      const led = J.box(.04, .04, .02, J.M('seisLed', { basic: true, color: 0x40ff70 }), 0, .55, .15, dev);
      const ant = J.cyl(.008, .008, .5, 4, J.col(0x333333), .08, .88, 0, dev);
      return { x, z, dev, led, done: false };
    });
    // the footprints: a narrow old boot, walking north into a groove
    L.prints = []; const pm = J.M('print2', { basic: true, color: 0x2a2826, op: .7, dw: false, po: true });
    for (let i = 0; i < 34; i++) { const z = -34 - i * 1.15, x = Math.sin(i * .25) * 2 + (i % 2 ? .22 : -.22); const m = new THREE.Mesh(new THREE.PlaneGeometry(.16, .32), pm); m.rotation.x = -Math.PI / 2; m.position.set(x, .03, z); L.root.add(m); L.prints.push(m); }
    L.rec = [Math.sin(34 * .25) * 2, -34 - 34 * 1.15 - .8];
    L.every(() => { for (const s of L.sens) if (s.led) s.led.visible = s.done && Math.sin(J.T * 6 + s.x) > 0; });
    const tp = J.prop.tape(L.root); tp.position.set(L.rec[0], .03, L.rec[1]); tp.rotation.y = .7;
  },
  stages: [
    async (L) => {
      LV.setPos(0, 15, 0); P.fl = false;
      toast('Ganymede. Grey ice in long parallel grooves. Jupiter hangs huge over the horizon and never moves.', 'Ganymede. Uzun paralel oluklarla çizili gri buz. Jüpiter ufkun üstünde dev gibi asılı duruyor ve hiç hareket etmiyor.', 5);
      await say(L, 'mateo', 'Bigger than Mercury, with its own magnetic field. Three seismometers, then home.', 'Merkür\'den büyük, kendi manyetik alanı var. Üç sismometre, sonra eve.');
      await say(L, 'case', 'Forrest gave us ninety minutes. Let\'s not use them all.', 'Forrest bize doksan dakika verdi. Hepsini kullanmayalım.');
    },
    async (L) => {
      const n = () => L.sens.filter(s => s.done).length;
      L.obj(T('Set up the seismometers (0/3)', 'Sismometreleri kur (0/3)'), () => { const s = L.sens.find(q => !q.done); return s ? [s.x, 1, s.z + .6] : null; });
      for (const s of L.sens) L.interact(s.x, .6, s.z + .6, () => T('Set up the seismometer (hold)', 'Sismometreyi kur (basılı tut)'), () => { s.done = true; s.dev.visible = true; A.clip(.4); J.ui.obj(T('Set up the seismometers (' + n() + '/3)', 'Sismometreleri kur (' + n() + '/3)')); }, { once: true, hold: 1.1, r: 2.2 });
      await L.until(() => n() >= 3);
      L.obj('', null);
    },
    async (L) => {
      await say(L, 'mateo', 'All three are live. Listen.', 'Üçü de çalışıyor. Dinle.');
      let k = 0;
      await RT.overlay((x, st) => {
        x.fillStyle = '#081008'; x.fillRect(0, 0, 320, 240);
        for (let ch = 0; ch < 3; ch++) {
          x.strokeStyle = ['#3cff7a', '#9fffb0', '#5fe08a'][ch]; x.beginPath();
          for (let i = 0; i < 300; i++) { const tt = st.t * 60 - 300 + i, beat = tt > 0 ? (tt % 45 < 5 && Math.floor(tt / 45) < 7 ? Math.sin(tt) * 40 : 0) : 0; const yy = 60 + ch * 60 + beat + (Math.random() - .5) * 3; i ? x.lineTo(10 + i, yy) : x.moveTo(10, yy); }
          x.stroke();
        }
        RT.font(x, 10, '#9fffb0'); x.fillText(T('SEISMOMETERS 1-2-3 · UNDER THE ICE', 'SİSMOMETRE 1-2-3 · BUZUN ALTI'), 8, 6);
        RT.font(x, 9, '#e8e2d0'); x.fillText(T('Pulses: ', 'Darbe: ') + k, 8, 222);
      }, (dt, st) => { const nk = Math.min(7, Math.floor(st.t * 60 / 45)); if (nk > k && st.t * 60 % 45 > 0) { k = nk; A.tone(60, .35, 'sine', .25, 0, 45, .002); } if (st.t > 6.2) st.end(); });
      await say(L, 'mateo', 'Seven. Then nothing. Then seven again.', 'Yedi. Sonra hiçbir şey. Sonra yine yedi.');
      await say(L, 'case', 'Ice cracking.', 'Buz çatlıyordur.');
      await say(L, 'mateo', 'Ice doesn\'t count.', 'Buz saymaz.');
    },
    async (L) => {
      L.mateo.look = false; await L.mateo.go(1.2, -31, 2.2); L.mateo.look = true;
      await radio(L, 'mateo', 'Case. Over here. Footprints. They\'re not ours.', 'Case. Buraya gel. Ayak izleri. Bizim değil.');
      await walkTo(L, 'Go to Mateo', 'Mateo\'nun yanına git', 0, -31.5, 3);
      toast('A narrow boot print, older than our suits. It walks north into the groove.', 'Dar bir bot izi, bizim kıyafetlerden eski. Kuzeye, oluğun içine doğru gidiyor.', 4);
      await say(L, 'mateo', 'Nobody has ever landed here. Nobody.', 'Buraya hiç kimse inmedi. Hiç kimse.');
      await walkTo(L, 'Follow the footprints north', 'Ayak izlerini kuzeye takip et', L.rec[0], L.rec[1] + 1, 2.4);
    },
    async (L) => {
      await use(L, L.rec[0], .3, L.rec[1], 'Pick up the tape recorder', 'Kayıt cihazını al', { r: 2.4 });
      A.clip(.3);
      await note(L, 'Tape · KREEKANUS 1C · 1977', 'Kaset · KREEKANUS 1C · 1977', [
        ['Kreekanus 1C. I have lost count of the days. They told us Uranus.', 'Kreekanus 1C. Günleri saymayı bıraktım. Bize Uranüs demişlerdi.'],
        ['There are seven of us again. We were six when we landed.', 'Yine yedi kişiyiz. İndiğimizde altıydık.'],
        ['If you find this, don\'t count the footprints.', 'Bunu bulursan, ayak izlerini sayma.']]);
      toast('Behind you, beside your own tracks, there is a second line of prints. It starts where you started.', 'Arkanda, kendi izlerinin yanında ikinci bir iz sırası var. Senin başladığın yerden başlıyor.', 5);
      const pm = J.M('print3', { basic: true, color: 0x1a1816, op: .8, dw: false, po: true });
      for (let i = 0; i < 40; i++) { const z = 15 - i * 2.1; if (z < L.rec[1] + 2) break; const m = new THREE.Mesh(new THREE.PlaneGeometry(.18, .34), pm); m.rotation.x = -Math.PI / 2; m.position.set(-1.6 + (i % 2 ? .25 : -.25), .031, z); L.root.add(m); }
      await L.wait(1.5);
      await say(L, 'mateo', 'Case. Lander. Now.', 'Case. İniş aracı. Hemen.');
      L.mateo.look = false; L.mateo.go(1.8, 16, 3.2);
      await walkTo(L, 'Back to the lander', 'İniş aracına dön', 0, 16, 2.6);
      await say(L, 'mateo', 'Do we tell Houston?', 'Houston\'a söylüyor muyuz?');
      await say(L, 'case', 'We tell Houston everything. That\'s the job.', 'Houston\'a her şeyi söylüyoruz. İşimiz bu.');
      await L.wait(1);
    }
  ]
};

/* ---------- 11 August · night watch · Joe at the B-7 crate, talking to someone ---------- */
/* ---------- night watch: what they tell you at three in the morning, if they trust you enough ---------- */
const NIGHT_JOE = () => [
  { key: 'n9_joe_stay', pick: ['Joe tells you to go back to bed', 'Joe yatağına dönmeni söylüyor'], opts: [
    { t: ['I\'m not going anywhere. Sit down, Joe.', 'Hiçbir yere gitmiyorum. Otur, Joe.'], bond: 1, then: [{ when: () => J.bond.of('joe') >= 2, then: [
      ['them', 'You want the six years? Okay. Sit.', 'Altı yılı mı merak ediyorsun? Peki. Otur.'],
      ['them', 'My father was a locksmith in Providence. Forty keys on his belt. You could hear him coming up the stairs.', 'Babam Providence\'ta çilingirdi. Kemerinde kırk anahtar. Merdivenden çıkarken sesini duyardın.'],
      ['them', 'One night I heard him going down the stairs instead. I was eight. He never came back up.', 'Bir gece merdivenden indiğini duydum. Sekiz yaşındaydım. Bir daha yukarı çıkmadı.'],
      ['them', 'After that, Mum drank. Not mean. Just gone, at the kitchen table, with the TV on.', 'Ondan sonra annem içmeye başladı. Kötü değildi. Sadece yoktu; mutfak masasında, televizyon açık.'],
      ['them', 'I made the soup. I did my little sister\'s hair for school. I signed the forms.', 'Çorbayı ben yapardım. Kız kardeşimin saçını okul için ben örerdim. Okul kâğıtlarını ben imzalardım.'],
      ['them', 'Six years ago she stopped. Six years sober. Every month I send her a message, so she has something to wait for that isn\'t a bottle.', 'Altı yıl önce bıraktı. Altı yıldır ağzına sürmüyor. Her ay ona bir mesaj yolluyorum ki bekleyecek bir şeyi olsun, şişe olmayan bir şey.'],
      { key: 'n9_joe_deep', opts: [
        { t: ['(Say nothing. Stay.)', '(Bir şey deme. Yanında kal.)'], bond: 2, then: [{ wait: 2 }, ['them', 'Thanks for not saying anything. People always say something.', 'Bir şey söylemediğin için sağ ol. İnsanlar hep bir şey söyler.']] },
        { t: ['She\'d be proud of you.', 'Seninle gurur duyuyordur.'], bond: 1, mark: 'joe_proud', then: [['them', 'She says that. Every month. I\'m trying to earn it from out here.', 'Her ay söylüyor. Buradan hak etmeye çalışıyorum.']] },
        { t: ['And the key, Joe? The one from cargo.', 'Ya anahtar, Joe? Kargodaki.'], bond: 1, then: [
          ['them', 'When I picked it up in B-7 it was warm. Like somebody had just let go of it.', 'B-7\'de elime aldığımda sıcaktı. Sanki biri az önce bırakmış gibi.'],
          ['them', 'I know how that sounds. Don\'t take it from me, Case. Please.', 'Nasıl duyulduğunu biliyorum. Onu benden alma, Case. Lütfen.']] }] },
      { run: () => J.bond.hear('joe') },
      ['them', 'Go to bed, Case. For real this time. And... thanks.', 'Yatağına dön, Case. Bu sefer gerçekten. Ve... sağ ol.']],
      else: [['them', 'Not tonight, Case. Good night.', 'Bu gece olmaz, Case. İyi geceler.']] }] },
    { t: ['This goes in the log, Joe.', 'Bu kayda geçecek, Joe.'], bond: 0, then: [['them', 'Log it, then.', 'Geçir o zaman.']] },
    { t: ['Whoever that was, it wasn\'t Houston.', 'Kiminle konuştuysan, Houston değildi.'], bond: -1, then: [['them', 'Good night, Commander.', 'İyi geceler, Komutan.']] }] }
];
const NIGHT_TALK = {
  forrest: () => [
    { toast: ['Forrest isn\'t asleep. He has headphones on, one ear off.', 'Forrest uyumuyor. Kulaklık takmış, bir kulağı açık.'] },
    ['them', 'Junie left a message on the station relay last week. Forty minutes. Nine-year-olds don\'t care about light delay.', 'Junie geçen hafta istasyon hattına mesaj bırakmış. Kırk dakika. Dokuz yaşındakiler ışık gecikmesini umursamıyor.'],
    ['them', 'Most of it is about her cat. Then the science fair. She tells them "my dad\'s driving the spaceship" like it\'s normal.', 'Çoğu kedisi hakkında. Sonra bilim fuarı. Herkese "babam uzay gemisini sürüyor" diyor, sanki sıradan bir şeymiş gibi.'],
    ['them', 'Case. If it goes wrong out here, don\'t let them send her the official letter. Send her the drawing back. She\'ll know.', 'Case. Burada işler ters giderse ona resmi mektubu yollamalarına izin verme. Çizimi geri yolla. O anlar.'],
    { key: 'n9_forrest', opts: [
      { t: ['I promise. The drawing goes home.', 'Söz. Çizim eve gidecek.'], bond: 1, mark: 'forrest_promise', then: [['them', 'Okay. That\'s all I needed.', 'Tamam. Tek istediğim buydu.']] },
      { t: ['You\'ll hand it to her yourself.', 'Onu kendi elinle vereceksin.'], bond: 1, then: [['them', 'Yeah. Sure. October fourth.', 'Evet. Tabii. 4 Ekim.']] },
      { t: ['Nothing\'s going to go wrong.', 'Hiçbir şey ters gitmeyecek.'], bond: 0, then: [['them', 'Sure. Nothing ever does.', 'Tabii. Hiçbir şey hiç ters gitmez zaten.']] }] }],
  mateo: () => [
    { toast: ['Mateo is on the bridge, sitting on the floor with his tape player.', 'Mateo köprüde, kasetçalarıyla yerde oturuyor.'] },
    ['them', 'You couldn\'t sleep either? You asked once. Here. Two minutes fourteen.', 'Sen de mi uyuyamadın? Bir kere sormuştun. Al. İki dakika on dört.'],
    { run: async () => { A.static(.5, .06); A.nz(3.2, .05, 900, 1.2, 0, 'bandpass'); await J.G.L.wait(1.6); } },
    [J.tx('On the tape', 'Kasette'), '"Mateo! ¡A comer!"', '"Mateo! ¡A comer!"'],
    ['them', 'That\'s her. "Mateo, come and eat." She said it ten thousand times. That\'s the last one with my name in it.', 'Bu o. "Mateo, gel yemeğe." On bin kere söylemiştir. Adımın geçtiği sonuncusu bu.'],
    ['them', 'My mother died when I was four. My grandmother raised me on that street. When she started forgetting, the newest things went first. Me last.', 'Annem ben dört yaşındayken öldü. Beni o sokakta büyükannem büyüttü. Unutmaya başlayınca önce en yeni şeyler gitti. Ben en son.'],
    ['them', 'I left before she got to me. Sometimes I think I picked the farthest place there is so I wouldn\'t have to watch.', 'O bana gelmeden gittim. Bazen izlemek zorunda kalmayayım diye dünyanın en uzak yerini seçtim diye düşünüyorum.'],
    { key: 'n9_mateo', opts: [
      { t: ['(Listen to the rest of the tape with him.)', '(Kasetin kalanını onunla dinle.)'], bond: 2, then: [{ wait: 2.5 }, ['them', 'The bus at the end is the 612. I used to miss it on purpose.', 'Sondaki otobüs 612. Bilerek kaçırırdım onu.']] },
      { t: ['Or so you\'d have something to tell her.', 'Ya da ona anlatacak bir şeyin olsun diye.'], bond: 1, mark: 'mateo_tell', then: [['them', '...Maybe that. Jupiter. She\'d like that it\'s orange.', '...Belki de bu. Jüpiter. Turuncu olmasını severdi.']] },
      { t: ['She hasn\'t forgotten you. She\'s at the window.', 'Seni unutmadı. Pencerede bekliyor.'], bond: 1, then: [['them', 'You don\'t know that. But thank you for saying it.', 'Bunu bilemezsin. Ama söylediğin için sağ ol.']] }] }],
  darren: () => [
    { toast: ['Darren is on the bridge with a handheld camera, filming the dark.', 'Darren köprüde, elinde bir el kamerası, karanlığı çekiyor.'] },
    ['them', 'Night shift footage. Somebody should.', 'Gece vardiyası görüntüsü. Biri çekmeli.'],
    ['them', 'My dad called me Junior until the day he died. Never once Darren.', 'Babam ölene kadar bana Junior dedi. Bir kere bile Darren demedi.'],
    ['them', 'When he got sick I filmed him. Hours of it. He told me to turn it off. I didn\'t.', 'Hastalandığında onu çektim. Saatlerce. Kapat şunu dedi. Kapatmadım.'],
    ['them', 'After the funeral I watched all of it. He\'s looking at the lens the whole time, and I\'m not in a single frame. I became him.', 'Cenazeden sonra hepsini izledim. Baştan sona objektife bakıyor ve ben tek bir karede bile yokum. Ona dönüşmüşüm.'],
    { key: 'n9_darren', opts: [
      { t: ['Then get in the shot. Both of us.', 'O zaman sen de kadraja gir. İkimiz.'], bond: 2, mark: 'darren_shot', then: [
        ['them', 'Timer. Ten seconds. Don\'t do the commander face.', 'Zamanlayıcı. On saniye. Komutan suratı yapma.'],
        { run: async () => { const L = J.G.L; for (let i = 0; i < 4; i++) { A.beep(1500, .05); await L.wait(.5); } A.clip(.4); J.post.uGl.value = .5; await L.wait(.3); J.post.uGl.value = 0; } },
        { toast: ['Click. The flash lights up the whole bridge for a moment.', 'Klik. Flaş bir anlığına bütün köprüyü aydınlatıyor.'], dur: 3 },
        ['them', 'There. Eleventh of August, three fifty-two. Both of us in it.', 'İşte. 11 Ağustos, üç elli iki. İkimiz de içindeyiz.']] },
      { t: ['Turn it off, Darren. Just talk to me.', 'Kapat şunu, Darren. Sadece konuş benimle.'], bond: 1, then: [{ run: () => A.clip(.2) }, ['them', '...Okay. Off. That\'s harder than it sounds.', '...Tamam. Kapalı. Göründüğünden zor.']] },
      { t: ['You\'re not him.', 'Sen o değilsin.'], bond: 1, then: [['them', 'I\'m his tripod with legs, Case. But thanks.', 'Ben onun bacaklı tripoduyum, Case. Ama sağ ol.']] }] }],
  parappa: () => [
    { toast: ['Parappa is on the bridge, still holding a spanner.', 'Parappa köprüde, elinde hâlâ bir İngiliz anahtarı.'] },
    ['them', 'Checked the pods again. Both of them. Twice.', 'Kapsülleri yine kontrol ettim. İkisini de. İki kez.'],
    ['them', 'Nine months after that photo, a storm took my brother Teo off the deck. Dad turned the Marisol around and searched for six hours.', 'O fotoğraftan dokuz ay sonra bir fırtına ağabeyim Teo\'yu güverteden aldı. Babam Marisol\'ü geri çevirdi, altı saat aradı.'],
    ['them', 'Everybody wanted to go home. He didn\'t. He found him, holding on to a crab trap.', 'Herkes eve dönmek istiyordu. O istemedi. Onu bir yengeç kapanına tutunurken buldu.'],
    ['them', 'One more thing I never told the review board. John B. Lang called me the night before he withdrew.', 'İnceleme kuruluna hiç söylemediğim bir şey daha var. John B. Lang çekilmeden önceki gece beni aradı.'],
    ['them', '"Don\'t go," he said. "Tell them you\'re sick." I thought he was jealous. Then he disappeared, and I\'m in his seat.', '"Gitme," dedi. "Hasta olduğunu söyle." Kıskandığını sandım. Sonra ortadan kayboldu, ben de onun koltuğundayım.'],
    ['them', 'I need to hear somebody else say it, Case.', 'Bunu başka birinin söylediğini duymam lazım, Case.'],
    { key: 'n9_parappa', opts: [
      { t: ['Nobody gets left behind.', 'Kimse geride kalmaz.'], bond: 2, mark: 'parappa_vow', then: [['them', 'Okay. Now I can sleep.', 'Tamam. Şimdi uyuyabilirim.']] },
      { t: ['Lang told you not to come?', 'Lang sana gelme mi dedi?'], bond: 1, then: [['them', 'That was all. Then the line went dead. Like somebody else had hung up.', 'Hepsi buydu. Sonra hat kesildi. Sanki başka biri kapatmış gibi.']] },
      { t: ['I can\'t promise that, Parappa.', 'Bunun sözünü veremem, Parappa.'], bond: 0, then: [['them', '...No. A commander can\'t. I know.', '...Hayır. Bir komutan veremez. Biliyorum.']] }] }]
};
// the one you're closest to is awake when you get back to the bridge; nobody, if you kept them all at arm's length
const nightTalk = async (L) => {
  const who = J.bond.top(['forrest', 'mateo', 'darren', 'parappa'], 2);
  if (!who) return;
  let n = L.sleepers.find(s => s.id === who);
  if (who !== 'forrest') { if (n) n.hide(); const [x, z] = L.at(3, 7); n = LV.npc(L, who, x + .4, z - .6, Math.PI, { look: true }); }
  else n.look = true;
  L.obj(T('Talk: ', 'Konuş: ') + J.CREW[who].short, [n.x, 1.5, n.z]);
  await L.until(() => near(n.x, n.z, 2.6));
  L.obj('', null);
  await J.convo(L, NIGHT_TALK[who](), { them: who });
  J.bond.hear(who);
  if (who !== 'forrest') { await J.ui.fade(1, .5); n.hide(); await J.ui.fade(0, .5); }
};
J.P_NIGHT = {
  crew: 'case', cam: 9, date: '11.08.2011', clock: [3, 10], amb: 'ship', place: 'Odyssey 9',
  cardT: [['Night Watch', 'Gece Nöbeti'], ['Case O. · Commander', 'Case O. · Komutan'], ['11 August 2011 · 03:10 · everyone else is asleep', '11 Ağustos 2011 · 03:10 · diğer herkes uyuyor']],
  helpT: ['Night watch. Check the panels in the galley, engineering and the airlock. When you hear knocking, go to the cargo hold (south door of the storage room) and listen. Then go back to the bridge.', 'Gece nöbeti. Mutfak, mühendislik ve hava kilidindeki panelleri kontrol et. Vurma sesi duyunca kargo ambarına git (depo odasının güney kapısı) ve dinle. Sonra köprüye dön.'],
  bridge: ['11 August. My night on watch. The ship hums. Everyone else is asleep.', '11 Ağustos. Nöbet bende. Gemi uğulduyor. Diğer herkes uyuyor.'],
  build(L) {
    LV.buildShip(L, { calm: true, sky: { jup: [-560, -40, 260, 170] } });
    LV.env({ fog: [0x04060a, 8, 46], hemi: [0x3e4c6e, 0x0c0c12, .7] });
    unlockAll(L); dim(L, .7);
    for (const [cx, cz] of [[2, 3], [2, 7], [3, 5]]) L.light(L.at(cx, cz)[0] + .4, 1.4, L.at(cx, cz)[1], 0x60ff90, .7, 4, { always: true });
    const at = (a, b) => L.at(a, b);
    L.sleepers = [LV.npc(L, 'mateo', L.b1[0], L.b1[1] + .85, 0, { lie: true, y: .8 }), LV.npc(L, 'darren', L.b2[0], L.b2[1] + .85, 0, { lie: true, y: .8 }),
      LV.npc(L, 'parappa', L.b1[0], L.b1[1] + .85, 0, { lie: true, y: 1.8 }), LV.npc(L, 'forrest', at(2, 5)[0] + .3, at(2, 5)[1], -Math.PI / 2, { mode: 'sit', y: -.26 })];
    L.joe = LV.npc(L, 'joe', L.b7s[0] + 1.4, L.b7s[1] + .3, -Math.PI / 2, {});
    L.panels = [[13, 1, 'Galley', 'Mutfak'], [25, 2, 'Engineering', 'Mühendislik'], [25, 8, 'Airlock', 'Hava kilidi']].map(([cx, cz, en, tr]) => { const [x, z] = at(cx, cz); return { x, z, en, tr, done: false }; });
  },
  stages: [
    async (L) => {
      LV.setPos(L.at(3, 5)[0] + .8, L.at(3, 5)[1], Math.PI / 2);
      toast('03:10. The only light comes from the consoles. Forrest is asleep in his chair.', '03:10. Tek ışık konsollardan geliyor. Forrest koltuğunda uyuyor.', 4);
      await say(L, 'case', 'Night watch log. Hourly check. Everything quiet.', 'Gece nöbeti kaydı. Saatlik kontrol. Her şey sakin.');
    },
    async (L) => {
      const n = () => L.panels.filter(p => p.done).length;
      L.obj(T('Check the panels (0/3)', 'Panelleri kontrol et (0/3)'), () => { const p = L.panels.find(q => !q.done); return p ? [p.x, 1.3, p.z] : null; });
      for (const p of L.panels) L.interact(p.x, 1.3, p.z, () => T(p.en + ' panel: check (hold)', p.tr + ' paneli: kontrol et (basılı tut)'), () => { p.done = true; A.beep(1200, .08); J.ui.obj(T('Check the panels (' + n() + '/3)', 'Panelleri kontrol et (' + n() + '/3)')); }, { once: true, hold: .8, r: 2.4 });
      await L.until(() => n() >= 2);
      L.obj('', null);
      for (let i = 0; i < 3; i++) { LV.knock(...L.b7s, 3); await L.wait(1.4); }
      toast('Knocking, from somewhere under the deck. The cargo hold.', 'Vurma sesi, güvertenin altından bir yerden. Kargo ambarı.', 3.5);
    },
    async (L) => {
      const [dx, dz] = L.at(8, 9); await walkTo(L, 'Go to the cargo hold (through the storage room)', 'Kargo ambarına git (depo odasından geç)', dx, dz, 2);
      const j = L.joe, lines = [
        ['...six now. On the bunk. I hang one up every time you ask.', '...şimdi altı. Ranzada. Her istediğinizde bir tane asıyorum.'],
        ['No. Case doesn\'t know. Nobody knows.', 'Hayır. Case bilmiyor. Kimse bilmiyor.'],
        ['You promised me. When it\'s done, I go home. Me. Not the others.', 'Bana söz verdiniz. İş bitince ben eve dönüyorum. Ben. Diğerleri değil.']];
      L.obj(T('Get closer without being seen', 'Görünmeden yaklaş'), [j.x, 1.5, j.z]);
      await L.until(() => near(j.x, j.z, 8));
      L.obj('', null);
      for (const [en, tr] of lines) await L.say(NM('joe'), T(en, tr), 4, 'NEAR');
      A.static(1.5, .2); await L.say(T('Radio', 'Telsiz'), T('...seven went... seven came back...', '...yedi gitti... yedi döndü...'), 3.5, 'NEAR');
      j.look = true; await L.wait(.6);
      await say(L, 'joe', 'Case. Couldn\'t sleep. I\'m checking the inventory.', 'Case. Uyuyamadım. Envanteri kontrol ediyorum.');
      await say(L, 'case', 'At three in the morning. Who were you talking to?', 'Sabahın üçünde. Kiminle konuşuyordun?');
      await say(L, 'joe', 'Houston. The night shift. They get lonely too.', 'Houston. Gece vardiyası. Onlar da yalnız kalıyor.');
      await say(L, 'case', 'Houston is thirty-five minutes away, Joe. Nobody answers that fast.', 'Houston otuz beş dakika uzakta, Joe. Kimse o kadar hızlı cevap vermez.');
      await say(L, 'joe', '...Go back to bed, Case.', '...Yatağına dön, Case.');
      await J.convo(L, NIGHT_JOE(), { them: 'joe' });
    },
    async (L) => {
      const [kx, kz] = L.at(20, 5);
      const k = LV.ghost(L, 'kucuk', kx, kz, Math.PI / 2);
      let gone = false; const t0 = J.T;
      L.every(() => { if (gone) return; if ((P.fl && LV.looking(k.x, 1, k.z, .9)) || J.T - t0 > 14) { gone = true; A.shriek(.35, 0); LV.remove(k); } });
      const [bx, bz] = L.at(3, 5); await walkTo(L, 'Go back to the bridge', 'Köprüye dön', bx, bz, 2.4);
      if (!gone) { gone = true; LV.remove(k); }
      await nightTalk(L);
      await say(L, 'case', 'Night watch log. 03:40. Joe in the cargo hold. Something in the corridor. Logging it.', 'Gece nöbeti kaydı. 03:40. Joe kargo ambarında. Koridorda bir şey vardı. Kayda geçiyorum.');
      await fadeCard('07:00', 'Morning', 'Sabah', ['Six keys hang over Joe\'s bunk.', 'Joe\'nun ranzasının üstünde altı anahtar asılı.']);
    }
  ]
};

/* ---------- 26 August · aerobraking through Jupiter's upper atmosphere, on the way to Callisto ---------- */
J.P_AERO = {
  rt: true, crew: 'case', cam: 11, n: 0, amb: null, date: '26.08.2011', clock: [19, 2, 0],
  title: ['Aerobraking', 'Aerofren'], place: ['Odyssey 9 · Jupiter\'s upper atmosphere', 'Odyssey 9 · Jüpiter\'in üst atmosferi'],
  helpT: ['Take your seat in the cockpit and steer into Jupiter\'s atmosphere (A/D, W/S: keep the marker in the green box). When the coolant alarm goes, unstrap, turn both red valves on the back wall, then get back in your seat and steer out.', 'Kokpitte koltuğuna otur ve Jüpiter\'in atmosferine yönlendir (A/D, W/S: işareti yeşil kutuda tut). Soğutma alarmı çalınca kemeri çöz, arka duvardaki iki kırmızı vanayı çevir, sonra koltuğuna dön ve dışarı yönlendir.'],
  bridge: ['26 August. To reach Callisto we have to slow down. We use Jupiter\'s air as a brake.', '26 Ağustos. Callisto\'ya varmak için yavaşlamamız lazım. Jüpiter\'in havasını fren olarak kullanacağız.'],
  build(L) {
    RT.ship(L, {}); RT.exterior(L, 'jupiter');
    if (L.jup) { L.jup.position.set(0, -176, -170); L.jup.scale.setScalar(1.25); }
    L.crew = {};
    for (const id of ['forrest', 'darren', 'joe', 'mateo', 'parappa']) { const [x, z] = L.s.seats[id]; L.crew[id] = RT.npc(L, id, x, z - .05, Math.PI, { mode: 'sit', y: -.26, dress: 'suit', helmet: true, visorUp: true }); }
    L.plasma = new THREE.Mesh(new THREE.PlaneGeometry(16, 6), new THREE.MeshBasicMaterial({ color: 0xff7a20, transparent: true, opacity: 0, depthWrite: false, fog: false }));
    L.plasma.position.set(0, 1.6, -1.2); L.root.add(L.plasma);
    // the coolant panel on the cockpit's back-left wall, two red valves
    const px = -4.88; J.box(.08, 1.1, 1.9, J.col(0x3a3e42), px, 1.3, 8, L.root);
    RT.label(L, [T('COOLANT LOOP 2', 'SOĞUTMA HATTI 2')], px + .05, 1.95, 8, Math.PI / 2, .9, .12, { tw: 160, th: 22, bg: '#a83a22', fg: '#fff', size: 12 });
    J.cyl(.06, .06, 1.8, 6, J.col(0x7a7e82), px + .1, .7, 8, L.root).rotation.x = Math.PI / 2;
    L.valves = [7.5, 8.5].map((z) => { const v = new THREE.Mesh(new THREE.TorusGeometry(.16, .03, 6, 14), J.col(0xc0302a)); v.position.set(px + .14, 1.3, z); v.rotation.y = Math.PI / 2; L.root.add(v); for (const a of [0, Math.PI / 2]) { const sp = J.box(.03, .3, .03, J.col(0xc0302a), 0, 0, 0, v); sp.rotation.z = a; } return { z, v, done: false }; });
    L.steam = []; for (let i = 0; i < 40; i++) { const m = new THREE.Mesh(new THREE.SphereGeometry(.07, 6, 4), new THREE.MeshBasicMaterial({ color: 0xe8ecf0, transparent: true, opacity: .3, depthWrite: false })); m.position.set(px + .3, -9, 8); L.root.add(m); L.steam.push({ m, k: Math.random() }); }
    L.alarm = [L.light(0, 2.6, 6, 0xff2010, 0, 9, { always: true }), L.light(-3, 2.6, 9, 0xff2010, 0, 7, { always: true })];
    L.every((dt) => {
      const on = L.alarmOn; for (const l of L.alarm) l.i = on ? (Math.sin(J.T * 7) > 0 ? 1.6 : .3) : 0;
      for (const s of L.steam) { if (!L.leak) { s.m.position.y = -9; continue; } s.k += dt * .9; if (s.k > 1) s.k = 0; s.m.position.set(px + .2 + s.k * 1.5, 1.2 + s.k * 1.0, 8 + Math.sin(s.k * 7 + s.m.id) * .35); s.m.scale.setScalar(1 + s.k * 4); s.m.material.opacity = .32 * (1 - s.k); }
      if (L.quake && !P.seat) { L.qt = (L.qt || 0) - dt; if (L.qt <= 0) { L.qt = .8 + Math.random() * 1.4; P.vx += (Math.random() - .5) * 5; P.vz += (Math.random() - .5) * 3; P.shake = .7; A.thud(.4); } else P.shake = Math.max(P.shake || 0, .25); }
    });
    L.noJump = true;
  },
  resume(L, st) { if ((st === 1 || st === 3) && !P.seat) RT.seat(-1.3, 0, 4.3, 0, .8, 1.18); },
  stages: [
    async (L) => {
      RT.setPos(0, 27, 0);
      await RT.say(L, 'forrest', 'Everybody in the cockpit and strapped in. Aerobrake in five minutes.', 'Herkes kokpite, kemerler bağlansın. Aerofrene beş dakika.', 'COMMON', 4);
      await walkTo(L, 'Go to the cockpit', 'Kokpite git', 0, 8.5, 2.6);
      await use(L, -1.3, .9, 4.3, 'Sit down and strap in', 'Otur ve kemerini bağla', { r: 2.6 });
      RT.seat(-1.3, 0, 4.3, 0, .8, 1.18);
    },
    async (L) => {
      await RT.say(L, 'forrest', 'We dip into the top of Jupiter\'s atmosphere and let the air slow us down. Too shallow and we skip off. Too deep and we burn.', 'Jüpiter\'in atmosferinin tepesine dalıp havanın bizi yavaşlatmasına izin veriyoruz. Çok sığ girersek seker çıkarız. Çok derin girersek yanarız.', 'ROOM', 6);
      await RT.say(L, 'joe', 'Half a bar. Not a millibar more.', 'Yarım bar. Bir milibar fazlası değil.', 'ROOM', 3);
      await RT.say(L, 'forrest', 'Case, you have the stick.', 'Case, kumanda sende.', 'ROOM', 2.5);
      A.nz(12, .3, 420, 1, 0, 'lowpass');
      await J.steer(L, { secs: 8, turb: 1.1, shake: .3, title: ['ODYSSEY 9 · AEROBRAKE · ENTRY', 'ODYSSEY 9 · AEROFREN · GİRİŞ'], onFrame: (k) => {
        L.jup.position.y = -176 + k * 70;
        const h = J.clamp(k * 1.6, 0, 1); L.plasma.material.opacity = .5 * h + Math.random() * .25 * h; L.plasma.material.color.setHSL(.06 + Math.random() * .03, 1, .5 + Math.random() * .1); J.post.uRed.value = .3 * h;
      } });
      // the bang
      A.boom(.8); P.shake = 1; J.post.uGl.value = .6; await L.wait(.15); J.post.uGl.value = 0;
      L.alarmOn = true; L.leak = true; for (let i = 0; i < 6; i++) A.tone(880, .25, 'square', .05, 0, 880, .01, i * .5);
      A.nz(6, .2, 3500, .8, -.5, 'highpass');
      await RT.say(L, 'parappa', 'Coolant loop two has burst! The shield\'s cooking! Someone has to close it by hand, back wall!', 'Soğutma hattı iki patladı! Kalkan pişiyor! Biri elle kapatmalı, arka duvar!', 'ROOM', 4);
      await RT.say(L, 'forrest', 'I can\'t leave the controls. Case, go. Now.', 'Kumandayı bırakamam. Case, git. Hemen.', 'ROOM', 3);
    },
    async (L) => {
      RT.unseat(-1.3, 5.4, Math.PI); L.quake = true;
      const n = () => L.valves.filter(v => v.done).length;
      L.obj(T('Turn both red valves on the back wall (0/2)', 'Arka duvardaki iki kırmızı vanayı çevir (0/2)'), () => { const v = L.valves.find(q => !q.done); return v ? [-4.7, 1.3, v.z] : null; });
      for (const v of L.valves) L.interact(-4.6, 1.3, v.z, () => T('Turn the valve (hold)', 'Vanayı çevir (basılı tut)'), async () => {
        v.done = true; A.hinge(.4, true); for (let i = 0; i < 30; i++) { v.v.rotation.x += .12; await L.wait(1 / 60); }
        J.ui.obj(T('Turn both red valves on the back wall (' + n() + '/2)', 'Arka duvardaki iki kırmızı vanayı çevir (' + n() + '/2)'));
      }, { once: true, hold: 1.4, r: 2 });
      await L.until(() => n() >= 2);
      L.leak = false; L.obj('', null); A.clip(.4);
      await RT.say(L, 'parappa', 'Loop two is closed. Shield temperature falling!', 'Hat iki kapandı. Kalkan sıcaklığı düşüyor!', 'ROOM', 3);
      await RT.say(L, 'forrest', 'Back in your seat, Case. Get us out of here.', 'Koltuğuna dön, Case. Bizi buradan çıkar.', 'ROOM', 3);
      L.obj(T('Back to your seat', 'Koltuğuna dön'), [-1.3, .9, 4.3]);
      await use(L, -1.3, .9, 4.3, 'Sit down and strap in', 'Otur ve kemerini bağla', { r: 2.6 });
      L.obj('', null); L.quake = false; RT.seat(-1.3, 0, 4.3, 0, .8, 1.18);
    },
    async (L) => {
      A.nz(10, .25, 420, 1, 0, 'lowpass');
      await J.steer(L, { secs: 8, turb: 1.25, shake: .3, title: ['ODYSSEY 9 · AEROBRAKE · EXIT', 'ODYSSEY 9 · AEROFREN · ÇIKIŞ'], onFrame: (k) => {
        L.jup.position.y = -106 - k * 80;
        const h = J.clamp(1 - k * 1.3, 0, 1); L.plasma.material.opacity = .5 * h + Math.random() * .25 * h; L.plasma.material.color.setHSL(.06 + Math.random() * .03, 1, .5 + Math.random() * .1); J.post.uRed.value = .3 * h;
      } });
      L.plasma.material.opacity = 0; J.post.uRed.value = 0; L.alarmOn = false;
    },
    async (L) => {
      await RT.say(L, 'forrest', 'And we\'re out. Callisto transfer orbit. Nice flying, Case.', 'Ve çıktık. Callisto transfer yörüngesi. Güzel uçtun, Case.', 'ROOM', 4);
      await RT.say(L, 'darren', 'The belly camera caught something in the clouds under us. Hundreds of lights, in rows. Like a city at night.', 'Alt kamera altımızdaki bulutlarda bir şey yakaladı. Yüzlerce ışık, sıra sıra. Gece bir şehir gibi.', 'ROOM', 5);
      await RT.say(L, 'joe', 'Lightning.', 'Şimşek.', 'ROOM', 2);
      await RT.say(L, 'darren', 'Lightning doesn\'t stand in rows.', 'Şimşek sıraya dizilmez.', 'ROOM', 3);
      RT.unseat(-1.3, 6.2, 0);
      await fadeCard('', 'Two hours later', 'İki saat sonra', ['Darren hasn\'t left the camera room.', 'Darren kamera odasından çıkmadı.']);
    }
  ]
};
/* ---------- February 2012 · quarantine · Case behind the glass (or, if Case never came back, Nick in the empty room) ---------- */
const quarRoom = (L) => {
  RT.env({ fog: null, hemi: [0xd0d4dc, 0x404040, .8], sun: [0xffffff, .3, [10, 30, 10]], tint: [1, 1, 1.02] });
  RT.room(L, -3, -2.5, 3, 2.5, 2.7, { floor: 'tile', wall: 'white', ceil: 'white', win: { side: 's', a: 1.2, b: 4.8, y0: .95, y1: 2.15 } });
  // the corridor behind the glass
  const gb = new J.GB(); gb.quadS('tile', [-4, 0, 5.5], [4, 0, 5.5], [4, 0, 2.6], [-4, 0, 2.6], [0, 1, 0], 2, 2); gb.build(L.root);
  J.wbox(8, 2.7, .1, 'white', 0, 1.35, 5.5, L.root); J.wbox(8, .1, 3, 'white', 0, 2.7, 4.05, L.root);
  L.light(0, 2.4, 0, 0xf0f4ff, 1.1, 8, { always: true }); L.light(0, 2.4, 4.2, 0xf0f4ff, .8, 7, { always: true });
  // bed, drip stand, a chair, the wall phone, the heat camera monitor, the vent
  J.box(1, .45, 2.1, J.col(0xd8d8d0), -1.7, .32, -1.2, L.root); J.box(1, .12, .4, J.col(0xf0f0f0), -1.7, .6, -2.05, L.root); J.addCol(-2.2, -2.3, -1.2, -.15, -1, .6);
  J.cyl(.02, .02, 1.8, 4, J.col(0x999999), -.95, .9, -2.1, L.root); J.box(.12, .2, .05, J.col(0xcfe0ff), -.95, 1.7, -2.1, L.root);
  L.phoneAt = [2.3, 1.35, 2.42]; J.box(.18, .3, .08, J.col(0x2a2c30), ...L.phoneAt, L.root);
  L.mon = J.rtp.screen(L.root, .7, .5, 140, 100); L.mon.m.position.set(2.92, 2.1, -1.6); L.mon.m.rotation.y = -Math.PI / 2;
  L.mon.draw((x, w, h) => { x.fillStyle = '#05040a'; x.fillRect(0, 0, w, h); RT.font(x, 10, '#e0e0ff'); x.fillText('THERM · Q-4', 4, 3); });
  J.box(.5, .3, .03, J.col(0x555a5e), 0, 2.4, -2.47, L.root); for (let i = 0; i < 5; i++) J.box(.44, .02, .035, J.col(0x222222), 0, 2.3 + i * .05, -2.46, L.root);
  RT.label(L, [T('QUARANTINE · Q-4', 'KARANTİNA · Q-4')], 2.2, 2.3, 2.45, Math.PI, .9, .14, { tw: 160, th: 24, bg: '#a83a22', fg: '#fff', size: 13 });
  L.noJump = true; L.bounds = [-2.7, -2.2, 2.7, 2.2];
};
const heat = (x, w, h, two, t) => {
  x.fillStyle = '#05040a'; x.fillRect(0, 0, w, h);
  const blob = (bx, by, s) => { const g = x.createRadialGradient(bx, by, 1, bx, by, s); g.addColorStop(0, '#ffffe0'); g.addColorStop(.3, '#ffb020'); g.addColorStop(.7, '#c02060'); g.addColorStop(1, 'rgba(40,0,80,0)'); x.fillStyle = g; x.fillRect(bx - s, by - s, s * 2, s * 2); };
  blob(w * .3, h * .55, 26);
  if (two) blob(w * .78, h * .3 + Math.sin(t) * 2, 22);
  if (two === 3) blob(w * .55, h * .75 + Math.cos(t) * 2, 20);
  RT.font(x, 10, '#e0e0ff'); x.fillText('THERM · Q-4 · 03:11', 4, 3);
};
J.P_QUAR = {
  rt: true, crew: 'case', cam: 19, n: 0, amb: null, date: '14.02.2012', clock: [15, 20, 0],
  title: ['Quarantine', 'Karantina'], place: ['Houston · quarantine wing', 'Houston · karantina koğuşu'],
  helpT: ['Answer the phone by the window and talk to Nick. At night, look at the heat camera monitor on the wall.', 'Penceredeki telefonu aç ve Nick\'le konuş. Gece duvardaki ısı kamerası monitörüne bak.'],
  bridge: ['February 2012. Johnson Space Center, the quarantine wing. Day thirty-two.', 'Şubat 2012. Johnson Uzay Merkezi, karantina koğuşu. Otuz ikinci gün.'],
  skipIf: () => (RT.f('ending') || J.endingOf()) === 'NOBODY',
  build(L) {
    quarRoom(L);
    L.nick = RT.npc(L, 'nick', .6, 3.6, Math.PI, { dress: 'cardigan', look: true });
  },
  stages: [
    async (L) => {
      RT.setPos(0, -.4, Math.PI);
      for (let i = 0; i < 4; i++) A.tone(440, .35, 'sine', .06, 0, 480, .01, i * .8);
      toast('Nick is behind the glass, holding a phone.', 'Nick camın arkasında, elinde bir telefon.', 3);
      await use(L, ...L.phoneAt, 'Answer the phone', 'Telefonu aç', { r: 2.4 });
      A.clip(.2);
      await RT.say(L, 'nick', 'They\'re looking after your family. They\'re fine.', 'Ailene bakıyorlar. İyiler.', 'NEAR', 3.5);
      await RT.say(L, 'case', 'In custody, you mean.', 'Gözaltında, demek istiyorsun.', 'ROOM', 2.5);
      await RT.say(L, 'nick', 'The report says equipment failure. A pressure fault on the station. They want your signature on it.', 'Raporda ekipman arızası yazıyor. İstasyonda basınç arızası. Altına imzanı istiyorlar.', 'NEAR', 5);
      const k = await G.choose(T('The report:', 'Rapor:'), [T('Sign it', 'İmzala'), T('Refuse', 'Reddet')]);
      RT.flag('qSign', k === 0);
      if (k === 0) { await RT.say(L, 'case', 'Give me the pen. Then get my family home.', 'Kalemi ver. Sonra ailemi eve gönder.', 'ROOM', 3.5); await RT.say(L, 'nick', 'I\'m sorry, Case.', 'Üzgünüm, Case.', 'NEAR', 2.5); }
      else { await RT.say(L, 'case', 'Six of us went up, Nick. I\'m not signing that it was a valve.', 'Altı kişi çıktık, Nick. Bunun bir valf olduğunu imzalamam.', 'ROOM', 4); await RT.say(L, 'nick', 'Then they\'ll sign it for you.', 'O zaman senin yerine imzalarlar.', 'NEAR', 3); }
      const endE = RT.f('ending') || J.endingOf(), echo = J.echoLike ? J.echoLike(endE) : endE === 'ECHO', third = endE === 'SEVENTH';
      await RT.say(L, 'nick', echo ? 'One more thing. The heat camera on your door. The first night, it logged two people in here.' : 'One more thing. The heat camera says you finally slept last night. First time in five months.', echo ? 'Bir şey daha. Kapındaki ısı kamerası. İlk gece burada iki kişi kaydetmiş.' : 'Bir şey daha. Isı kamerasına göre dün gece sonunda uyumuşsun. Beş aydır ilk kez.', 'NEAR', 5);
    },
    async (L) => {
      L.nick.hide();
      await J.ui.fade(1, .8); RT.setClock(L, 3, 9, 0); for (const l of L.lights) l.i *= .25; await J.ui.fade(0, .8);
      const endE = RT.f('ending') || J.endingOf(), echo = J.echoLike ? J.echoLike(endE) : endE === 'ECHO', third = endE === 'SEVENTH';
      if (echo) { await L.wait(1); A.knuckle(.35, 0, 2); await L.wait(1.2); A.knuckle(.35, 0, 2); toast('Two knocks from the vent above your bed.', 'Yatağının üstündeki havalandırmadan iki vuruş.', 3.5); }
      else toast('03:09. The corridor lights are off. Only the monitor glows.', '03:09. Koridor ışıkları sönük. Yalnızca monitör parlıyor.', 3.5);
      L.mon.draw((x, w, h) => heat(x, w, h, false, 0));
      await use(L, 2.6, 2.1, -1.6, 'Look at the heat camera', 'Isı kamerasına bak', { r: 3 });
      await RT.overlay((x, st) => heat(x, 320, 240, third ? 3 : echo, st.t * 2), (dt, st) => { if ((J.pressed.KeyQ || J.pressed.KeyE || J.pressed.Escape) && st.t > .8) st.end(); if (st.t > 5) st.end(); });
      if (third) toast('Three signatures. One in the bed. One in the corner by the vent. One sitting on the end of the bed. The room is empty.', 'Üç iz. Biri yatakta. Biri köşede, havalandırmanın yanında. Biri yatağın ucunda oturuyor. Oda boş.', 5);
      else if (echo) toast('Two signatures. One in the bed. One standing in the corner, by the vent. The corner is empty.', 'İki iz. Biri yatakta. Biri köşede, havalandırmanın yanında ayakta. Köşe boş.', 5);
      else toast('One signature. Just you.', 'Tek iz. Yalnızca sen.', 3);
      await L.wait(2.5);
      await fadeCard('03.03.2012', 'Released', 'Taburcu', ['Case O. leaves the quarantine wing. He never gives an interview.', 'Case O. karantina koğuşundan çıkıyor. Hiç röportaj vermiyor.']);
    }
  ]
};
J.P_QUARN = {
  crew: 'nick', cam: 19, date: '14.02.2012', clock: [22, 40], amb: null, place: 'Houston',
  cardT: [['Quarantine', 'Karantina'], ['Nick Stewart · flight director', 'Nick Stewart · uçuş direktörü'], ['14 February 2012 · the room that stayed empty', '14 Şubat 2012 · boş kalan oda']],
  helpT: ['The room prepared for Case. Answer the phone, then switch off the light.', 'Case için hazırlanan oda. Telefonu aç, sonra ışığı kapat.'],
  bridge: ['February 2012. Pod 2 sank in the Pacific. The room we prepared for Case is still made up.', 'Şubat 2012. Kapsül 2 Pasifik\'te battı. Case için hazırladığımız oda hâlâ hazır duruyor.'],
  skipIf: () => (RT.f('ending') || J.endingOf()) !== 'NOBODY',
  build(L) { quarRoom(L); L.sw = [-2.9, 1.3, 2.0]; J.box(.05, .14, .09, J.col(0xe8e8e0), ...L.sw, L.root); },
  stages: [
    async (L) => {
      LV.setPos(-.5, 1.4, Math.PI * .8);
      toast('The bed is made. The drip is full. Nobody ever came.', 'Yatak hazır. Serum dolu. Kimse gelmedi.', 4);
      await L.wait(2);
      for (let i = 0; i < 4; i++) A.tone(440, .35, 'sine', .06, 0, 480, .01, i * .8);
      await use(L, ...L.phoneAt, 'Answer the phone', 'Telefonu aç', { r: 2.4 });
      A.static(2, .25);
      await L.say(T('Pod 2', 'Kapsül 2'), T('Nick. It\'s cold in here.', 'Nick. Burası soğuk.'), 3.5, 'NEAR');
      await say(L, 'nick', 'Case?', 'Case?');
      A.static(1.5, .3); await L.wait(1.5);
      toast('The line is dead. It was never connected.', 'Hat ölü. Hiç bağlı değilmiş.', 3.5);
    },
    async (L) => {
      await use(L, ...L.sw, 'Switch off the light', 'Işığı kapat', { r: 2.4 });
      A.clip(.3); for (const l of L.lights) l.i = 0;
      await L.wait(1.5);
      await fadeCard('', 'The room is closed', 'Oda kapatıldı', ['The next morning they take the bed out.', 'Ertesi sabah yatağı çıkarıyorlar.']);
    }
  ]
};
})();
