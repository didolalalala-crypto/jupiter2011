'use strict';
/* Jupiter 2011: Room Tone, the five suits, Nick, the Keis, and the ship's small objects. */
(() => {
const C = J.col;

/* ---------- the crew of Odyssey 9 (five-person Callisto account) ---------- */
J.RTCREW_OLD = {
  case: { name: 'Case Baker', short: 'Case', role: ['Commander', 'Komutan'], skin: 0xe0b08e, hair: 0x5a3b22, hs: 'short', b: 1.32, h: 1.02 },
  forrest: { name: 'Forrest Waldron', short: 'Forrest', role: ['Pilot', 'Pilot'], skin: 0xe2b894, hair: 0x6b4a2c, hs: 'side', b: .96, h: 1.03 },
  darren: { name: 'Darren Watkins Jr.', short: 'Darren', role: ['Flight engineer', 'Uçuş mühendisi'], skin: 0x5a3a26, hair: 0x0e0b09, hs: 'short', b: .93, h: 1.01 },
  joe: { name: 'Joe Bartolozzi', short: 'Joe', role: ['Science officer', 'Bilim subayı'], skin: 0xdcaa88, hair: 0x2a1d15, hs: 'side', b: 1, h: 1, beard: true },
  mateo: { name: 'Mateo O. Algo', short: 'Mateo', role: ['Mission specialist', 'Görev uzmanı'], skin: 0xb8865e, hair: 0x18120e, hs: 'curly', b: 1, h: .99 },
  nick: { name: 'Nick', short: 'Nick', role: ['Ground', 'Yer kontrol'], skin: 0xe6c0a0, hair: 0x4a3524, hs: 'side', b: 1.02, h: 1 },
  mum: { name: 'Joe\'nun annesi', short: 'Mum', skin: 0xdcaa88, hair: 0x8a8a86, hs: 'side', b: .95, h: .95 }
};
J.CREW.nick = J.CREW.nick || { name: 'Nick', short: 'Nick', role: 'Yer kontrol', skin: 0xe6c0a0, hair: 0x4a3524, hs: 'side', b: 1.02, h: 1, cos: 'blue', bio: '' };
J.CREW.mum = J.CREW.mum || { name: 'Joe\'nun annesi', short: 'Mum', role: '', skin: 0xdcaa88, hair: 0x8a8a86, hs: 'side', b: .95, h: .95, cos: 'blue', bio: '' };
J.CREW.soldier = J.CREW.soldier || { name: 'Asker', short: 'Asker', role: 'Hangar nöbetçisi', skin: 0xc49870, hair: 0x18120e, hs: 'short', b: 1.05, h: 1.01, cos: 'night', bio: '' };
J.RTCREW = J.CREW;
J.CREW.case.role = 'Komutan ve silah sorumlusu';

const SHELL = 0xd9d5c9, BLACK = 0x1c1c1e;
// o: { dress: 'suit' | 'shirt' | 'cardigan', helmet, visorUp, redThread }
J.makeCrew = (id, o = {}) => {
  const cr = J.CREW[id] || J.CREW.mateo, dress = o.dress || 'suit', oc = J.CREW_ORDER.includes(id) ? J.cosOf(id) : { suit: SHELL, trim: 0x3a3a3a, glove: 0xcfcac0, boot: 0x8a8a8a };
  const cos = dress === 'suit' ? { id: 'rt' + id + oc.id, suit: oc.suit, trim: oc.trim, glove: oc.glove, boot: oc.boot, pack: false }
    : dress === 'uniform' ? { id: 'rtu' + id, suit: 0x4a5236, trim: 0x2a2e20, glove: cr.skin, boot: 0x1a1a1a, pack: false }
    : dress === 'shirt' ? { id: 'rts' + id, suit: 0x6c6f73, trim: 0x55585c, glove: cr.skin, boot: 0x2a2a2a, pack: false }
      : { id: 'rtc' + id, suit: id === 'mum' ? 0x6a4a5a : 0x1f2c4a, trim: 0x1f2c4a, glove: cr.skin, boot: 0x3a2a20, pack: false };
  const m = J.makeHuman(id, { cos, helmet: false });
  const T = m.torso, wide = .25 * cr.b, deep = .17 * Math.min(cr.b, 1.25);
  if (dress === 'shirt' || dress === 'cardigan') {   // deck trousers (with knee patches) or plain trousers
    const tr = C(dress === 'shirt' ? 0x4a4d52 : (id === 'mum' ? 0x3a3a40 : 0x8a7a5a));
    for (const g of [m.hipL, m.hipR]) g.traverse(x => { if (x.isMesh && x.material !== C(cos.boot)) x.material = tr; });
    m.hips.material = tr;
    if (dress === 'shirt') for (const k of [m.kneeL, m.kneeR]) J.box(.15 * cr.b, .1, .02, C(0x3a3c40), 0, -.02, .085, k);
    if (dress === 'cardigan' && id === 'nick') J.box(.13, .12, .14, C(0x1f2c4a), 0, -.3, 0, m.elL);          // one stretched cuff
  }
  // the identifier on the left shoulder
  J.box(.07, .07, .02, C(0x9e2b25), -wide - .02, .5, deep * .3, T).rotation.y = -1.2;
  if (dress === 'suit') {
    for (const el of [m.elL, m.elR]) { J.box(.135, .07, .14, C(BLACK), 0, .01, 0, el); J.box(.13, .05, .135, C(BLACK), 0, -.06, 0, el); }   // ribbed bellows
    J.box(.36 * cr.b, .42, .2, C(0xc8c4b8), 0, .46, -deep - .1, T);                    // air pack riding high
    J.box(.03, .03, .1, C(BLACK), .07, .64, deep + .02, T);                              // collar mic + cable loop
    m.lamp = J.sph(.025, 5, 3, J.M('lampOff', { basic: true, color: 0x2a3a2a }), -.11, .6, deep + .03, T);
    m.setLamp = (on) => { m.lamp.material = J.M(on ? 'lampOn' : 'lampOff', { basic: true, color: on ? 0x8aff9a : 0x2a3a2a }); };
    if (id === 'case') {
      J.box(.52 * cr.b, .07, .36 * Math.min(cr.b, 1.2), C(0xe9e1c8), 0, .6, 0, T);     // broad cream collar
      J.box(.5 * cr.b, .16, .35 * Math.min(cr.b, 1.2), C(0xb8572a), 0, .48, 0, T);      // rust-orange yoke
      J.box(.135, .06, .14, C(0xb8572a), 0, -.14, 0, m.shL);                              // one wide sleeve stripe
      J.box(.03, .03, .03, C(0xf4f2ea), .05, -.31, .05, m.elL);                           // white ceramic ring, left thumb
    } else if (id === 'forrest') {
      for (const el of [m.elL, m.elR]) { J.box(.125, .08, .135, C(0x22305a), 0, -.25, 0, el); J.box(.127, .012, .137, C(0xffffff), 0, -.23, 0, el); J.box(.127, .012, .137, C(0xffffff), 0, -.27, 0, el); }
      J.box(.012, .12, .012, C(0xd4a41e), .065, -.1, .03, m.elL).rotation.z = .2;         // the pencil sleeve, sewn crooked
    } else if (id === 'darren') {
      for (const sh of [m.shL, m.shR]) J.box(.14, .1, .15, C(0xd9b52a), 0, .01, 0, sh);  // yellow shoulder gussets
      J.box(.22, .14, .07, C(0xbab6aa), 0, .3, deep + .03, T);                            // short chest pack
      const tab = new THREE.Mesh(new THREE.ConeGeometry(.035, .05, 3), C(BLACK)); tab.position.set(0, -.27, .065); tab.rotation.x = Math.PI / 2; m.elL.add(tab);
    } else if (id === 'joe') {
      for (const el of [m.elL, m.elR]) J.box(.118, .26, .128, C(0x4c7a3a), 0, -.14, 0, el); // green forearms
      J.box(.1, .1, .02, C(0xbab6aa), .1, .32, deep + .01, T);                            // square sample pocket
      if (o.redThread) J.box(.02, .02, .025, C(0xc01818), .14, .36, deep + .02, T);       // stud sewn back on with red thread
      else J.box(.025, .025, .02, C(0x777777), .145, .37, deep + .025, T).rotation.z = .5; // broken press stud
    } else if (id === 'mateo') {
      for (const s of [-1, 1]) { const w = J.box(.06, .62, .02, C(0x7a1a1a), s * .08, .3, deep + .01, T); w.rotation.z = s * .35; }  // deep-red webbing
      for (let i = 0; i < 3; i++) J.box(.022, .022, .022, C(0x9a9a9a), .055, -.25 + i * .035, .04, m.elL);                         // three raised studs
      J.box(.12, .05, .02, C(0xb0aa9a), .1, .4, deep + .02, T);                            // the name patch, unpicked and sewn back
    }
    if (o.helmet) {
      // the shared helmet; Forrest's visor is the tall narrow one, Joe's carries a wire guard
      const h = J.makeHelmet(m.head, { tall: id === 'forrest', visor: 0x2a2620, visorUp: o.visorUp });
      m.visor = h.visor; m.helm = h.g;
      if (id === 'joe') { const gm = C(0x777777), z = h.R * h.SC[2] * 1.04;
        for (let i = 0; i < 4; i++) { J.box(.26, .007, .007, gm, 0, -.07 + i * .045, z, h.visor); J.box(.007, .16, .007, gm, -.09 + i * .06, -.005, z, h.visor); } }
    }
  } else if (dress === 'cardigan' && id === 'nick') {
    J.box(.04, .03, .02, C(0x222222), .07, .2, .13, m.head);                               // reading glasses (2016)
  }
  m.id = id;
  return m;
};

/* ---------- the Keis: a dark red key-shaped body, a ring head with a hole you can see through ---------- */
J.makeKei = (scale = 1) => {
  const root = new THREE.Group(), red = J.M('keiRed', { color: 0x4e0c0a, emissive: 0x1a0302, spec: 0x884433, shin: 30 });
  const body = new THREE.Group(); root.add(body);
  const tl = J.box(.11, .52, .1, red, -.1, .26, 0, body), tr = J.box(.1, .4, .1, red, .1, .2, 0, body);   // two uneven teeth
  J.box(.06, .07, .1, red, -.17, .12, 0, body); J.box(.05, .06, .1, red, .16, .16, 0, body);
  const shaft = J.cyl(.065, .075, .7, 6, red, 0, .85, 0, body);
  J.cyl(.11, .11, .05, 6, red, 0, 1.22, 0, body);
  const head = new THREE.Group(); head.position.y = 1.55; body.add(head);
  const ring = new THREE.Mesh(new THREE.TorusGeometry(.27, .075, 4, 10), red); head.add(ring);   // the hole in its head
  root.scale.setScalar(scale);
  const m = { root, body, head, t: Math.random() * 9 };
  m.anim = (dt, moving) => { m.t += dt; body.rotation.z = Math.sin(m.t * (moving ? 7 : 1.3)) * (moving ? .08 : .03); body.position.y = moving ? Math.abs(Math.sin(m.t * 7)) * .04 : 0; head.rotation.z = Math.sin(m.t * .7) * .1; };
  return m;
};

/* ---------- small objects ---------- */
J.rtp = {};
J.rtp.cup = (parent, color = 0xe8e4da, chipped = false) => {
  const g = new THREE.Group(); parent.add(g);
  J.cyl(.045, .04, .09, 8, J.M('enamel' + color, { color, spec: 0xffffff, shin: 40 }), 0, .045, 0, g);
  J.cyl(.047, .047, .008, 8, C(0x1e3a6a), 0, .09, 0, g);
  const hd = new THREE.Mesh(new THREE.TorusGeometry(.025, .007, 3, 6), J.M('enamel' + color, { color })); hd.position.set(.055, .05, 0); hd.rotation.y = Math.PI / 2; g.add(hd);
  if (chipped) J.box(.02, .015, .01, C(0x111111), 0, .086, .046, g);
  return g;
};
J.rtp.stool = (parent) => {
  const g = new THREE.Group(); parent.add(g); const mt = C(0x8a8e92, { spec: 0xaaaaaa, shin: 30 });
  J.cyl(.18, .18, .04, 8, mt, 0, .5, 0, g);
  for (let i = 0; i < 3; i++) { const a = i / 3 * Math.PI * 2, l = J.box(.03, .5, .03, mt, Math.sin(a) * .13, .25, Math.cos(a) * .13, g); l.rotation.z = Math.sin(a) * .12; l.rotation.x = -Math.cos(a) * .12; if (i === 1) l.rotation.z += .25; }   // one bent leg
  return g;
};
// the galley's bolted seats: a padded disc on one post, a foot plate on the deck
// the observation deck telescope: a tripod with a spreader tray, an equatorial head with its counterweight,
// a white tube with a black dew shield, rings, a finder scope, a focuser with a star diagonal and an eyepiece
J.rtp.telescope = (parent) => {
  const g = new THREE.Group(); parent.add(g);
  const wht = J.col(0xe9e7df, { spec: 0xffffff, shin: 60 }), blk = J.col(0x1b1b1d, { spec: 0x555555, shin: 30 }), met = J.col(0x9a9ea2, { spec: 0xdddddd, shin: 60 }), alu = J.col(0xc8ccd0, { spec: 0xffffff, shin: 90 });
  for (let i = 0; i < 3; i++) {
    const lg = new THREE.Group(); lg.rotation.y = i / 3 * Math.PI * 2 + .3; g.add(lg);
    const leg = J.cyl(.018, .026, 1.16, 6, met, 0, .55, .27, lg); leg.rotation.x = .47;
    J.cyl(.012, .012, .3, 5, alu, 0, .8, .15, lg).rotation.x = .47;                 // extension clamp
    J.box(.05, .03, .06, blk, 0, .015, .53, lg);                                    // rubber foot
    J.box(.025, .025, .2, met, 0, .42, .2, lg);                                     // spreader arm
  }
  J.cyl(.17, .17, .025, 3, blk, 0, .42, 0, g);                                      // accessory tray
  for (let i = 0; i < 3; i++) J.cyl(.018, .018, .03, 8, alu, Math.sin(i * 2.1) * .09, .445, Math.cos(i * 2.1) * .09, g);   // spare eyepieces in the tray
  J.cyl(.075, .085, .12, 10, blk, 0, 1.1, 0, g);                                    // tripod head
  // equatorial head: tilted polar axis, declination housing, counterweight shaft
  const ra = new THREE.Group(); ra.position.y = 1.2; ra.rotation.x = -.5; g.add(ra);
  J.box(.13, .13, .22, wht, 0, 0, 0, ra); J.cyl(.05, .05, .05, 10, blk, 0, 0, -.13, ra).rotation.x = Math.PI / 2;
  const dec = new THREE.Group(); dec.position.set(0, .1, .04); ra.add(dec);
  J.box(.12, .16, .12, wht, 0, 0, 0, dec);
  const sh = J.cyl(.012, .012, .42, 6, alu, -.25, 0, 0, dec); sh.rotation.z = Math.PI / 2;
  J.cyl(.065, .065, .08, 12, met, -.4, 0, 0, dec).rotation.z = Math.PI / 2;
  J.cyl(.018, .018, .03, 8, blk, -.47, 0, 0, dec).rotation.z = Math.PI / 2;
  // the tube: optical axis along +z, raised toward the window
  const ota = new THREE.Group(); ota.position.set(0, 1.42, 0); ota.rotation.x = -.42; g.add(ota);
  const tube = J.cyl(.085, .085, .9, 16, wht, 0, 0, 0, ota); tube.rotation.x = Math.PI / 2;
  const dew = J.cyl(.095, .093, .24, 16, blk, 0, 0, .55, ota); dew.rotation.x = Math.PI / 2;
  const lens = new THREE.Mesh(new THREE.CircleGeometry(.08, 16), J.col(0x0e1a2a, { spec: 0xaaccff, shin: 120 })); lens.position.z = .47; ota.add(lens);
  J.cyl(.088, .088, .05, 16, blk, 0, 0, -.46, ota).rotation.x = Math.PI / 2;        // rear cell
  for (const z of [-.2, .2]) { J.cyl(.1, .1, .035, 16, blk, 0, 0, z, ota).rotation.x = Math.PI / 2; J.box(.03, .04, .03, alu, 0, .1, z, ota); }
  J.box(.05, .03, .55, alu, 0, -.105, 0, ota);                                      // dovetail bar
  J.box(.06, .05, .06, blk, 0, -.08, 0, ota);
  for (const z of [-.3, .5]) J.cyl(.012, .012, .02, 6, J.col(0xb8572a), .062, .062, z, ota);   // a little rust-red trim on the bolts
  // finder scope on its bracket
  for (const z of [-.12, .08]) J.box(.02, .07, .02, blk, .07, .11, z, ota);
  const fd = J.cyl(.022, .022, .26, 10, blk, .07, .15, -.02, ota); fd.rotation.x = Math.PI / 2;
  J.cyl(.026, .022, .05, 10, blk, .07, .15, .13, ota).rotation.x = Math.PI / 2;
  // focuser, star diagonal and eyepiece pointing up for a tired neck
  const fc = J.cyl(.035, .035, .14, 10, met, 0, 0, -.56, ota); fc.rotation.x = Math.PI / 2;
  J.cyl(.008, .008, .07, 5, alu, .04, 0, -.54, ota).rotation.z = Math.PI / 2; J.cyl(.008, .008, .07, 5, alu, -.04, 0, -.54, ota).rotation.z = Math.PI / 2;
  J.box(.055, .055, .055, blk, 0, 0, -.65, ota);
  J.cyl(.025, .025, .1, 10, blk, 0, .07, -.65, ota); J.cyl(.03, .03, .025, 10, J.col(0x2a2a2a), 0, .12, -.65, ota);
  // a small plate on the tube
  const pl = new THREE.Mesh(new THREE.PlaneGeometry(.2, .035), J.M('teleLbl', { basic: true, po: true, tex: J.textTex('ODYSSEY 9 · D150 F1200', 160, 24, '#e9e7df', '#2a2a2a', 'bold 13px monospace') }));
  pl.position.set(.087, 0, .1); pl.rotation.y = Math.PI / 2; ota.add(pl);
  return g;
};
J.rtp.galleySeat = (parent) => {
  const g = new THREE.Group(); parent.add(g); const mt = C(0x6a6e72, { spec: 0x999999, shin: 30 });
  J.cyl(.2, .2, .07, 10, C(0x34383c), 0, .46, 0, g);                 // cushion
  J.cyl(.21, .21, .02, 10, mt, 0, .42, 0, g);                        // rim
  J.cyl(.035, .045, .4, 6, mt, 0, .21, 0, g);                        // post
  J.cyl(.15, .17, .03, 10, mt, 0, .015, 0, g);                       // bolted foot
  for (let i = 0; i < 4; i++) { const a = i * Math.PI / 2 + .4; J.box(.025, .015, .025, C(0x2a2a2a), Math.cos(a) * .12, .035, Math.sin(a) * .12, g); }
  return g;
};
J.rtp.deck = (parent) => {
  const g = new THREE.Group(); parent.add(g);
  J.box(.26, .07, .16, C(0x0d0d0f, { spec: 0x444444, shin: 40 }), 0, .035, 0, g);
  for (const x of [-.05, .05]) J.cyl(.016, .016, .02, 6, C(0xcfcac0), x, .08, -.02, g);
  J.box(.05, .03, .005, C(0x333333), .08, .04, .081, g);
  J.box(.12, .005, .03, C(0xd8cfa8), -.03, .071, .05, g);                                  // masking tape
  return g;
};
J.rtp.plug = (parent) => { const g = new THREE.Group(); parent.add(g); J.cyl(.03, .03, .12, 8, C(0xf0eee6), 0, 0, 0, g).rotation.x = Math.PI / 2; J.box(.012, .012, .04, C(0xb8a060), -.01, 0, -.08, g); J.box(.012, .012, .04, C(0xb8a060), .01, 0, -.08, g); return g; };
J.rtp.cupboard = (parent) => {
  const g = new THREE.Group(); parent.add(g); const w = J.M('cabw', { tex: 'panel', flat: true });
  J.box(.9, .7, .45, w, 0, 1.15, 0, g);
  J.box(.86, .66, .02, C(0x1a1a1a), 0, 1.15, .215, g);
  const bulb = J.sph(.035, 6, 4, J.M('bulbW', { basic: true, color: 0xffd28a }), 0, 1.4, .05, g);
  const door = new THREE.Group(); door.position.set(0, .8, .235); g.add(door);                  // hinged at the bottom: swings toward the floor
  J.box(.88, .68, .03, C(0x6c7276, { spec: 0x333333, shin: 12 }), 0, .34, 0, door);
  const handle = J.box(.14, .03, .04, C(0xb8b8b0, { spec: 0xffffff, shin: 60 }), 0, .6, .03, door);
  return { g, door, bulb, handle };
};
J.rtp.radioPanel = (parent, labels) => {
  const g = new THREE.Group(); parent.add(g);
  J.box(1.2, .55, .12, C(0x3a3e42), 0, 0, 0, g);
  const crt = J.box(.36, .28, .03, J.M('crtOff', { basic: true, color: 0x0c1a10 }), -.3, .06, .07, g);
  for (const x of [.18, .42]) { J.box(.18, .18, .02, C(0x111111), x, .08, .07, g); for (let i = 0; i < 4; i++) J.box(.16, .01, .025, C(0x2a2a2a), x, .02 + i * .04, .075, g); }
  const keys = labels.map((lb, i) => {
    const kx = -.35 + i * .35, key = J.box(.22, .07, .06, C(0x8a8e92, { spec: 0x666666, shin: 20 }), kx, -.17, .09, g);
    const lamp = J.box(.05, .03, .02, J.M('klOff', { basic: true, color: 0x302a10 }), kx, -.11, .1, g);
    const lab = new THREE.Mesh(new THREE.PlaneGeometry(.26, .045), J.M('klab' + lb, { basic: true, po: true, tex: J.textTex(lb, 96, 16, '#1a1a1a', '#e8e2d0', 'bold 10px monospace') })); lab.position.set(kx, -.235, .065); g.add(lab);
    return { key, lamp, label: lb, set(on) { lamp.material = J.M(on ? 'klOn' : 'klOff', { basic: true, color: on ? 0xffc040 : 0x302a10 }); key.position.z = on ? .075 : .09; } };
  });
  return { g, keys, crt };
};
// a canvas screen whose drawing we update by hand
J.rtp.screen = (parent, w, h, cw = 160, ch = 120) => {
  const c = document.createElement('canvas'); c.width = cw; c.height = ch; const x = c.getContext('2d');
  const tex = J.canvasTex(c, false), m = new THREE.Mesh(new THREE.PlaneGeometry(w, h), new THREE.MeshBasicMaterial({ map: tex }));
  parent.add(m); m.userData.rtScreen = [w, h];
  if (w * h > .05) J.box(w + .06, h + .06, .03, C(0x1c1f22), 0, 0, -.022, m);   // a bezel, so the picture is not a sheet of paper in the air
  return { m, c, x, tex, draw(fn) { fn(x, cw, ch); tex.needsUpdate = true; } };
};
J.rtp.mast = (parent) => {
  const g = new THREE.Group(); parent.add(g); const mt = C(0x8a8e92);
  J.cyl(.05, .07, 2.6, 6, mt, 0, 1.3, 0, g);
  const vane = new THREE.Group(); vane.position.y = 2.6; g.add(vane);
  J.box(.6, .6, .04, C(0x0a0a0a), 0, 0, .1, vane); J.cyl(.08, .08, .2, 6, C(0x333333), 0, 0, 0, vane).rotation.x = Math.PI / 2;
  return { g, vane };
};
J.rtp.board = (parent, label) => { const g = new THREE.Group(); parent.add(g); J.box(.06, 1.2, .06, C(0x666666), 0, .6, 0, g); const p = new THREE.Mesh(new THREE.PlaneGeometry(1, .7), J.M('brd' + label, { basic: true, tex: J.textTex(label, 96, 64, '#e8e4d8', '#1a1a1a', 'bold 22px monospace') })); p.position.set(0, 1.4, .04); g.add(p); return g; };
J.rtp.buoy = (parent) => { const g = new THREE.Group(); parent.add(g); J.sph(.35, 8, 6, C(0xe86a1a, { spec: 0xffffff, shin: 30 }), 0, 0, 0, g); J.cyl(.02, .02, .5, 4, C(0x333333), 0, .4, 0, g); J.sph(.05, 5, 3, J.M('buoyL', { basic: true, color: 0xffa040 }), 0, .66, 0, g); return g; };
})();
