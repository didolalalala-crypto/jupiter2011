'use strict';
/* Jüpiter 2011: sound files. Any sound of the game can be replaced by a recording in play/audio/sfx/.
   File names: <sound>[_<variant>][_<take>].mp3 (or .ogg / .wav / .m4a), and listed in play/audio/sfx/list.js.
     door.mp3, door_2.mp3, door_3.mp3   → three takes of the door, one picked at random each time
     step_metal_1.mp3, step_carpet_1.mp3 → footsteps per floor;  shot_pistol.mp3 → the pistol
     amb_ship.mp3 → the ship's background loop;  ambev_creak.mp3 → a random background event;  loop_fan.mp3 → a loop
   A sound with no file keeps its generated version, so files can be added one at a time. */
(() => {
const A = J.A;
A.files = {};
const ready = new Set();

A.loadFiles = async () => {
  if (A._filesLoading || !A.ctx) return; A._filesLoading = true;
  for (const f of (window.SFX_LIST || [])) {
    try {
      const r = await fetch('audio/sfx/' + encodeURIComponent(f)); if (!r.ok) continue;
      const buf = await A.ctx.decodeAudioData(await r.arrayBuffer());
      const key = f.replace(/\.(mp3|ogg|wav|m4a)$/i, '').replace(/_\d+$/, '');
      (A.files[key] = A.files[key] || []).push(buf); ready.add(key);
    } catch (e) { }
  }
};
A.hasFile = (key) => ready.has(key);
// play one take of a recorded sound; returns the source, or null when there is no file for it
A.playFile = (key, vol = 1, pan = 0, opt = {}) => {
  const takes = A.files[key]; if (!A.on || !takes || !takes.length) return null;
  const C = A.ctx, s = C.createBufferSource();
  s.buffer = takes.length > 1 ? takes[Math.random() * takes.length | 0] : takes[0];
  s.playbackRate.value = (opt.rate || 1) * (opt.loop ? 1 : .97 + Math.random() * .06);
  s.loop = !!opt.loop;
  const out = opt.dest || A.out(Math.max(0, vol), pan); s.connect(out); s.start(C.currentTime + (opt.delay || 0));
  return s;
};

// start loading as soon as the sound system starts
const init0 = A.init;
A.init = () => { init0(); if (A.ctx && !A._filesLoading) A.loadFiles(); };

/* ---------- every generated sound first looks for its file ---------- */
const num = (v, d) => typeof v === 'number' ? v : d;
// [file name from the call's arguments, loudness relative to the sound's normal level, pan]
const SPECIAL = {
  step: (surf = 'metal', vol = .26) => ['step_' + surf, vol / .26, 0, 'step'],
  shot: (k) => ['shot_' + k, 1, 0],
  enemyStep: (type, v = 1, pan = 0) => ['enemyStep_' + (type === 'kilit' || type === 'kucuk' ? type : 'keis'), v, pan],
  breath: (vol = .1, fast) => [fast ? 'breath_fast' : 'breath', vol / .1, 0],
  torch: (on) => [on ? 'torch_on' : 'torch_off', 1, 0, 'torch'],
  hinge: (vol = .25, reverse, pan = 0) => [reverse ? 'hinge_close' : 'hinge_open', vol / .25, pan, 'hinge'],
  spoon: (vol = .25, pan = 0, far) => [far ? 'spoon_far' : 'spoon', vol / .25, pan],
  static: (dur = 1, vol = .35) => ['static', vol / .35, 0],
  beep: (f, vol = .12) => ['beep', vol / .12, 0]
};
const SIMPLE = ['jingle', 'hit', 'thud', 'hurt', 'pickup', 'rec', 'deck', 'door', 'radio', 'stinger', 'shriek', 'growl', 'heart', 'boom', 'clip', 'switchK',
  'pencilSnap', 'sneeze', 'laugh', 'plug', 'knuckle', 'burst', 'gloveSlide', 'blind', 'carrier', 'iceCrack', 'kiesChant'];
// the normal level of a sound = the default of its first parameter, read from the code (e.g. "(vol = .35, pan = 0)")
const defVol = (fn) => { const m = /^\s*(?:function\s*)?\(\s*(?:vol|v)\s*=\s*([\d.]+)/.exec(fn.toString()); return m ? +m[1] : 1; };
const wrap = (name, keyOf) => {
  const fn = A[name]; if (typeof fn !== 'function' || fn._wrapped) return;
  const w = function (...args) {
    const [key, rel, pan, base] = keyOf(...args);
    const k = ready.has(key) ? key : (base && ready.has(base) ? base : null);
    if (k && A.playFile(k, J.clamp(rel, 0, 3), num(pan, 0))) return;
    return fn.apply(this, args);
  };
  w._wrapped = true; A[name] = w;
};
for (const [n, f] of Object.entries(SPECIAL)) wrap(n, f);
for (const n of SIMPLE) { const d = defVol(A[n] || (() => { })); wrap(n, (vol = d, pan = 0) => [n, num(vol, d) / d, num(pan, 0)]); }

// background loops: a file amb_<kind> replaces the generated drone of that kind (the random events keep running)
const setAmb0 = A.setAmb;
A.setAmb = (kind) => {
  setAmb0(kind);
  if (!kind || !A.amb || !ready.has('amb_' + kind)) return;
  for (const n of A.amb.nodes) { try { n.stop(); } catch (e) { } }
  const s = A.playFile('amb_' + kind, 1, 0, { loop: true, dest: A.amb.g }); if (s) A.amb.nodes = [s];
};
const loopOn0 = A.loopOn;
A.loopOn = (kind, vol = .1) => {
  if (!ready.has('loop_' + kind) || !A.on) return loopOn0(kind, vol);
  const C = A.ctx, g = C.createGain(); g.gain.value = 0; g.gain.setTargetAtTime(vol * 4, C.currentTime, .3); g.connect(A.master);
  const s = A.playFile('loop_' + kind, 1, 0, { loop: true, dest: g });
  return () => { g.gain.setTargetAtTime(0, C.currentTime, .2); setTimeout(() => { try { s.stop(); } catch (e) { } }, 900); };
};
})();
