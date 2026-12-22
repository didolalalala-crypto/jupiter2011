'use strict';
/* Jüpiter 2011, touch: a VCR-remote style control layer for phones and tablets.
   It does not replace the game's input: it speaks it. The stick presses W/A/S/D (and hands the analog value to the
   player through J.tmove), dragging on the right moves the "mouse", buttons send the same key events a keyboard would.
   So every scene, mini-game and camera screen that reads keys works by touch without changes of its own. */
(() => {
const G = J.G, P = G.P, A = J.A, $ = J.$;
const TR = () => J.set.lang !== 'en';
const tx = (tr, en) => TR() ? tr : en;
const vis = (id) => { const e = $(id); return !!e && !e.classList.contains('hide'); };
const body = document.body;

/* ---------- settings (kept in J.set with the others) ---------- */
for (const [k, v] of Object.entries({ tcMode: 'auto', tcSize: 1, tcOp: .8, tcLeft: 0, tcVib: 1, tcLook: 1 })) if (J.set[k] === undefined) J.set[k] = v;
const coarse = () => { try { return matchMedia('(pointer: coarse)').matches || (navigator.maxTouchPoints || 0) > 0; } catch (e) { return false; } };
const TC = J.TC = { on: false, ctx: 'none', kbSeen: false };
const decide = () => {
  const m = J.set.tcMode;
  const on = m === 'on' || (m === 'auto' && coarse() && !TC.kbSeen);
  if (on !== TC.on) { TC.on = on; body.classList.toggle('tc', on); if (!on) releaseAll(); relabel(); }
};
// a real keyboard on a tablet: hide the controls until the screen is touched again
addEventListener('keydown', (e) => { if (e.isTrusted && J.set.tcMode === 'auto' && TC.on && !/^(Audio|Volume|Media)/.test(e.key)) { TC.kbSeen = true; decide(); } }, true);
addEventListener('touchstart', () => { if (TC.kbSeen) { TC.kbSeen = false; decide(); } }, { passive: true, capture: true });

// pointer lock means nothing on a touch screen; asking for it only makes the browser complain
const lock0 = J.lock; J.lock = () => { if (TC.on) return; lock0(); };

/* ---------- sending keys the way a keyboard would ---------- */
const KEYS = { KeyW: 'w', KeyA: 'a', KeyS: 's', KeyD: 'd', KeyE: 'e', KeyF: 'f', KeyR: 'r', KeyQ: 'q', KeyL: 'l', KeyZ: 'z', KeyH: 'h', Space: ' ', Escape: 'Escape', ShiftLeft: 'Shift', Digit1: '1', Digit2: '2', Digit3: '3' };
const held = new Set();
const kdown = (code) => { held.add(code); dispatchEvent(new KeyboardEvent('keydown', { code, key: KEYS[code] || code })); };
const kup = (code) => { if (!held.delete(code)) return; dispatchEvent(new KeyboardEvent('keyup', { code, key: KEYS[code] || code })); };
const tap = (code) => { kdown(code); setTimeout(() => kup(code), 90); };
const vib = (ms) => { if (TC.on && J.set.tcVib) try { navigator.vibrate && navigator.vibrate(ms); } catch (e) { } };

/* ---------- the layer ---------- */
const layer = $('tcl'), stickEl = $('tcStick'), knob = stickEl.querySelector('.knob'), ring = stickEl.querySelector('.base');
const ptr = new Map();          // pointerId → what that finger is doing
const stick = { id: null, ox: 0, oy: 0, x: 0, y: 0, dir: {} };
const R = () => 58 * (+J.set.tcSize || 1);

function stickRest() {
  const s = +J.set.tcSize || 1, left = !J.set.tcLeft;
  stick.ox = left ? 96 * s + safe('l') : innerWidth - 96 * s - safe('r');
  stick.oy = innerHeight - 92 * s - safe('b');
  place();
}
const SAFE = { l: 'paddingLeft', r: 'paddingRight', b: 'paddingBottom', t: 'paddingTop' };
function safe(side) { const e = $('tcSafe'); return e ? parseFloat(getComputedStyle(e)[SAFE[side]]) || 0 : 0; }
function place() {
  stickEl.style.transform = `translate(${stick.ox}px,${stick.oy}px)`;
  knob.style.transform = `translate(${stick.x * R()}px,${stick.y * R()}px)`;
}
function stickMove(cx, cy) {
  const r = R(), dx = cx - stick.ox, dy = cy - stick.oy, d = Math.hypot(dx, dy);
  const k = d > r ? r / d : 1; let x = dx * k / r, y = dy * k / r;
  const m = Math.hypot(x, y); if (m < .14) { x = 0; y = 0; }
  stick.x = x; stick.y = y;
  J.tmove = { x, y };
  // the same four keys a keyboard would hold: camera feeds, docking and the small games read them
  const want = { KeyW: y < -.45, KeyS: y > .45, KeyA: x < -.45, KeyD: x > .45 };
  for (const c in want) { if (want[c] && !stick.dir[c]) kdown(c); if (!want[c] && stick.dir[c]) kup(c); stick.dir[c] = want[c]; }
  const run = d > r * 1.38 && TC.ctx === 'play';
  if (run !== !!stick.run) { stick.run = run; run ? kdown('ShiftLeft') : kup('ShiftLeft'); stickEl.classList.toggle('run', run); if (run) vib(8); }
  place();
}
function stickEnd() {
  stick.id = null; stick.x = stick.y = 0; J.tmove = null;
  for (const c in stick.dir) if (stick.dir[c]) kup(c);
  stick.dir = {}; if (stick.run) { stick.run = false; kup('ShiftLeft'); }
  stickEl.classList.remove('on', 'run'); stickRest();
}
function releaseAll() {
  for (const [, p] of ptr) endPtr(p);
  ptr.clear(); if (stick.id !== null) stickEnd();
  for (const c of [...held]) kup(c);
  J.mouse.down = false; J.tmove = null;
  layer.querySelectorAll('.dn').forEach(b => b.classList.remove('dn'));
}

const lookK = () => 1.25 * (+J.set.tcLook || 1);
function onDown(e) {
  if (!TC.on || TC.ctx === 'none') return;
  e.preventDefault();
  if (A.ctx && A.ctx.state === 'suspended' && G.mode === 'game' && !G.paused) A.ctx.resume();
  try { layer.setPointerCapture(e.pointerId); } catch (er) { }
  const b = e.target.closest && e.target.closest('[data-a]');
  if (b && !b.closest('.off')) { const p = { kind: 'btn', b, a: b.dataset.a, x: e.clientX, y: e.clientY }; ptr.set(e.pointerId, p); btnDown(p); return; }
  const stickSide = J.set.tcLeft ? e.clientX > innerWidth * .56 : e.clientX < innerWidth * .44;
  const canStick = TC.ctx === 'play' || TC.ctx === 'dock' || TC.ctx === 'ov';
  if (stickSide && canStick && stick.id === null) {
    stick.id = e.pointerId; ptr.set(e.pointerId, { kind: 'stick' });
    // the stick appears under the thumb, kept clear of the screen edges
    const r = R(); stick.ox = J.clamp(e.clientX, r + 12 + safe('l'), innerWidth - r - 12 - safe('r')); stick.oy = J.clamp(e.clientY, r + 70, innerHeight - r - 12 - safe('b'));
    stickEl.classList.add('on'); stickMove(e.clientX, e.clientY); return;
  }
  if (TC.ctx === 'play' || TC.ctx === 'ov') ptr.set(e.pointerId, { kind: 'look', x: e.clientX, y: e.clientY, sx: e.clientX, sy: e.clientY, t: performance.now() });
}
function onMove(e) {
  const p = ptr.get(e.pointerId); if (!p) return;
  e.preventDefault();
  if (p.kind === 'stick') { stickMove(e.clientX, e.clientY); return; }
  if (p.kind === 'look' || (p.kind === 'btn' && p.a === 'fire')) {
    // coalesced events keep a fast swipe smooth on 120 Hz screens
    const dx = e.clientX - p.x, dy = e.clientY - p.y; p.x = e.clientX; p.y = e.clientY;
    if (Math.abs(dx) < 120 && Math.abs(dy) < 120) { J.mouse.dx += dx * lookK(); J.mouse.dy += dy * lookK(); }
  }
}
function onUp(e) {
  const p = ptr.get(e.pointerId); if (!p) return;
  ptr.delete(e.pointerId); endPtr(p, e.type === 'pointerup');
}
function endPtr(p, real) {
  if (p.kind === 'stick') stickEnd();
  else if (p.kind === 'btn') btnUp(p);
  else if (p.kind === 'look' && real) {
    // a short tap on the picture = a left click: use what you look at (without a weapon), zoom a viewfinder
    if (performance.now() - p.t < 260 && Math.hypot(p.x - p.sx, p.y - p.sy) < 14 && !(J.WPN && J.WPN[P.cur])) {
      // nothing to use here and someone is talking: the tap runs the conversation fast to its end
      if (!$('prompt').textContent && G.talkFast()) return;
      J.mouse.click = true;
    }
  }
}
layer.addEventListener('pointerdown', onDown, { passive: false });
layer.addEventListener('pointermove', onMove, { passive: false });
layer.addEventListener('pointerup', onUp); layer.addEventListener('pointercancel', onUp); layer.addEventListener('lostpointercapture', onUp);
layer.addEventListener('contextmenu', (e) => e.preventDefault());

/* ---------- buttons ---------- */
const HOLD = { use: 'KeyE', jump: 'Space', camSel: 'KeyE' };
const TAP = { light: 'KeyF', reload: 'KeyR', pause: 'Escape', help: 'KeyH', k1: 'Digit1', k2: 'Digit2', k3: 'Digit3', kq: 'KeyQ', kl: 'KeyL', kz: 'KeyZ', camPrev: 'KeyA', camNext: 'KeyD', camExit: 'Escape' };
function btnDown(p) {
  const a = p.a; p.b.classList.add('dn'); vib(6);
  if (HOLD[a]) kdown(HOLD[a]);
  else if (TAP[a]) tap(TAP[a]);
  else if (a === 'fire') { J.mouse.down = true; J.mouse.click = true; }
  else if (a === 'wpn') J.mouse.wheel += 1;
  else if (a === 'keys') { TC.tray = !TC.tray; }
}
function btnUp(p) {
  p.b.classList.remove('dn');
  if (HOLD[p.a]) kup(HOLD[p.a]);
  if (p.a === 'fire') J.mouse.down = false;
}

/* ---------- labels: both languages, set directly so the page translator leaves them alone ---------- */
const LAB = {
  use: ['KULLAN', 'USE'], fire: ['ATEŞ', 'SHOOT'], jump: ['ZIPLA', 'JUMP'], light: ['FENER', 'LIGHT'], reload: ['ŞARJÖR', 'RELOAD'], wpn: ['SİLAH', 'WEAPON'],
  keys: ['TUŞ', 'KEYS'], camSel: ['SEÇ', 'SELECT'], camExit: ['ÇIK', 'EXIT'], run: ['KOŞ', 'RUN'],
  k1: ['ORTAK', 'COMMON'], k2: ['YAKIN', 'NEAR'], k3: ['GÖSTER', 'SHOW'], kl: ['KAYIT', 'LOG'], kq: ['ÇIK', 'BACK'], kz: ['YAKLAŞ', 'ZOOM']
};
function relabel() {
  const i = TR() ? 0 : 1;
  layer.querySelectorAll('[data-a]').forEach(b => { const l = LAB[b.dataset.a], s = b.querySelector('s'); if (l && s) s.textContent = l[i]; });
  const r = stickEl.querySelector('.rl'); if (r) r.textContent = LAB.run[i];
  for (const [id, trs, ens] of COPY) { const e = $(id); if (e) e.textContent = i ? ens : trs; }
  TC.lang = J.set.lang;
}
const COPY = [
  ['tcCoachL', 'Sol yarı: başparmağını koy ve sürükle, yürü. Halkanın dışına kadar it: koş.', 'Left half: put your thumb down and drag to walk. Push past the ring to run.'],
  ['tcCoachR', 'Sağ yarı: sürükle, etrafa bak. Kısa dokunuş: baktığın şeyi kullan.', 'Right half: drag to look around. A short tap uses what you look at.'],
  ['tcCoachB', 'KULLAN parladığında bir şeyle etkileşebilirsin. Uzun eylemler için basılı tut. Silah alınca ATEŞ belirir: basılıyken sürükleyerek nişan al.', 'USE lights up when there is something to use. Hold it for long actions. With a weapon, SHOOT appears: drag while holding it to aim.'],
  ['tcCoachT', '? = ne yapmalıyım · II = duraklat · TUŞ = Room Tone tuşları (ORTAK, YAKIN, KAYIT...)', '? = what do I do · II = pause · KEYS = Room Tone keys (COMMON, NEAR, LOG...)'],
  ['tcCoachOk', 'Anladım', 'Got it'],
  ['tcRotT', 'Telefonu yan çevir', 'Turn your phone sideways'],
  ['tcRotS', 'Kaset geniş ekran kaydedildi. Yatay tutunca hem görüş hem kontroller rahatlar.', 'The tape was recorded widescreen. Held sideways, both the view and the controls have room.'],
  ['tcRotOk', 'Dikey devam et', 'Keep playing upright']
];

/* ---------- on-screen text that names keyboard keys, said the touch way ---------- */
const RW = [
  [/\[E(?: \/ (?:tık|click))?\]\s*/g, '', ''],
  [/A\/D\/W\/S ile/g, 'sol çubukla'], [/with A\/D\/W\/S/g, null, 'with the left stick'],
  [/A\/D ve W\/S ile/g, 'sol çubukla'], [/with A\/D and W\/S/g, null, 'with the left stick'],
  [/A\/D ile/g, 'sol çubukla'], [/(?:with|using) A\/D/g, null, 'with the left stick'],
  [/A\/D, W\/S:/g, 'sol çubuk:', 'left stick:'], [/A\/D · W\/S:/g, 'Sol çubuk:', 'Left stick:'],
  [/W\/S: yaklaştır · A\/D: kaydır/g, 'Çubuk yukarı/aşağı: yaklaştır · sağa/sola: kaydır'], [/W\/S: zoom · A\/D: move/g, null, 'Stick up/down: zoom · left/right: move'],
  [/W\/S yaklaştır, A\/D kaydır/g, 'çubuğu yukarı/aşağı it: yaklaştır, sağa/sola: kaydır'], [/W\/S zoom, A\/D move/g, null, 'stick up/down zooms, left/right moves'],
  [/A\/D: sar/g, 'Çubuk sağa/sola: sar'], [/A\/D: scrub/g, null, 'Stick left/right: scrub'],
  [/A \/ D: kamera değiştir · E: seç · Esc: çık/g, '‹ ›: kamera değiştir · SEÇ · ÇIK'], [/A \/ D: switch camera · E: select · Esc: leave/g, null, '‹ ›: switch camera · SELECT · EXIT'],
  [/A \/ D to switch cameras · press E/g, null, '‹ › to switch cameras · press SELECT'], [/A \/ D ile kamera değiştir/g, '‹ › ile kamera değiştir'],
  [/kamera değiştir, E ile seç/g, 'kamera değiştir, SEÇ ile seç'], [/use A\/D to switch cameras and E to select/g, null, 'use ‹ › to switch cameras and SELECT to choose'],
  [/fare\/WASD: eğ/g, 'çubuk / sürükle: eğ'], [/mouse\/WASD: tilt/g, null, 'stick / drag: tilt'],
  [/WASD: yürü · Fare: bak · E: etkileşim · F: fener/g, 'Sol: yürü · Sağ: bak · KULLAN · FENER'], [/WASD: walk · Mouse: look · E: interact · F: flashlight/g, null, 'Left: walk · Right: look · USE · LIGHT'],
  [/\(Shift\)/g, '(çubuğu sonuna it)', '(push the stick all the way)'],
  [/\(Boşluk\)/g, '(ZIPLA)'], [/\(Space\)/g, null, '(JUMP)'],
  [/E \/ Boşluk \/ tık(?: ile)?/g, 'KULLAN'], [/(?:with )?E \/ Space \/ click/g, null, 'USE'],
  [/Sol tık: vur · F: el feneri/g, 'ATEŞ: vur · FENER: el feneri'], [/Left click: hit · F: flashlight/g, null, 'SHOOT: hit · LIGHT: flashlight'],
  [/\d, \d, \d: silahlar · Q: önceki silah · R: şarjör/g, 'SİLAH: değiştir · ŞARJÖR: doldur'], [/\d, \d, \d: weapons · Q: previous weapon · R: reload/g, null, 'WEAPON: switch · RELOAD: reload'],
  [/\(E basılı\)/g, '(KULLAN basılı)'], [/\(hold E\)/g, null, '(hold USE)'], [/Hold E \(or click\)/g, null, 'Hold USE'],
  [/E'ye bas/g, 'KULLAN\'a bas'], [/press E\b/g, null, 'press USE'], [/with E or a click/g, null, 'with USE'], [/with E\b/g, null, 'with USE'],
  [/ E ile /g, ' KULLAN ile '], [/\bE: seç/g, 'SEÇ'], [/\bE: select/g, null, 'SELECT'], [/(^|\s)E: /g, '$1KULLAN: ', '$1USE: '],
  [/Esc: çık/g, 'ÇIK'], [/Esc: leave/g, null, 'EXIT'],
  [/kapatmak için L/g, 'kapatmak için dokun'], [/L to close/g, null, 'tap to close']
];
const HINT = /A\/D|W\/S|A \/ D|WASD|Shift|Boşluk|Space|\[E|\bE\b|E'ye|Esc|tık|click|kapatmak için L|L to close/;
const rwCache = new Map();
const rewrite = (s) => {
  if (!TC.on || typeof s !== 'string' || !HINT.test(s)) return s;
  const en = !TR(), key = (en ? 'e' : 't') + s; let v = rwCache.get(key); if (v !== undefined) return v;
  v = s; for (const [re, t, e] of RW) { const r = en ? (e !== undefined ? e : null) : t; if (r === null || r === undefined) continue; v = v.replace(re, r); }
  if (rwCache.size > 3000) rwCache.clear(); rwCache.set(key, v); return v;
};
J.tcText = rewrite;
const WATCH = ['prompt', 'toast', 'obj', 'hWhy', 'hNow', 'cvT', 'tmF', 'sub', 'dock', 'log'];
const fixText = (n) => { if (!TC.on || n.nodeType !== 3) return; const v = n.nodeValue, r = rewrite(v); if (r !== v) n.nodeValue = r; };
const walkText = (root) => { const w = document.createTreeWalker(root, NodeFilter.SHOW_TEXT); let n; while ((n = w.nextNode())) fixText(n); };
const mo = new MutationObserver((ms) => { if (!TC.on) return; for (const m of ms) { if (m.type === 'characterData') fixText(m.target); else for (const a of m.addedNodes) a.nodeType === 3 ? fixText(a) : walkText(a); } });
for (const id of WATCH) { const e = $(id); if (e) mo.observe(e, { subtree: true, childList: true, characterData: true }); }
// canvas text (viewfinders, monitors): translate first, then say it the touch way; the translator then passes it through
const C = CanvasRenderingContext2D.prototype, fT = C.fillText, mT = C.measureText;
C.fillText = function (t, ...a) { if (TC.on && typeof t === 'string' && HINT.test(t)) t = rewrite(J.trEN ? J.trEN(t) : t); return fT.call(this, t, ...a); };
C.measureText = function (t) { if (TC.on && typeof t === 'string' && HINT.test(t)) t = rewrite(J.trEN ? J.trEN(t) : t); return mT.call(this, t); };

/* ---------- the terminal: a keypad drawn in the same green ---------- */
(() => {
  const kb = $('tmKb'); if (!kb) return;
  const ch = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
  kb.innerHTML = [...ch].map(c => `<button type="button" data-k="${c}">${c}</button>`).join('') + '<button type="button" data-k="Backspace" class="bs">⌫</button>';
  kb.addEventListener('pointerdown', (e) => {
    const b = e.target.closest('button'); if (!b || !G.termKey) return; e.preventDefault();
    b.classList.add('dn'); setTimeout(() => b.classList.remove('dn'), 120); vib(5);
    G.termKey({ key: b.dataset.k, code: '' });
  });
})();
// the event log closes with L; on a touch screen, anywhere on it
$('log').addEventListener('click', () => { if (TC.on) tap('KeyL'); });

/* ---------- first-time guide and the sideways hint ---------- */
const seen = J.store.get('j2011-tc', {});
const saveSeen = () => J.store.set('j2011-tc', seen);
$('tcCoachOk').addEventListener('click', () => { seen.coach = 1; saveSeen(); J.show('tcCoach', false); });
$('tcRotOk').addEventListener('click', () => { TC.portraitOk = true; J.show('tcRot', false); });
$('bFull').addEventListener('click', async () => {
  try {
    if (document.fullscreenElement) await document.exitFullscreen();
    else { await document.documentElement.requestFullscreen({ navigationUI: 'hide' }); try { await screen.orientation.lock('landscape'); } catch (e) { } }
  } catch (e) { $('bFull').disabled = true; }
});
if (!document.fullscreenEnabled) $('bFull').remove();

/* ---------- haptics on hits and shots ---------- */
const hurt0 = A.hurt; A.hurt = (...a) => { vib(45); return hurt0(...a); };
const fire0 = G.fire; G.fire = (...a) => { const c = P.cool; const r = fire0(...a); if (P.cool > c) vib(14); return r; };

/* ---------- leaving the app mid-tape: pause, and let go of every finger ---------- */
document.addEventListener('visibilitychange', () => {
  if (!document.hidden) return;
  releaseAll();
  if (TC.on && TC.ctx === 'play' && !G.paused) tap('Escape');
});

/* ---------- settings ---------- */
const SETS = [['sTc', 'tcMode', 's'], ['sTcSize', 'tcSize', 'n'], ['sTcOp', 'tcOp', 'n'], ['sTcLeft', 'tcLeft', 'n'], ['sTcVib', 'tcVib', 'n'], ['sTcLook', 'tcLook', 'n']];
for (const [id, k] of SETS) $(id).value = String(J.set[k]);
const applySet = () => {
  for (const [id, k, ty] of SETS) J.set[k] = ty === 's' ? $(id).value : +$(id).value;
  J.saveSet(); TC.kbSeen = false; decide(); style(); stickRest(); rwCache.clear();
};
SETS.forEach(([id]) => $(id).addEventListener('input', applySet));
function style() {
  const s = body.style; s.setProperty('--ts', J.set.tcSize); s.setProperty('--to', J.set.tcOp);
  body.classList.toggle('tcl', !!+J.set.tcLeft);
}

/* ---------- context: which controls this moment needs ---------- */
const BLOCK = ['main', 'tapes', 'crew', 'settings', 'controls', 'pause', 'choice', 'endscr', 'credits', 'editor', 'help', 'term', 'log', 'tcCoach', 'tcRot'];
let lastCls = '';
function tick() {
  requestAnimationFrame(tick);
  if (TC.lang !== J.set.lang) { relabel(); rwCache.clear(); }
  if (!TC.on) { if (lastCls) { layer.className = ''; lastCls = ''; } return; }
  let ctx = 'none';
  const open = BLOCK.some(vis);
  if (G.mode === 'game' && !open && +$('card').style.opacity < .6) {
    if (vis('camv')) ctx = 'cam';
    else if (vis('dock')) ctx = 'dock';
    else if (G.camMode) ctx = 'ov';
    else if (G.L && G.L.cine && !G.paused) ctx = 'cine';   // a scene plays: no controls on screen, only the skip button
    else if (!G.paused) ctx = 'play';
  }
  if (ctx !== TC.ctx) { TC.ctx = ctx; releaseAll(); if (ctx === 'none') TC.tray = false; }
  const L = G.L, rt = !!(L && L.def && L.def.rt), wd = !!(J.WPN && J.WPN[P.cur]);
  const cls = ['c-' + ctx];
  if (wd) cls.push('w'); if (P.weapons && P.weapons.length > 1) cls.push('ws');
  if (L && L.noJump) cls.push('nj');
  if ((rt && ctx === 'play') || ctx === 'ov' || TC.tray) cls.push('tray');
  if ($('prompt').textContent || P.hidden) cls.push('can');
  if (vis('hold')) cls.push('hold');
  if (!vis('hud') && ctx === 'play') cls.push('quiet');
  if (stick.id === null && ctx !== 'none') cls.push('rest');
  const c = cls.join(' ');
  if (c !== lastCls) { layer.className = c; lastCls = c; }
  if (wd) { const a = $('wa').textContent, n = $('wn').textContent, f = $('tcFireN'), w = $('tcWpnN'); if (f.textContent !== a) f.textContent = a; if (w.textContent !== n) w.textContent = n; }
  // guides
  const portrait = innerHeight > innerWidth * 1.05;
  J.show('tcRot', portrait && !TC.portraitOk && (ctx !== 'none' || vis('tcRot')));
  if (ctx === 'play' && !seen.coach && !vis('tcRot') && !vis('help')) { J.show('tcCoach', true); releaseAll(); }
}

/* ---------- English for the touch screens' own page text ---------- */
Object.assign(J.EN = J.EN || {}, {
  'Tam ekran': 'Full screen',
  'Oyunda takılırsan sağ üstteki ? düğmesine dokun: o an ne yapman gerektiğini anlatır.': 'If you get stuck in the game, tap the ? button top right: it tells you what to do right then.',
  'Dokunmatik ekran': 'Touch screen', 'Dokunmatik kontroller': 'Touch controls', 'Otomatik': 'Automatic', 'Açık': 'On', 'Kapalı': 'Off',
  'Otomatik: telefon ve tablette açılır; bağlı bir klavyeye bastığında ekrana yeniden dokunana kadar gizlenir.': 'Automatic: on for phones and tablets; pressing a connected keyboard hides them until you touch the screen again.',
  'Düğme boyutu': 'Button size', 'Küçük': 'Small', 'Normal': 'Normal', 'Büyük': 'Large', 'Çok büyük': 'Extra large',
  'Düğme görünürlüğü': 'Button visibility', 'Bakış hassasiyeti (sürükleme)': 'Look sensitivity (drag)', 'Düğmeler': 'Buttons',
  'Sağda, çubuk solda': 'Right, stick on the left', 'Solda, çubuk sağda': 'Left, stick on the right', 'Titreşim': 'Vibration',
  'Sol yarı': 'Left half', 'Başparmağını koy ve sürükle: yürü · halkanın dışına it: koş': 'Put your thumb down and drag: walk · push past the ring: run',
  'Sağ yarı': 'Right half', 'Sürükle: etrafa bak · kısa dokun: baktığın şeyi kullan': 'Drag: look around · short tap: use what you look at',
  'KULLAN': 'USE', 'Kullanılacak bir şey varken parlar · uzun eylemler için basılı tut': 'Lights up when there is something to use · hold it for long actions',
  'ATEŞ': 'SHOOT', 'Silah elindeyken çıkar · basılıyken sürükleyerek nişan al': 'Appears with a weapon in hand · drag while holding it to aim',
  'ZIPLA · FENER': 'JUMP · LIGHT', 'Zıpla · el feneri': 'Jump · flashlight', 'ŞARJÖR · SİLAH': 'RELOAD · WEAPON', 'Şarjör değiştir · sıradaki silah': 'Reload · next weapon',
  'Duraklat · son kontrol noktası': 'Pause · last checkpoint', 'TUŞ': 'KEYS',
  'Room Tone tuşları: {0} ORTAK · {1} YAKIN · {2} · L olay kaydı · Z · Q': 'Room Tone keys: {0} COMMON · {1} NEAR · {2} · L event log · Z · Q',
  'Terminal': 'Terminal', 'Ekrandaki tuş takımıyla kodu yaz': 'Type the code on the on-screen keypad', 'Klavye ve fare': 'Keyboard and mouse',
  'Sarı elmas = gideceğin yer. KULLAN düğmesi parlıyorsa baktığın şeyle etkileşebilirsin: KULLAN\'a ya da resme kısaca dokun. Uzun eylemler: KULLAN\'ı basılı tut. Sol yarıda sürükle: yürü; sağ yarıda sürükle: bak. II: duraklat / son kontrol noktası.': 'Yellow diamond = where to go. When the USE button lights up you can use what you are looking at: tap USE or tap the picture. Long actions: hold USE. Drag on the left half to walk, on the right half to look. II: pause / last checkpoint.',
  '‹ ›: kamera değiştir · SEÇ · ÇIK': '‹ ›: switch camera · SELECT · EXIT'
});
if (J.i18nReset) { J.i18nReset(); J.i18nApply(); }

addEventListener('resize', () => { if (stick.id === null) stickRest(); });
style(); decide(); relabel(); stickRest();
requestAnimationFrame(tick);
})();
