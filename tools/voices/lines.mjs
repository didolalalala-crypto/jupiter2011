// Every sentence the coaches can say in English, and the language lessons: what make.py turns into tan/voice/*.mp3
// usage: node tools/voices/lines.mjs > lines.json   (from the repository root)
import { readFileSync } from 'node:fs';
const src = ['i18n', 'data', 'phrases', 'core', 'sound', 'coaches', 'brain', 'steps'].map(f => readFileSync(`tan/js/${f}.js`, 'utf8').replace("'use strict';", '')).join('\n');
const stub = `const window = globalThis, localStorage = { getItem: () => null, setItem() { } }, navigator = { language: 'en-US' }, document = { documentElement: { dataset: {}, lang: '' }, querySelector: () => null, createElement: () => ({ setAttribute() { }, addEventListener() { }, append() { } }), dispatchEvent() { } }, matchMedia = () => ({ matches: false }), addEventListener = () => { }, TRD = {}, Native = { plan() { }, speaks: () => false }, MODES_ = 0;`;
const out = new Function(stub + src + `
  const flat = x => typeof x === 'string' ? [x] : Array.isArray(x) ? x.flatMap(flat) : x && typeof x === 'object' ? Object.values(x).flatMap(flat) : [], bare = s => s.replace(/\\{ad\\}/g, '');
  const dot = a => a.map(s => s + '.'), pairs = [...LYMPH, ...DESK, EYES], sets = [...SHOWER.kisa, ...SHOWER.uzun], faces = [...GUASHA, ...YOGA, ...CARE];
  const shared = [...dot([...pairs.map(m => m[1]), ...faces.map(x => x.t), ...BODYCARE.map(b => b[1]), ...sets.map(x => x[0]), 'Upper right', 'Upper left', 'Lower left', 'Lower right', 'Your tongue']), ...pairs.map(m => m[3]), ...faces.map(x => x.d), ...BODYCARE.map(b => b[2]), ...sets.map(x => x[2]),
    'Small circles. Tap the germs to pop them.', 'From gum to tooth, in small circles.', 'Back to front, gently. Four or five strokes are enough.', ...flat(AFFIRM), ...flat(DUA), ...THANKS, ...CHEER, ...flat(HIDDEN), ...PHRASES.flatMap(p => p[1].map(x => x[1])),
    'Now give yourself a big smile.', "You didn't pick an outfit last night. Here is an idea; swap it if you like.", 'Time is up, but there is no rush.', 'All packed.', 'Time for a glass of water.', "Now I'll say it in English and you translate.", 'Take a sip of water. The music is yours.', ...Object.values(LANGS).map(l => 'Five minutes of ' + l[0] + '.'), ...PHRASES.map(p => 'Today: ' + p[0] + '.'), 'Listen, then say it out loud.'];
  const packs = {}; S.scans = {};
  for (const c of COACH_IDS) { const C = COACH[c]; const own = [C.hello, C.wake, C.step, C.praise, C.skip, C.end, C.guest, C.brk, C.eve, C.night, C.grow].flatMap(flat).map(bare); const asks = ['I want to die', 'tired', 'stress', 'lazy', 'thank you', 'xyz'].map(q => Brain.offline(q, c)); const water = Brain.offline('water', c).split(/(?<=[.!?])\\s/).filter(s => !/\\d/.test(s)); packs[Pack.name[c]] = [...new Set([...own, ...asks, ...water, ...shared])]; }
  for (const l of ['es', 'it', 'fr']) { const L = PHRASES.flatMap(p => p[1].map(x => x[LANGS[l][2]])); S.profile.sex = 'kadin'; packs['lesson-' + l] = [...new Set([...L, ...L.map(x => fem(x, l))])]; S.profile.sex = ''; }
  return packs;`)();
process.stdout.write(JSON.stringify(out, null, 1));
