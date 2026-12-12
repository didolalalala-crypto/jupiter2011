'use strict';
/* The connecting tunnel between two maps: a short closed walkway, metal all round, glass along the upper half of both sides. */
(() => {
const G = J.G, P = G.P, A = J.A, RT = J.RT, T = J.tx;
const LEN = 14, W = 2.4, H = 2.6;
J.CONNECTOR = (kind, name, enterText, o = {}) => ({
  rt: true, connector: true, crew: 'case', cam: 3, quiet: true, amb: null,
  title: ['Connecting tunnel', 'Bağlantı tüneli'], place: [name, name], date: o.date || '', clock: o.clock || [0, 0, 0],
  help: 'Bağlantı tüneli. Sonundaki kapıya yürü ve E ile aç.',
  build(L) {
    RT.exterior(L, kind);
    J.groundFn = () => 0;
    const metal = J.M('tunMetal', { tex: 'panel' }), floor = J.M('tunFloor', { tex: 'grate' }), dark = J.col(0x2a2c30, { spec: 0x888888, shin: 30 });
    const glass = J.M('tunGlass', { color: 0x9fc0d8, op: .18, dw: false, spec: 0xffffff, shin: 90 });
    const hz = J.M('tunHaz', { tex: 'hazard' }), z0 = -LEN / 2;
    J.box(W, .1, LEN, floor, 0, -.05, z0, L.root);                 // floor
    J.box(W, .12, LEN, metal, 0, H, z0, L.root);                   // roof: closed metal
    for (const s of [-1, 1]) {
      J.box(.1, 1.25, LEN, metal, s * W / 2, .62, z0, L.root);     // lower half of the side: metal
      J.box(.04, 1.0, LEN, glass, s * W / 2, 1.75, z0, L.root);    // upper half: glass
      J.box(.1, .35, LEN, metal, s * W / 2, H - .17, z0, L.root);  // strip under the roof
      J.box(.06, .06, LEN, J.col(0xd4a41e), s * (W / 2 - .08), .9, z0, L.root);   // handrail
    }
    for (let z = 0; z >= -LEN; z -= 2) {                           // ribs
      for (const s of [-1, 1]) J.box(.16, H, .14, dark, s * W / 2, H / 2, z, L.root);
      J.box(W, .16, .14, dark, 0, H - .05, z, L.root);
    }
    // the door you came through (shut) and the one at the far end
    J.box(W, H, .15, metal, 0, H / 2, .35, L.root); J.box(1.1, 2.1, .05, hz, 0, 1.05, .26, L.root);
    J.box(W, H, .15, metal, 0, H / 2, -LEN - .1, L.root); L.farDoor = J.box(1.1, 2.1, .05, hz, 0, 1.05, -LEN - .01, L.root);
    L.lamp = J.box(.12, .12, .04, J.M('tunLampR', { basic: true, color: 0xff3020 }), .75, 1.7, -LEN, L.root);
    for (let z = -1.5; z > -LEN; z -= 4) { J.box(.5, .04, .12, J.M('tunStrip', { basic: true, color: 0xe8f0ff }), 0, H - .07, z, L.root); L.light(0, H - .3, z, 0xdfe8ff, 1.15, 7, { always: true }); }
    J.hemi.intensity = Math.max(J.hemi.intensity, .55);
    // what the tunnel joins, seen through the glass: a hull at each end, or the Odyssey and the station
    if (kind === 'europa') {
      const sh = J.makeShip(); sh.scale.setScalar(1.4); sh.position.set(-4, 1.3, 4.2); sh.rotation.y = Math.PI / 2; L.root.add(sh); L.light(-6, 4, 2, 0xdfe8ff, 1.2, 16, { always: true });
      const st = J.makeStation(); st.scale.setScalar(1.3); st.position.set(7, 1.3, -LEN - 22); st.rotation.y = -Math.PI / 2; L.root.add(st); L.light(9, 6, -LEN - 6, 0xffd8a0, 1.6, 26, { always: true });
      L.light(0, 4, -LEN - 4, 0xffd8a0, .9, 14, { always: true });
    } else {
      const hm = J.M('modHull', { tex: 'hull' });
      for (const z of [3.9, -LEN - 3.9]) { const c = J.cyl(3.6, 3.6, 22, 14, hm, 0, 1.3, z, L.root); c.rotation.z = Math.PI / 2; for (let i = 0; i < 5; i++) J.box(.5, .3, .1, J.M('shipPort', { basic: true, color: 0xffd9a0 }), -8 + i * 4, 2.2, z + (z > 0 ? -3.62 : 3.62), L.root); J.box(22.2, .4, .4, J.col(0x2a2c30), 0, 4.9, z, L.root); }
    }
    L.bounds = [-W / 2 + .35, -LEN + .45, W / 2 - .35, .05];
    L.noJump = true;
  },
  stages: [async (L) => {
    RT.setPos(0, -.3, 0);
    A.door(.5);
    if (enterText) { const et = Array.isArray(enterText) ? T(...enterText) : enterText; J.ui.toast(et, J.readTime(et)); }
    L.obj(T('Walk to the door at the end of the tunnel', 'Tünelin sonundaki kapıya yürü'), [0, 1.2, -LEN + .6]);
    let half = false;
    L.every(() => { if (!half && P.z < -LEN / 2) { half = true; if (o.mid) o.mid(L); } });
    await L.until(() => P.z < -LEN + 2.2);
    L.lamp.material = J.M('tunLampG', { basic: true, color: 0x40ff60 }); A.beep(1300, .1);
    let ok = false;
    L.interact(0, 1.2, -LEN + .4, () => T('Open the door', 'Kapıyı aç'), () => { ok = true; }, { once: true, r: 2.6 });
    await L.until(() => ok);
    L.obj('', null); A.door(.7);
    await J.ui.fade(1, .6);
  }]
});
})();
