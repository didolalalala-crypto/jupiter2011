'use strict';
/* Jüpiter 2011, game controllers: Xbox, PlayStation, Switch Pro and any standard pad.
   Like the touch layer, it speaks the game's own input: the sticks become J.tmove and mouse movement, the buttons
   send the same key events a keyboard would. Menus are walked with the d-pad or stick, A/✕ presses, B/○ goes back.
   Rumble comes from what happens in the game (hits, shots, the ship shaking, a Keis close by); on Xbox pads the
   triggers kick on their own. */
(() => {
const G = J.G, P = G.P, A = J.A, $ = J.$;
const TR = () => J.set.lang !== 'en';
const tx = (tr, en) => TR() ? tr : en;
const vis = (id) => { const e = $(id); return !!e && !e.classList.contains('hide'); };
const body = document.body;
for (const [k, v] of Object.entries({ padVib: 1, padTrig: 1, padLook: 1, padInv: 0, padTv: 'auto', padRun: 'lb' })) if (J.set[k] === undefined) J.set[k] = v;
if (J.set.padRun !== 'lb' && J.set.padRun !== 'lbstick') J.set.padRun = 'lb';
// Xbox Edge treats the pad as a mouse cursor unless the page asks for it as a pad
try { navigator.gamepadInputEmulation = 'gamepad'; } catch (e) { }
const CONSOLE = /Xbox|PlayStation|Nintendo|SMART-TV|SmartTV|Tizen|Web0S|webOS|CrKey|BRAVIA|AFT[A-Z]/i.test(navigator.userAgent);

const PAD = J.PAD = { active: false, kind: 'xbox', idx: -1, id: '', ctx: 'none' };
const kindOf = (id) => {
  const s = (id || '').toLowerCase();
  if (/webxr/.test(s)) return 'xr';
  // Xbox first: an Xbox Series pad calls itself "Xbox Wireless Controller", and "wireless controller" alone is Sony's name
  if (/045e|xbox|xinput|x-box/.test(s)) return 'xbox';
  if (/054c|dualsense|dualshock|playstation|wireless controller|ps[345]/.test(s)) return 'ps';
  if (/057e|nintendo|pro controller|joy-con/.test(s)) return 'nin';
  return 'gen';
};
// names by the button's place on the pad (standard mapping): a = bottom, b = right, x = left, y = top
const NAMES = {
  xbox: { a: 'A', b: 'B', x: 'X', y: 'Y', lb: 'LB', rb: 'RB', lt: 'LT', rt: 'RT', ls: 'LS', rs: 'RS', back: 'View', start: 'Menu' },
  ps: { a: '✕', b: '○', x: '□', y: '△', lb: 'L1', rb: 'R1', lt: 'L2', rt: 'R2', ls: 'L3', rs: 'R3', back: 'Create', start: 'Options' },
  nin: { a: 'B', b: 'A', x: 'Y', y: 'X', lb: 'L', rb: 'R', lt: 'ZL', rt: 'ZR', ls: 'LS', rs: 'RS', back: '−', start: '+' },
  gen: { a: 'A', b: 'B', x: 'X', y: 'Y', lb: 'LB', rb: 'RB', lt: 'LT', rt: 'RT', ls: 'L3', rs: 'R3', back: 'Select', start: 'Start' },
  // VR controllers (Quest and alike), as vr.js lays them onto a standard pad
  xr: { a: 'A', b: 'B', x: 'Sağ Grip', y: 'X', lb: 'Sol Grip', rb: 'Sağ Çubuk', lt: 'Sol Tetik', rt: 'Sağ Tetik', ls: 'Sol Çubuk', rs: 'Sağ Çubuk', back: 'Sol Çubuk', start: 'Y' }
};
const N = () => Object.assign({ up: '↑', down: '↓', left: '←', right: '→' }, NAMES[PAD.kind] || NAMES.gen);
// the key the interact prompt and the markers show: E on a keyboard, the pad's own button with a pad in hand
J.padKey = (role) => PAD.active ? N()[role] : 'E';

/* ---------- sending keys the way a keyboard would ---------- */
const KEYS = { KeyW: 'w', KeyA: 'a', KeyS: 's', KeyD: 'd', KeyE: 'e', KeyF: 'f', KeyR: 'r', KeyQ: 'q', KeyL: 'l', KeyZ: 'z', KeyH: 'h', Space: ' ', Escape: 'Escape', Enter: 'Enter', ShiftLeft: 'Shift', Digit1: '1', Digit2: '2', Digit3: '3', Backspace: 'Backspace' };
const held = new Set();
const kdown = (code) => { if (held.has(code)) return; held.add(code); dispatchEvent(new KeyboardEvent('keydown', { code, key: KEYS[code] || code })); };
const kup = (code) => { if (!held.delete(code)) return; dispatchEvent(new KeyboardEvent('keyup', { code, key: KEYS[code] || code })); };
const tap = (code) => { kdown(code); setTimeout(() => kup(code), 80); };
const releaseAll = () => { for (const c of [...held]) kup(c); J.tmove = null; if (PAD.fire) { PAD.fire = false; J.mouse.down = false; } };

/* ---------- which pad, and whether it is the thing being used ---------- */
const pads = () => { if (J.vrPad) return [J.vrPad]; try { return [...(navigator.getGamepads ? navigator.getGamepads() : [])].filter(Boolean); } catch (e) { return []; } };
const current = () => { const ps = pads(); return ps.find(p => p.index === PAD.idx) || ps.find(p => p.mapping === 'standard') || ps[0] || null; };
addEventListener('gamepadconnected', (e) => { PAD.idx = e.gamepad.index; PAD.id = e.gamepad.id; PAD.kind = kindOf(e.gamepad.id); if (J.ui && J.ui.toast && G.mode === 'game') J.ui.toast(tx('Kumanda bağlandı · ', 'Controller connected · ') + shortName(), 2.5); });
addEventListener('gamepaddisconnected', (e) => { if (e.gamepad.index === PAD.idx) { releaseAll(); setActive(false); PAD.idx = -1; if (J.ui && J.ui.toast) J.ui.toast(tx('Kumanda bağlantısı kesildi', 'Controller disconnected'), 2.5); if (G.mode === 'game' && !G.paused) tap('Escape'); } });
const shortName = () => ({ xbox: 'Xbox', ps: 'PlayStation', nin: 'Nintendo' })[PAD.kind] || tx('oyun kumandası', 'gamepad');
const setActive = (on) => {
  if (on === PAD.active) return;
  PAD.active = on; body.classList.toggle('pad', on); body.dataset.pad = PAD.kind;
  if (on) J.unlock();
  tvDecide(); rwCache.clear(); relabelAll();
  if (J.promptRedraw) J.promptRedraw();
};
// a real mouse or keyboard takes over again
addEventListener('mousemove', (e) => { if (PAD.active && e.isTrusted && (Math.abs(e.movementX) + Math.abs(e.movementY) > 6)) setActive(false); }, true);
addEventListener('keydown', (e) => { if (PAD.active && e.isTrusted && !/^(Audio|Volume|Media)/.test(e.key)) setActive(false); }, true);
addEventListener('touchstart', () => { if (PAD.active) setActive(false); }, { passive: true, capture: true });
// with a pad in hand there is no pointer lock to ask for
const lock0 = J.lock; J.lock = () => { if (PAD.active) return; lock0(); };

/* ---------- TV / console layout: bigger text from across the room ---------- */
function tvDecide() {
  const m = J.set.padTv, on = m === 'on' || (m === 'auto' && (CONSOLE || (PAD.active && innerWidth >= 1600)));
  body.classList.toggle('tv', on);
}
addEventListener('resize', tvDecide);

/* ---------- context ---------- */
const BLOCK = ['choice', 'term', 'help', 'log', 'endscr', 'credits', 'editor', 'pause', 'settings', 'controls', 'tapes', 'crew', 'main', 'tcCoach', 'tcRot'];
function context() {
  const top = BLOCK.find(vis);
  if (top) return 'menu:' + top;
  if (G.mode !== 'game') return 'none';
  if (vis('camv')) return 'cam';
  if (vis('dock')) return 'dock';
  if (G.camMode) return 'ov';
  if (G.L && G.L.cine && !G.paused) return 'cine';
  if (!G.paused) return 'play';
  return 'none';
}

/* ---------- reading the pad ---------- */
const DZ = .17;
const stickOf = (gp, ax, ay) => {
  let x = gp.axes[ax] || 0, y = gp.axes[ay] || 0; const m = Math.hypot(x, y);
  if (m < DZ) return [0, 0, 0];
  const k = Math.min(1, (m - DZ) / (1 - DZ)) / m; return [x * k, y * k, Math.min(1, (m - DZ) / (1 - DZ))];
};
const btnVal = (gp, i) => { const b = gp.buttons[i]; return b ? (typeof b === 'object' ? b.value || (b.pressed ? 1 : 0) : b) : 0; };
const prev = [];
let lastT = performance.now(), fullT = 0, menuRep = { dir: '', t: 0 };

function tick(from) {
  if (from !== 'vr') requestAnimationFrame(tick);
  if (J.VR && J.VR.on && from !== 'vr') return;   // in VR the headset's frame drives it
  const now = performance.now(), dt = Math.min(.05, (now - lastT) / 1000); lastT = now;
  const gp = current(); if (!gp) { if (PAD.active) { releaseAll(); setActive(false); } return; }
  if (gp.id !== PAD.id) { PAD.id = gp.id; PAD.kind = kindOf(gp.id); PAD.idx = gp.index; if (PAD.active) { body.dataset.pad = PAD.kind; relabelAll(); } }
  const b = gp.buttons.map((_, i) => btnVal(gp, i) > .45), [lx, ly, lm] = stickOf(gp, 0, 1), [rx, ry, rm] = stickOf(gp, 2, 3);
  const down = (i) => b[i] && !prev[i], up = (i) => !b[i] && prev[i];
  const any = b.some(Boolean) || lm > 0 || rm > 0;
  if (any && !PAD.active) setActive(true);
  if (PAD.active) {
    const ctx = context();
    if (ctx !== PAD.ctx) { releaseAll(); PAD.ctx = ctx; clearFocus(); }
    if (ctx.startsWith('menu:')) menu(ctx.slice(5), gp, b, down, lx, ly, dt);
    else if (ctx === 'play' || ctx === 'ov' || ctx === 'dock' || ctx === 'cam' || ctx === 'cine') play(ctx, gp, b, down, up, lx, ly, lm, rx, ry, dt);
    else if (ctx === 'none' && down(9)) tap('Escape');
  }
  for (let i = 0; i < b.length; i++) prev[i] = b[i];
  haptics(dt, gp);
}

/* ---------- playing ---------- */
// aiming help: the look slows down while the crosshair is on an enemy, so a stick can stay on target
function aimSlow() {
  if (!G.ens || !G.ens.length || !(J.WPN && J.WPN[P.cur]) || !G.camFwd) return 1;
  const f = G.camFwd(), c = J.cam.position;
  for (const e of G.ens) {
    if (!e.alive || e.gone || e.state === 'script') continue;
    const s = e.scale || 1, dx = e.x - c.x, dy = e.y + 1.2 * s - c.y, dz = e.z - c.z, d = Math.hypot(dx, dy, dz);
    if (d > 28 || d < .5) continue;
    const off = Math.sqrt(Math.max(0, 1 - ((dx * f.x + dy * f.y + dz * f.z) / d) ** 2)) * d;   // how far the aim line passes from the body
    if (off < .9 * s) return .5;
  }
  return 1;
}
function play(ctx, gp, b, down, up, lx, ly, lm, rx, ry, dt) {
  const L = G.L;
  // left stick: walk (analog) and the four keys the small games read
  J.tmove = lm > 0 && ctx !== 'cam' ? { x: lx, y: ly } : null;
  const want = { KeyW: ly < -.5, KeyS: ly > .5, KeyA: lx < -.5, KeyD: lx > .5 };
  if (ctx === 'cam') { want.KeyA = want.KeyA || b[14] || b[4]; want.KeyD = want.KeyD || b[15] || b[5]; }
  for (const c in want) want[c] ? kdown(c) : kup(c);
  // run: hold LB / L1 while walking (with the option on, pushing the stick all the way runs too)
  if (J.set.padRun === 'lbstick' && lm > .93) fullT += dt; else fullT = 0;
  const run = ctx !== 'cam' && lm > .2 && (b[4] || fullT > .12);
  run ? kdown('ShiftLeft') : kup('ShiftLeft');
  // right stick: look; a response curve so small pushes aim finely
  if (rx || ry) {
    const k = 1150 * (+J.set.padLook || 1) * dt * aimSlow(), cx = rx * Math.abs(rx) * .6 + rx * .4, cy = ry * Math.abs(ry) * .6 + ry * .4;
    J.mouse.dx += cx * k; J.mouse.dy += cy * k * .72 * (J.set.padInv ? -1 : 1);
  }
  // A / ✕: use (held for long actions); with nothing to use while someone talks, it runs the line to its end
  if (down(0)) {
    if (ctx === 'cine') { if (G.talkFast) G.talkFast(); }
    else if ($('prompt').textContent || P.hidden || !(G.talkFast && G.talkFast())) kdown('KeyE');
  }
  if (!b[0]) kup('KeyE');
  // B / ○: flashlight; in the camera screens and overlays, back
  if (down(1)) { if (ctx === 'cam') tap('Escape'); else if (ctx === 'ov') tap('KeyQ'); else if (ctx !== 'cine') tap('KeyF'); }
  // Y / △: jump
  if (down(3) && ctx !== 'cine' && ctx !== 'cam' && ctx !== 'ov') kdown('Space');
  if (!b[3]) kup('Space');
  // X / □: reload; in a scene, skip it
  if (down(2)) { if (ctx === 'cine' || (G.canSkip && G.canSkip() && !(J.WPN && J.WPN[P.cur]))) tap('Enter'); else tap('KeyR'); }
  // weapons: LT next, RB previous (camera screens: RB switches feed); in a close-up or viewfinder LT zooms
  if (down(6)) { tap('KeyZ'); if (ctx === 'play') J.mouse.wheel += 1; }
  if (ctx === 'play' && down(5)) J.mouse.wheel -= 1;
  // RT: fire
  const rt = btnVal(gp, 7);
  if (rt > .35 && !PAD.fire) { PAD.fire = true; J.mouse.down = true; J.mouse.click = true; }
  else if (rt < .2 && PAD.fire) { PAD.fire = false; J.mouse.down = false; }
  // right stick click: back / previous weapon
  if (down(11)) tap('KeyQ');
  // d-pad: the Room Tone keys (up COMMON, right NEAR, left SHOW, down event log)
  if (ctx !== 'cam') { if (down(12)) tap('Digit1'); if (down(15)) tap('Digit2'); if (down(14)) tap('Digit3'); if (down(13)) tap('KeyL'); }
  // View / Create (and the DualSense touchpad): what do I do?  Menu / Options: pause
  if (down(8) || down(17)) tap('KeyH');
  if (down(9)) tap('Escape');
}

/* ---------- menus: walk the buttons with the d-pad or stick ---------- */
let focus = null;
const FOCUSABLE = 'button, select, input[type=range], [data-nav]';
const shown = (e) => { if (!e || e.disabled) return false; const r = e.getBoundingClientRect(); if (r.width < 2 || r.height < 2) return false; const st = getComputedStyle(e); return st.visibility !== 'hidden' && st.display !== 'none' && e.offsetParent !== null; };
const items = (root) => [...root.querySelectorAll(FOCUSABLE)].filter(shown);
function clearFocus() { if (focus) focus.classList.remove('padf'); focus = null; }
function setFocus(e) {
  if (focus === e) return; clearFocus(); focus = e; if (!e) return;
  e.classList.add('padf'); try { e.focus({ preventScroll: true }); } catch (er) { } try { e.scrollIntoView({ block: 'nearest' }); } catch (er) { }
  A.tone && A.tone(700, .02, 'square', .03);
}
function move(list, dir) {
  if (!focus || !list.includes(focus)) { setFocus(list[0]); return; }
  const r = focus.getBoundingClientRect(), cx = r.left + r.width / 2, cy = r.top + r.height / 2;
  const [dx, dy] = { up: [0, -1], down: [0, 1], left: [-1, 0], right: [1, 0] }[dir];
  let best = null, bs = 1e9;
  for (const e of list) {
    if (e === focus) continue;
    const q = e.getBoundingClientRect(), ex = q.left + q.width / 2 - cx, ey = q.top + q.height / 2 - cy, along = ex * dx + ey * dy;
    if (along <= 2) continue;
    const across = Math.abs(ex * dy - ey * dx), s = along + across * 2.2;
    if (s < bs) { bs = s; best = e; }
  }
  if (best) setFocus(best);
  else if (dir === 'down' || dir === 'up') { const i = list.indexOf(focus); setFocus(list[(i + (dir === 'down' ? 1 : list.length - 1)) % list.length]); }
}
function adjust(e, s) {
  if (e.tagName === 'SELECT') { const n = e.options.length; e.selectedIndex = (e.selectedIndex + s + n) % n; }
  else if (e.type === 'range') { const st = +e.step || ((+e.max - +e.min) / 20); e.value = String(Math.min(+e.max, Math.max(+e.min, +e.value + st * s))); }
  e.dispatchEvent(new Event('input', { bubbles: true })); e.dispatchEvent(new Event('change', { bubbles: true }));
  A.tone && A.tone(900, .02, 'square', .03);
}
function menu(id, gp, b, down, lx, ly, dt) {
  const root = $(id); if (!root) return;
  // the terminal's keypad comes up for the pad too
  const list = items(root);
  if (focus && !list.includes(focus)) clearFocus();
  if (!focus && list.length) setFocus(pickStart(id, list));
  // directions, with a repeat when held
  const dir = b[12] || ly < -.6 ? 'up' : b[13] || ly > .6 ? 'down' : b[14] || lx < -.6 ? 'left' : b[15] || lx > .6 ? 'right' : '';
  if (dir) {
    const first = dir !== menuRep.dir; menuRep.t -= dt;
    if (first || menuRep.t <= 0) {
      menuRep.t = first ? .38 : .11; menuRep.dir = dir;
      if (focus && (dir === 'left' || dir === 'right') && (focus.tagName === 'SELECT' || focus.type === 'range')) adjust(focus, dir === 'left' ? -1 : 1);
      else move(list, dir);
    }
  } else menuRep.dir = '';
  if (down(0) && focus) {
    if (focus.tagName === 'SELECT') adjust(focus, 1);
    else if (focus.type !== 'range') {
      if (id === 'term' && focus.dataset.k && G.termKey) { G.termKey({ key: focus.dataset.k, code: '' }); focus.classList.add('dn'); const f = focus; setTimeout(() => f.classList.remove('dn'), 110); }
      else focus.click();
    }
  }
  if (down(1)) back(id, root);
  if (down(9)) { if (id === 'pause') tap('Escape'); else if (id === 'help') tap('KeyH'); }
  if (down(8) && id === 'help') tap('KeyH');
  if (id === 'log' && (down(13) || down(0))) tap('KeyL');
  if (id === 'term' && down(2) && G.termKey) G.termKey({ key: 'Backspace', code: '' });
}
function pickStart(id, list) {
  if (id === 'choice') return list[0];
  const pref = list.find(e => /^(pRes|bPlay|bCont|enOk|tcCoachOk)$/.test(e.id)) || list.find(e => !e.classList.contains('back'));
  return pref || list[0];
}
function back(id, root) {
  if (id === 'help') return tap('KeyH');
  if (id === 'log') return tap('KeyL');
  if (id === 'pause') return tap('Escape');
  if (id === 'term') return G.termKey && G.termKey({ key: 'Backspace', code: '' });
  if (id === 'credits') return tap('Escape');
  const bk = [...root.querySelectorAll('button.back, #tcCoachOk, #tcRotOk, #enOk')].find(shown);
  if (bk) bk.click();
}

/* ---------- on-screen text that names keyboard keys, said the pad way ---------- */
const rwCache = new Map();
const RW = () => { const n = N(); return [
  [/\[E(?: \/ (?:tık|click))?\]/g, `[${n.a}]`],
  [/E'ye bas/g, `${n.a} tuşuna bas`], [/press E\b/g, `press ${n.a}`], [/with E or a click/g, `with ${n.a}`], [/with E\b/g, `with ${n.a}`],
  [/\(E basılı\)/g, `(${n.a} basılı)`], [/\(hold E\)/g, `(hold ${n.a})`], [/Hold E \(or click\)/g, `Hold ${n.a}`],
  [/E \/ Boşluk \/ tık(?: ile)?/g, n.a], [/(?:with )?E \/ Space \/ click/g, n.a],
  [/A\/D ve W\/S ile/g, 'sol çubukla'], [/with A\/D and W\/S/g, 'with the left stick'], [/A\/D\/W\/S ile/g, 'sol çubukla'], [/with A\/D\/W\/S/g, 'with the left stick'],
  [/A\/D ile/g, 'sol çubukla'], [/(?:with|using) A\/D/g, 'with the left stick'], [/A\/D, W\/S:/g, 'sol çubuk:'], [/A\/D · W\/S:/g, 'Sol çubuk:'],
  [/W\/S: yaklaştır · A\/D: kaydır/g, 'Sol çubuk yukarı/aşağı: yaklaştır · sağa/sola: kaydır'], [/W\/S: zoom · A\/D: move/g, 'Left stick up/down: zoom · left/right: move'],
  [/W\/S yaklaştır, A\/D kaydır/g, 'sol çubuk yukarı/aşağı yaklaştırır, sağa/sola kaydırır'], [/W\/S zoom, A\/D move/g, 'left stick up/down zooms, left/right moves'],
  [/A\/D: sar/g, 'Sol çubuk: sar'], [/A\/D: scrub/g, 'Left stick: scrub'],
  [/A \/ D: kamera değiştir · E: seç · Esc: çık/g, `${n.lb}/${n.rb}: kamera değiştir · ${n.a}: seç · ${n.b}: çık`], [/A \/ D: switch camera · E: select · Esc: leave/g, `${n.lb}/${n.rb}: switch camera · ${n.a}: select · ${n.b}: leave`],
  [/A \/ D to switch cameras · press E/g, `${n.lb}/${n.rb} to switch cameras · press ${n.a}`], [/A \/ D ile kamera değiştir/g, `${n.lb}/${n.rb} ile kamera değiştir`],
  [/kamera değiştir, E ile seç/g, `kamera değiştir, ${n.a} ile seç`], [/use A\/D to switch cameras and E to select/g, `use ${n.lb}/${n.rb} to switch cameras and ${n.a} to select`],
  [/fare\/WASD: eğ/g, 'çubuklar: eğ'], [/mouse\/WASD: tilt/g, 'sticks: tilt'],
  [/WASD: yürü · Fare: bak · E: etkileşim · F: fener/g, `Sol çubuk: yürü · Sağ çubuk: bak · ${n.a}: etkileşim · ${n.b}: fener`], [/WASD: walk · Mouse: look · E: interact · F: flashlight/g, `Left stick: walk · Right stick: look · ${n.a}: interact · ${n.y}: flashlight`],
  [/\(Shift\)/g, `(${n.lb})`], [/\(Boşluk\)/g, `(${n.y})`], [/\(Space\)/g, `(${n.y})`],
  [/Sol tık: vur · F: el feneri/g, `${n.rt}: vur · ${n.b}: el feneri`], [/Left click: hit · F: flashlight/g, `${n.rt}: hit · ${n.b}: flashlight`],
  [/\d, \d, \d: silahlar · Q: önceki silah · R: şarjör/g, `${n.lt}/${n.rb}: silahlar · ${n.rs}: önceki silah · ${n.x}: şarjör`], [/\d, \d, \d: weapons · Q: previous weapon · R: reload/g, `${n.lt}/${n.rb}: weapons · ${n.rs}: previous weapon · ${n.x}: reload`],
  [/1\/2: ORTAK\/YAKIN, L: kayıt/g, `${n.up}/${n.right}: ORTAK/YAKIN, ${n.down}: kayıt`], [/1\/2: COMMON\/NEAR, L: log/g, `${n.up}/${n.right}: COMMON/NEAR, ${n.down}: log`],
  [/Esc: çık/g, `${n.b}: çık`], [/Esc: leave/g, `${n.b}: leave`],
  [/kapatmak için L/g, `kapatmak için ${n.down}`], [/L to close/g, `${n.down} to close`],
  [/ E ile /g, ` ${n.a} ile `], [/\bE: seç/g, `${n.a}: seç`], [/\bE: select/g, `${n.a}: select`], [/(^|\s)E: /g, `$1${n.a}: `],
  [/\bH: ne yapmalıyım\?/g, `${n.back}: ne yapmalıyım?`], [/\bH: what do I do\?/g, `${n.back}: what do I do?`]
]; };
let rwList = null, rwKind = '';
const HINT = /A\/D|W\/S|A \/ D|WASD|Shift|Boşluk|Space|\[E|\bE\b|E'ye|Esc|tık|click|kapatmak için L|L to close|1\/2|H: /;
const rewrite = (s) => {
  if (!PAD.active || typeof s !== 'string' || !HINT.test(s)) return s;
  if (rwKind !== PAD.kind || !rwList) { rwList = RW(); rwKind = PAD.kind; rwCache.clear(); }
  let v = rwCache.get(s); if (v !== undefined) return v;
  v = s; for (const [re, t] of rwList) v = v.replace(re, t);
  if (rwCache.size > 3000) rwCache.clear(); rwCache.set(s, v); return v;
};
J.padText = rewrite;
const WATCH = ['toast', 'obj', 'hWhy', 'hNow', 'cvT', 'tmF', 'sub', 'dock', 'log', 'camv', 'hkey'];
const fixText = (n) => { if (!PAD.active || n.nodeType !== 3) return; const v = n.nodeValue, r = rewrite(v); if (r !== v) n.nodeValue = r; };
const walkText = (root) => { const w = document.createTreeWalker(root, NodeFilter.SHOW_TEXT); let n; while ((n = w.nextNode())) fixText(n); };
const mo = new MutationObserver((ms) => { if (!PAD.active) return; for (const m of ms) { if (m.type === 'characterData') fixText(m.target); else for (const a of m.addedNodes) a.nodeType === 3 ? fixText(a) : walkText(a); } });
for (const id of WATCH) { const e = $(id); if (e) mo.observe(e, { subtree: true, childList: true, characterData: true }); }
const C = CanvasRenderingContext2D.prototype, fT = C.fillText, mT = C.measureText;
C.fillText = function (t, ...a) { if (PAD.active && typeof t === 'string' && HINT.test(t)) t = rewrite(J.trEN ? J.trEN(t) : t); return fT.call(this, t, ...a); };
C.measureText = function (t) { if (PAD.active && typeof t === 'string' && HINT.test(t)) t = rewrite(J.trEN ? J.trEN(t) : t); return mT.call(this, t); };
function relabelAll() {
  const sk = $('skip'); if (sk) { let k = sk.querySelector('i.padk'); if (!k) { k = document.createElement('i'); k.className = 'padk'; sk.appendChild(k); } k.textContent = ' ' + N().x; }
  if (PAD.active) for (const id of WATCH) { const e = $(id); if (e) walkText(e); }
  drawMap();
}

/* ---------- button glyphs, drawn in pixels for the interact prompt ---------- */
const XC = { a: '#3f9f3a', b: '#c8362a', x: '#2f68c8', y: '#d8a818' }, PSC = { a: '#86aee8', b: '#e8707c', x: '#d89ad4', y: '#4cc49c' };
J.padGlyph = (x, role, gx, cy, s) => {
  const n = N(), r = s / 2, cx = gx + r;
  x.save();
  if (PAD.kind === 'ps') {
    x.fillStyle = '#16161a'; x.beginPath(); x.arc(cx, cy, r, 0, 7); x.fill();
    x.strokeStyle = PSC[role] || '#ddd'; x.lineWidth = 1.2; const q = r * .5; x.beginPath();
    if (role === 'a') { x.moveTo(cx - q, cy - q); x.lineTo(cx + q, cy + q); x.moveTo(cx + q, cy - q); x.lineTo(cx - q, cy + q); }
    else if (role === 'b') x.arc(cx, cy, q, 0, 7);
    else if (role === 'x') x.rect(cx - q, cy - q, q * 2, q * 2);
    else { x.moveTo(cx, cy - q); x.lineTo(cx + q, cy + q * .8); x.lineTo(cx - q, cy + q * .8); x.closePath(); }
    x.stroke();
  } else {
    x.fillStyle = PAD.kind === 'xbox' ? (XC[role] || '#888') : '#d8d4c8'; x.beginPath(); x.arc(cx, cy, r, 0, 7); x.fill();
    x.fillStyle = PAD.kind === 'xbox' ? '#101010' : '#1a1a1a'; x.font = Math.round(s * .95) + 'px VT323, monospace'; x.textAlign = 'center'; x.textBaseline = 'middle';
    fT.call(x, n[role] || '?', cx, cy + .5);
  }
  x.restore();
  return s;
};

/* ---------- haptics ---------- */
const hapOK = () => PAD.active && J.set.padVib;
let rumbleUntil = 0;
function rumble(strong, weak, ms, gp) {
  if (!hapOK()) return; gp = gp || current(); const va = gp && gp.vibrationActuator; if (!va) return;
  const k = +J.set.padVib || 1;
  try { va.playEffect('dual-rumble', { startDelay: 0, duration: ms, strongMagnitude: Math.min(1, strong * k), weakMagnitude: Math.min(1, weak * k) }); rumbleUntil = performance.now() + ms; } catch (e) { }
}
// Xbox impulse triggers (Chrome and Edge on Windows): a separate motor behind each trigger
function trig(left, right, ms, gp) {
  if (!hapOK() || !J.set.padTrig) return false; gp = gp || current(); const va = gp && gp.vibrationActuator;
  if (va && va.effects && va.effects.includes('trigger-rumble')) {
    try { va.playEffect('trigger-rumble', { startDelay: 0, duration: ms, leftTrigger: left, rightTrigger: right, strongMagnitude: 0, weakMagnitude: 0 }); return true; } catch (e) { }
  }
  return false;
}
J.padRumble = rumble;
// what the game says happened
J.hap = (what, a) => {
  if (!PAD.active) return;
  if (what === 'hurt') rumble(.9, .6, 260);
  else if (what === 'fire') { const w = J.WPN && J.WPN[P.cur], heavy = w && (w.pel || w.snd === 'shotgun'); if (!trig(0, heavy ? 1 : .7, heavy ? 120 : 60)) rumble(heavy ? .6 : .2, heavy ? .4 : .35, heavy ? 120 : 60); }
  else if (what === 'melee') rumble(.35, .2, 90);
  else if (what === 'light') { trig(.25, 0, 40); }
  else if (what === 'flinch') { rumble(.5, .9, 380); trig(.6, .6, 300); }
  else if (what === 'pickup') rumble(0, .25, 60);
  else if (what === 'door') rumble(.3, .1, 120);
};
const hurt0 = A.hurt; A.hurt = (...a) => { J.hap('hurt'); return hurt0(...a); };
const fire0 = G.fire; G.fire = (...a) => { const c = P.cool; const r = fire0(...a); if (P.cool > c) J.hap('fire'); return r; };
// the ship shaking, a Keis close by (a heartbeat in the triggers), footsteps of the big ones
let hbT = 0, shakeT = 0, flT = P.fl;
function haptics(dt, gp) {
  if (!hapOK()) return;
  if (P.fl !== flT) { flT = P.fl; J.hap('light'); }
  if (G.mode !== 'game' || G.paused) return;
  shakeT -= dt;
  if (P.shake > .05 && shakeT <= 0) { shakeT = .09; rumble(Math.min(1, P.shake * .9), Math.min(1, P.shake * .6), 110, gp); }
  let near = 99;
  if (G.ens) for (const e of G.ens) if (e.alive && e.state !== 'script' && !e.gone) { const d = Math.hypot(e.x - P.x, e.z - P.z); if (d < near) near = d; }
  const fear = near < 14 ? 1 - near / 14 : 0;
  hbT -= dt;
  if (fear > 0 && hbT <= 0) {
    hbT = .95 - fear * .5;
    const v = .12 + fear * .45;
    if (!trig(v, v, 70, gp)) rumble(0, v * .6, 70, gp);
    setTimeout(() => { if (!trig(v * .6, v * .6, 60, gp)) rumble(0, v * .4, 60, gp); }, 170);
  }
}

/* ---------- settings ---------- */
(() => {
  const box = $('settings'); if (!box) return;
  const h = document.createElement('h2'); h.style.cssText = 'font-size:clamp(24px,3vw,32px);margin-top:10px'; h.textContent = 'Oyun kumandası';
  const row = (lab, inner) => { const l = document.createElement('label'); l.className = 'set'; l.append(document.createTextNode(lab)); l.insertAdjacentHTML('beforeend', inner); return l; };
  box.append(h,
    row('Kumanda titreşimi', '<select id="sPadVib"><option value="1">Açık</option><option value="0.5">Hafif</option><option value="0">Kapalı</option></select>'),
    row('Tetik titreşimi', '<select id="sPadTrig"><option value="1">Açık</option><option value="0">Kapalı</option></select>'),
    row('Kumanda bakış hızı', '<input id="sPadLook" type="range" min="0.4" max="2.2" step="0.1">'),
    row('Koşma', '<select id="sPadRun"><option value="lb">LB / L1 basılı tut</option><option value="lbstick">LB / L1 ya da çubuğu sonuna kadar it</option></select>'),
    row('Dikey bakışı ters çevir', '<select id="sPadInv"><option value="0">Kapalı</option><option value="1">Açık</option></select>'),
    row('Konsol / TV görünümü', '<select id="sPadTv"><option value="auto">Otomatik</option><option value="on">Açık</option><option value="off">Kapalı</option></select>'));
  const p = document.createElement('p'); p.className = 'note';
  p.textContent = 'Otomatik: kumanda kullanırken büyük ekranda ve konsol tarayıcılarında yazılar büyür. Xbox kumandasında tetikler ayrı titrer (Windows\'ta Chrome ya da Edge).';
  box.append(p);
  const SETS = [['sPadVib', 'padVib', 'n'], ['sPadTrig', 'padTrig', 'n'], ['sPadLook', 'padLook', 'n'], ['sPadInv', 'padInv', 'n'], ['sPadTv', 'padTv', 's'], ['sPadRun', 'padRun', 's']];
  for (const [id, k] of SETS) $(id).value = String(J.set[k]);
  const apply = () => { for (const [id, k, ty] of SETS) J.set[k] = ty === 's' ? $(id).value : +$(id).value; J.saveSet(); tvDecide(); };
  SETS.forEach(([id]) => $(id).addEventListener('input', apply));
})();
// the controls page: the pad's layout, in the names of the pad in hand
function drawMap() {
  const box = $('padMap'); if (!box) return;
  const n = N(), T = (tr, en) => tx(tr, en);
  const rows = [
    [T('Sol çubuk', 'Left stick'), J.set.padRun === 'lbstick' ? T('Yürü · sonuna kadar it: koş', 'Walk · push all the way: run') : T('Yürü', 'Walk')],
    [n.lb, T('Basılı tut: koş · kameralarda: önceki', 'Hold: run · cameras: previous')],
    [T('Sağ çubuk', 'Right stick'), T('Bak', 'Look')],
    [n.a, T('Kullan · uzun eylemlerde basılı tut · menüde seç', 'Use · hold for long actions · select in menus')],
    [n.b, T('El feneri · menüde geri', 'Flashlight · back in menus')],
    [n.x, T('Şarjör · sahnede: atla', 'Reload · in a scene: skip')],
    [n.y, T('Zıpla', 'Jump')],
    [n.rt, T('Ateş / vur', 'Fire / hit')], [n.lt, T('Sonraki silah · Room Tone: yaklaştır', 'Next weapon · Room Tone: zoom')],
    [n.rb, T('Önceki silah · kameralarda: sonraki', 'Previous weapon · cameras: next')],
    [n.rs, T('Önceki silah · vizörden çık', 'Previous weapon · leave the viewfinder')],
    ['↑ → ← ↓', T('Room Tone: ORTAK · YAKIN · GÖSTER · olay kaydı', 'Room Tone: COMMON · NEAR · SHOW · event log')],
    [n.back, T('Ne yapmalıyım?', 'What do I do?')], [n.start, T('Duraklat', 'Pause')]
  ];
  box.innerHTML = ''; for (const [k, v] of rows) { const b = document.createElement('b'), s = document.createElement('span'); b.textContent = k; s.textContent = v; box.append(b, s); }
}
(() => {
  const c = $('controls'); if (!c) return;
  const h = document.createElement('h3'); h.style.cssText = "font:400 24px 'Pixelify Sans',sans-serif;margin:6px 0 0"; h.textContent = 'Oyun kumandası';
  const d = document.createElement('div'); d.className = 'keys'; d.id = 'padMap';
  const first = c.querySelector('h3.tconly') || c.querySelector('.keys:not(.tconly)'); c.insertBefore(h, first); c.insertBefore(d, first);
  drawMap();
})();

/* ---------- English for this file's page text ---------- */
Object.assign(J.EN = J.EN || {}, {
  'Oyun kumandası': 'Game controller', 'Kumanda titreşimi': 'Controller vibration', 'Hafif': 'Light', 'Tetik titreşimi': 'Trigger rumble',
  'Kumanda bakış hızı': 'Controller look speed', 'Dikey bakışı ters çevir': 'Invert vertical look', 'Konsol / TV görünümü': 'Console / TV layout',
  'Otomatik: kumanda kullanırken büyük ekranda ve konsol tarayıcılarında yazılar büyür. Xbox kumandasında tetikler ayrı titrer (Windows\'ta Chrome ya da Edge).': 'Automatic: text grows on a big screen while you use a controller, and in console browsers. On an Xbox controller the triggers rumble on their own (Chrome or Edge on Windows).',
  'Kumanda bağlandı': 'Controller connected', 'Kumanda bağlantısı kesildi': 'Controller disconnected', 'oyun kumandası': 'gamepad'
});
if (J.i18nReset) { J.i18nReset(); J.i18nApply(); }

tvDecide();
J.padTick = () => tick('vr');
requestAnimationFrame(tick);
})();
