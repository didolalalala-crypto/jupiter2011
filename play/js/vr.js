'use strict';
/* Jüpiter 2011, VR (WebXR): the same game in a headset.
   Your head is the camera; the left stick walks where you look, the right stick turns in steps, the right hand holds
   the weapon and the torch. Everything the page shows as HTML (subtitles, the prompt, menus, choices) is drawn on a
   panel that floats in front of you. The controllers are laid onto a standard pad, so pad.js does the rest. */
(() => {
const R = J.R, G = J.G, P = G.P, $ = J.$, T = (tr, en) => J.tx(en, tr);
const VR = J.VR = { on: false, supported: false, turn: 0, session: null };
if (!R.xr) return;
R.xr.enabled = true;
R.xr.setReferenceSpaceType('local-floor');
R.xr.setFramebufferScaleFactor(.8);

const rig = VR.rig = new THREE.Group(); rig.name = 'vrRig';
const headLocal = new THREE.Vector3(0, 1.62, 0), headQ = new THREE.Quaternion();
let prevHL = null, override = false, lastYaw = 0, turnArmed = true;

/* ---------- hands ---------- */
const ctl = [0, 1].map(i => { const c = R.xr.getController(i); c.userData.hand = ''; c.addEventListener('connected', e => { c.userData.hand = e.data.handedness; c.userData.src = e.data; }); c.addEventListener('disconnected', () => { c.userData.hand = ''; c.userData.src = null; }); rig.add(c); return c; });
const hand = (h) => ctl.find(c => c.userData.hand === h) || null;
// what the right hand holds: the weapon (the first-person model, moved from its own little scene), the torch and a faint aiming line
const holder = new THREE.Group();
const holdLight = new THREE.PointLight(0xffffff, 0, 1.2, 2); holder.add(holdLight);
const laser = new THREE.Mesh(new THREE.BoxGeometry(.004, .004, 4), new THREE.MeshBasicMaterial({ color: 0xff3020, transparent: true, opacity: .35, depthWrite: false }));
laser.position.z = -2.05; holder.add(laser);
// a plain stub for a hand with nothing in it, so you can see where your hands are
const stubM = new THREE.MeshBasicMaterial({ color: 0x3a3c40 });
const stubs = ctl.map(c => { const m = new THREE.Mesh(new THREE.BoxGeometry(.035, .03, .1), stubM); m.position.z = .03; c.add(m); return m; });

/* ---------- the floating panel (everything the page would show) ---------- */
const hc = document.createElement('canvas'); hc.width = 1280; hc.height = 800;
const hx = hc.getContext('2d'), htex = new THREE.CanvasTexture(hc); htex.minFilter = THREE.LinearFilter;
const hud = new THREE.Mesh(new THREE.PlaneGeometry(1.28, .8), new THREE.MeshBasicMaterial({ map: htex, transparent: true, depthTest: false, depthWrite: false, fog: false }));
hud.position.set(0, -.04, -1.35); hud.renderOrder = 999; hud.frustumCulled = false;
// fading to black (scene changes, title cards, hiding in a locker) and the red of being hurt
const shell = (col) => { const m = new THREE.Mesh(new THREE.SphereGeometry(.3, 12, 8), new THREE.MeshBasicMaterial({ color: col, side: THREE.BackSide, transparent: true, opacity: 0, depthTest: false, depthWrite: false, fog: false })); m.renderOrder = 998; m.frustumCulled = false; return m; };
const black = shell(0x000000), red = shell(0x8a0000); red.renderOrder = 997;

const vis = (id) => { const e = $(id); return !!e && !e.classList.contains('hide') && getComputedStyle(e).display !== 'none'; };
const txt = (id) => { const e = $(id); return e && vis(id) ? (e.innerText || '').trim() : ''; };
const wrap = (s, w) => { const out = []; for (const para of String(s).split('\n')) { let line = ''; for (const word of para.split(' ')) { const t = line ? line + ' ' + word : word; if (hx.measureText(t).width > w && line) { out.push(line); line = word; } else line = t; } out.push(line); } return out; };
const box = (x, y, w, h, a = .62) => { hx.fillStyle = `rgba(0,0,0,${a})`; hx.fillRect(x, y, w, h); };
const lines = (arr, x, y, lh, col = '#ece6d6', align = 'center') => { hx.textAlign = align; hx.fillStyle = col; arr.forEach((l, i) => hx.fillText(l, x, y + i * lh)); };
const FOCUSABLE = 'button, select, input[type=range], [data-nav]';
const shown = (e) => { const r = e.getBoundingClientRect(); if (r.width < 2 || r.height < 2 || e.disabled) return false; const st = getComputedStyle(e); return st.visibility !== 'hidden' && st.display !== 'none'; };
const itemText = (e) => {
  if (e.tagName === 'SELECT') { const lab = (e.closest('label, .row') || e.parentElement).innerText.split('\n')[0].trim(); return lab + ': ' + (e.options[e.selectedIndex] ? e.options[e.selectedIndex].text : ''); }
  if (e.type === 'range') { const lab = (e.closest('label, .row') || e.parentElement).innerText.split('\n')[0].trim(); return lab + ': ' + e.value; }
  return (e.innerText || e.textContent || '').replace(/\s+/g, ' ').trim();
};
let sig = '', lastDraw = 0;
function drawHud(now) {
  const ctx = (J.PAD && J.PAD.ctx) || '', menuId = ctx.startsWith('menu:') ? ctx.slice(5) : '';
  const sub = txt('sub'), prompt = $('prompt') ? $('prompt').textContent : '', obj = txt('obj'), toast = txt('toast');
  const card = +$('card').style.opacity > .05 ? ($('card').innerText || '').trim() : '';
  const insp = vis('insp'), vf = vis('vf'), camv = vis('camv') ? txt('cvT') : '', hold = vis('hold');
  let menu = null;
  if (menuId && $(menuId)) {
    const root = $(menuId), items = [...root.querySelectorAll(FOCUSABLE)].filter(shown);
    const h = root.querySelector('h1, h2, h3');
    menu = { id: menuId, title: menuId === 'choice' ? ($('chT').textContent || '') : (h ? h.innerText.trim() : ''), items: items.map(e => [itemText(e), e.classList.contains('padf')]), body: items.length < 3 && menuId !== 'choice' ? (root.innerText || '').trim().slice(0, 900) : '' };
  }
  const s = JSON.stringify([ctx, sub, prompt, obj, toast, card, insp, vf, camv, hold, menu, Math.round(P.hp || 0), Math.round(P.bat || 0), G.mode]);
  if (s === sig && !insp && !vf && now - lastDraw < 500) return;
  sig = s; lastDraw = now;
  const W = hc.width, H = hc.height;
  hx.clearRect(0, 0, W, H); hx.textBaseline = 'top';
  if (menu) {
    const talk = menu.id === 'choice' && $('choice').classList.contains('talk');
    const y0 = talk ? H * .38 : 70;
    if (!talk) box(120, 40, W - 240, H - 80, .8);
    hx.font = "40px 'Pixelify Sans', sans-serif";
    if (menu.title && !talk) lines([menu.title], W / 2, y0, 48, '#f2c94c');
    hx.font = "30px 'VT323', monospace";
    let y = y0 + (menu.title && !talk ? 64 : 0);
    if (menu.body) { const ls = wrap(menu.body, W - 320).slice(0, 13); lines(ls, W / 2, y, 34, '#cfc8b6'); y += ls.length * 34 + 16; }
    const fi = Math.max(0, menu.items.findIndex(i => i[1])), from = Math.max(0, Math.min(fi - 4, menu.items.length - 10));
    hx.font = "34px 'VT323', monospace";
    menu.items.slice(from, from + 10).forEach(([t, f], i) => {
      const yy = y + i * 46; if (f) { box(W / 2 - 360, yy - 4, 720, 42, .7); hx.fillStyle = '#f2c94c'; hx.textAlign = 'left'; hx.fillText('▶', W / 2 - 350, yy); }
      lines([t.length > 46 ? t.slice(0, 45) + '…' : t], W / 2, yy, 0, f ? '#ffffff' : '#bdb6a4');
    });
  } else if (G.mode === 'game') {
    hx.font = "30px 'VT323', monospace";
    if (obj) { const ls = wrap(obj, 760).slice(0, 2); box(60, 40, 800, 12 + ls.length * 32); lines(ls, 76, 46, 32, '#f2c94c', 'left'); }
    if (camv) { box(W / 2 - 420, 110, 840, 48); lines([camv], W / 2, 118, 0, '#ece6d6'); }
    if (toast) { const ls = wrap(toast, 900).slice(0, 4); box(W / 2 - 470, 170, 940, 14 + ls.length * 32); lines(ls, W / 2, 177, 32); }
    if (prompt) { hx.font = "32px 'VT323', monospace"; const w = hx.measureText(prompt).width + 36; box(W / 2 - w / 2, H * .56, w, 44, .66); lines([prompt], W / 2, H * .56 + 6, 0, '#f4eedb'); }
    if (hold) { box(W / 2 - 120, H * .56 + 52, 240, 10, .6); const pr = parseFloat(($('hold').firstElementChild || {}).style?.width) || 0; hx.fillStyle = '#f2c94c'; hx.fillRect(W / 2 - 120, H * .56 + 52, 2.4 * pr, 10); }
    // health and torch, small, low on the left
    hx.fillStyle = 'rgba(0,0,0,.5)'; hx.fillRect(60, H - 70, 300, 30); hx.fillStyle = '#d23c2c'; hx.fillRect(64, H - 66, 292 * J.clamp((P.hp || 0) / (P.maxhp || 100), 0, 1), 10); hx.fillStyle = '#f2c94c'; hx.fillRect(64, H - 52, 292 * J.clamp((P.bat || 0) / 100, 0, 1), 8);
  }
  if (insp || vf) {
    const src = insp ? $('inspC') : $('vf'), r = Math.min((W - 300) / src.width, (H * .62) / src.height);
    const w = src.width * r, h = src.height * r; hx.fillStyle = '#000'; hx.fillRect(W / 2 - w / 2 - 6, 54, w + 12, h + 12); hx.drawImage(src, W / 2 - w / 2, 60, w, h);
    if (insp) { hx.font = "26px 'VT323', monospace"; lines([T('A / B: kapat · sol çubuk: yakınlaştır', 'A / B: close · left stick: zoom')], W / 2, 76 + h, 0, '#9a9484'); }
  }
  if (card) { hx.font = "44px 'Pixelify Sans', sans-serif"; const ls = wrap(card.replace(/\n+/g, '\n'), W - 300).slice(0, 7); lines(ls, W / 2, H / 2 - ls.length * 26, 52, '#ece6d6'); }
  if (sub) { hx.font = "32px 'VT323', monospace"; const ls = wrap(sub.replace(/\n+/g, ' \n'), W - 260).slice(-3); box(110, H - 78 - ls.length * 36 - 40, W - 220, ls.length * 36 + 18, .66); lines(ls, W / 2, H - 78 - ls.length * 36 - 32, 36); }
  htex.needsUpdate = true;
}

/* ---------- the controllers as one standard pad ---------- */
const btn = (gp, i) => { const b = gp && gp.buttons[i]; return b ? (b.value || (b.pressed ? 1 : 0)) : 0; };
const B = (v) => ({ pressed: v > .45, value: v, touched: v > 0 });
const pulse = (k, ms) => { for (const c of ctl) { const g = c.userData.src && c.userData.src.gamepad, h = g && g.hapticActuators && g.hapticActuators[0]; if (h && h.pulse) try { h.pulse(Math.min(1, k), ms); } catch (e) { } } };
const actuator = { type: 'dual-rumble', effects: ['dual-rumble'], playEffect(kind, p) { pulse(Math.max(p.strongMagnitude || 0, p.weakMagnitude || 0, p.leftTrigger || 0, p.rightTrigger || 0), p.duration || 80); return Promise.resolve('complete'); }, reset() { return Promise.resolve('complete'); } };
function readPad() {
  const L = hand('left'), Rh = hand('right'), lg = L && L.userData.src && L.userData.src.gamepad, rg = Rh && Rh.userData.src && Rh.userData.src.gamepad;
  if (!lg && !rg) { J.vrPad = null; return 0; }
  const lx = lg ? lg.axes[2] || 0 : 0, ly = lg ? lg.axes[3] || 0 : 0, rx = rg ? rg.axes[2] || 0 : 0, ry = rg ? rg.axes[3] || 0 : 0;
  const ctx = (J.PAD && J.PAD.ctx) || '', playing = ctx === 'play' || ctx === 'cine';
  const b = Array(17).fill(0);
  b[0] = btn(rg, 4);            // A: use / select
  b[1] = btn(rg, 5);            // B: torch / back
  b[2] = btn(rg, 1);            // right grip: reload, skip a scene
  b[3] = btn(lg, 4);            // X: jump
  b[4] = btn(lg, 1);            // left grip: run (held)
  b[6] = btn(lg, 0);            // left trigger: next weapon
  b[7] = btn(rg, 0);            // right trigger: fire
  b[8] = btn(lg, 3);            // left stick click: what do I do?
  b[9] = btn(lg, 5);            // Y: pause
  b[11] = btn(rg, 3);           // right stick click: previous weapon / back
  b[12] = ry < -.7 ? 1 : 0; b[13] = ry > .7 ? 1 : 0;       // right stick up / down: the d-pad (Room Tone keys)
  if (!playing) { b[14] = rx < -.7 ? 1 : 0; b[15] = rx > .7 ? 1 : 0; }
  J.vrPad = { id: 'WebXR controllers (STANDARD GAMEPAD)', index: 90, mapping: 'standard', connected: true, timestamp: performance.now(), buttons: b.map(B), axes: [lx, ly, 0, 0], vibrationActuator: actuator };
  return playing ? rx : 0;
}

/* ---------- each frame: before the game moves, and the render ---------- */
const yawOf = (q) => { const f = new THREE.Vector3(0, 0, -1).applyQuaternion(q); return Math.atan2(-f.x, -f.z); };
const rot = (x, z, t) => [x * Math.cos(t) + z * Math.sin(t), -x * Math.sin(t) + z * Math.cos(t)];
VR.pre = () => {
  const rx = readPad();
  // turning in 30° steps with the right stick
  if (Math.abs(rx) < .35) turnArmed = true;
  else if (turnArmed && Math.abs(rx) > .7) { turnArmed = false; VR.turn -= Math.sign(rx) * Math.PI / 6; if (J.A && J.A.tone) J.A.tone(500, .02, 'sine', .03); }
  if (J.padTick) J.padTick();
  // walking around the room moves you in the game too (the walls still stop you)
  if (prevHL && !override && G.mode === 'game' && !G.paused && G.L && !P.seat && !P.frozen && !P.hidden && !P.dead) {
    const [dx, dz] = rot(headLocal.x - prevHL.x, headLocal.z - prevHL.z, VR.turn);
    if (Math.hypot(dx, dz) < .5) { let nx = P.x + dx, nz = P.z + dz; if (!P.noclip) { const c = J.collide(nx, nz, .33, P.y, 1.75); nx = c.x; nz = c.z; } const L = G.L; if (L.bounds) { nx = J.clamp(nx, L.bounds[0], L.bounds[2]); nz = J.clamp(nz, L.bounds[1], L.bounds[3]); } P.x = nx; P.z = nz; }
  }
  prevHL = headLocal.clone();
};
VR.render = () => {
  const cam = J.cam, gp = cam.position.clone(), gq = cam.quaternion.clone();
  const eye = P.eye || 1.62, exp = new THREE.Vector3(P.x, P.y + eye, P.z);
  // the game turned you (a new position, a scene facing somewhere): turn the room with it
  if (G.mode === 'game' && Math.abs(J.angDiff(lastYaw, P.yaw)) > .3) VR.turn += J.angDiff(lastYaw, P.yaw);
  const ov = G.mode !== 'game' || gp.distanceTo(exp) > .9;
  if (ov && !override) VR.turn = yawOf(gq) - yawOf(headQ);   // a set camera (a cutscene, a security feed): look the way it looks
  override = ov;
  rig.rotation.set(0, VR.turn, 0);
  const [ox, oz] = rot(headLocal.x, headLocal.z, VR.turn);
  if (ov) rig.position.set(gp.x - ox, gp.y - headLocal.y, gp.z - oz);
  else rig.position.set(P.x - ox, P.y + (eye - 1.62), P.z - oz);
  if (!rig.parent) J.scene.add(rig);
  // what the right hand holds
  const rh = hand('right');
  if (rh && holder.parent !== rh) rh.add(holder);
  const armed = !!(J.WPN && J.WPN[P.cur]);
  const vmOn = J.vmRoot.visible && G.mode === 'game';
  laser.visible = armed && vmOn; holdLight.intensity = vmOn ? .5 : 0;
  stubs.forEach((m, i) => { m.visible = !(ctl[i] === rh && vmOn && armed); });
  J.snapU.value.set(0, 0);
  // fades and hurt
  black.material.opacity = Math.max(+$('fade').style.opacity || 0, J.post.uFade.value || 0, P.hidden ? .82 : 0);
  red.material.opacity = Math.min(.45, (J.post.uRed.value || 0) * .5);
  drawHud(performance.now());
  // the headset decides where the camera is; it is parented to the rig for the render, then put back with its world pose
  rig.add(cam);
  R.setRenderTarget(null);
  R.setClearColor(J.scene.fog ? J.scene.fog.color : 0x000000, 1);
  R.clear();
  R.render(J.scene, cam);
  headLocal.copy(cam.position); headQ.copy(cam.quaternion);
  const m = cam.matrixWorld.clone(); J.scene.add(cam); m.decompose(cam.position, cam.quaternion, cam.scale); cam.updateMatrixWorld(true);
  // the game looks where your head looks
  const f = new THREE.Vector3(0, 0, -1).applyQuaternion(cam.quaternion);
  if (G.mode === 'game' && !ov) { P.yaw = Math.atan2(-f.x, -f.z); P.pitch = Math.asin(J.clamp(f.y, -1, 1)); }
  lastYaw = P.yaw;
};
const tmpO = new THREE.Vector3(), tmpD = new THREE.Vector3();
VR.aimO = () => { const rh = hand("right"); if (!rh) return null; return rh.getWorldPosition(new THREE.Vector3()); };
VR.aimD = () => { const rh = hand('right'); if (!rh) return null; const q = new THREE.Quaternion(); rh.getWorldQuaternion(q); return tmpD.set(0, 0, -1).applyQuaternion(q).normalize(); };

const render0 = J.render; J.render = () => { if (VR.on) VR.render(); else render0(); };

/* ---------- going in and coming out ---------- */
const saved = {};
function begin(session) {
  VR.on = true; VR.session = session; prevHL = null; override = false; lastYaw = P.yaw; VR.turn = P.yaw;
  J.snapU.value.set(0, 0);                       // no vertex jitter in a headset: each eye would wobble differently
  J.scene.add(rig);
  // the weapon model joins the world, in the right hand; the torch goes with it
  saved.vmPos = J.vmRoot.position.clone(); J.vmRoot.position.set(-.2, .19, .44); holder.add(J.vmRoot);
  holder.add(J.flash); holder.add(J.flashT); J.flash.position.set(0, .02, -.06); J.flashT.position.set(0, 0, -5);
  J.cam.add(hud); J.cam.add(black); J.cam.add(red);
  document.body.classList.add('vr');
  showButtons();
  if (J.ui && J.ui.toast) J.ui.toast(T('VR: sol çubuk yürür, sağ çubuk döndürür · sağ tetik ateş · A kullan · X zıpla · sol grip koş · Y duraklat', 'VR: left stick walks, right stick turns · right trigger fires · A uses · X jumps · left grip runs · Y pauses'), 7);
}
function end() {
  VR.on = false; VR.session = null; J.vrPad = null;
  J.scene.add(J.cam); J.cam.position.set(P.x, P.y + (P.eye || 1.62), P.z); J.cam.rotation.set(P.pitch || 0, P.yaw || 0, 0);
  J.vmScene.add(J.vmRoot); if (saved.vmPos) J.vmRoot.position.copy(saved.vmPos);
  J.cam.add(J.flash); J.cam.add(J.flashT); J.flash.position.set(.25, -.15, 0); J.flashT.position.set(.1, -.2, -5);
  J.cam.remove(hud); J.cam.remove(black); J.cam.remove(red);
  J.scene.remove(rig);
  document.body.classList.remove('vr');
  J.resize();
  showButtons();
}
VR.enter = async () => {
  if (VR.session) return;
  try {
    if (!navigator.xr) throw new Error(T('bu tarayıcıda WebXR yok', 'no WebXR in this browser'));
    const s = await navigator.xr.requestSession('immersive-vr', { optionalFeatures: ['local-floor', 'bounded-floor'] });
    s.addEventListener('end', end);
    await R.xr.setSession(s);
    begin(s);
  } catch (e) { if (J.ui && J.ui.toast) J.ui.toast(T('VR başlatılamadı: ', 'Could not start VR: ') + (e && e.message ? e.message : e), 5); }
};
VR.exit = () => { if (VR.session) VR.session.end(); };
function showButtons() {
  for (const id of ['bVR', 'pVR']) { const b = $(id); if (!b) continue; b.classList.toggle('hide', !VR.supported); b.textContent = VR.on ? T('VR\'dan çık', 'Leave VR') : T('VR\'da oyna', 'Play in VR'); }
}
for (const id of ['bVR', 'pVR']) { const b = $(id); if (b) b.addEventListener('click', () => { if (VR.on) VR.exit(); else VR.enter(); }); }
// is there a headset? asked again now and then: a headset (or a simulator) can be switched on after the page has opened
VR.check = () => { const xr = navigator.xr; if (!xr || !xr.isSessionSupported) return; xr.isSessionSupported('immersive-vr').then(ok => { ok = !!ok; if (ok !== VR.supported) { VR.supported = ok; showButtons(); } }).catch(() => { }); };
VR.check(); setInterval(() => { if (!VR.on) VR.check(); }, 2500);
if (navigator.xr && navigator.xr.addEventListener) navigator.xr.addEventListener('devicechange', VR.check);
if (J.EN) Object.assign(J.EN, { 'VR\'da oyna': 'Play in VR', 'VR\'dan çık': 'Leave VR' });
})();
