'use strict';
// small helpers shared by every screen, plus what the app remembers
const $ = (s, r = document) => r.querySelector(s);
const svg = (t, a = {}) => { const e = document.createElementNS('http://www.w3.org/2000/svg', t); for (const k in a) e.setAttribute(k, a[k]); return e; };
// h('div', {class:'x', onclick}, 'text', node): strings always become text, never markup
function h(tag, p, ...kids) {
  const e = document.createElement(tag);
  for (const k in p || {}) { const v = p[k]; if (v == null) continue; if (k.startsWith('aria-')) { e.setAttribute(k, v); continue; } if (v === false) continue; if (k.startsWith('on')) e.addEventListener(k.slice(2), v); else if (k === 'html') e.innerHTML = v; else if (k === 'value' || k === 'checked') e[k] = v; else if (k === 'style' && typeof v === 'object') for (const s in v) e.style.setProperty(s, v[s]); else e.setAttribute(k, v === true ? '' : v); }
  e.append(...kids.flat(9).filter(x => x != null && x !== false)); return e;
}
const clamp = (v, a = 0, b = 1) => Math.min(b, Math.max(a, v)), lerp = (a, b, k) => a + (b - a) * k, sleep = ms => new Promise(r => setTimeout(r, ms));
const pick = (a, r = Math.random()) => a[Math.floor(r * a.length) % a.length];
const hash = s => { let x = 2166136261; for (const c of String(s)) { x ^= c.charCodeAt(0); x = Math.imul(x, 16777619); } return x >>> 0; };
const rng = seed => { let a = typeof seed === 'number' ? seed : hash(seed); return () => { a |= 0; a = a + 0x6D2B79F5 | 0; let t = Math.imul(a ^ a >>> 15, 1 | a); t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296; }; };
const pad = n => String(n).padStart(2, '0'), dayKey = (d = new Date()) => `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}`;
// a list takes turns: a new entry every day, all of them used before one comes back
const dayNo = (d = new Date()) => Math.floor((d.getTime() - d.getTimezoneOffset() * 6e4) / 864e5), rota = (a, key = '', d) => Array.isArray(a) ? a[(dayNo(d) + hash(key)) % a.length] : a;
// inside one day: random, but never one of the last few
const lately = []; const fresh = a => { const free = a.filter(x => !lately.includes(x)), x = pick(free.length ? free : a); lately.push(x); while (lately.length > 9) lately.shift(); return x; };
const addDays = (d, n) => { const x = new Date(d); x.setDate(x.getDate() + n); return x; };
const mins = s => { const [a, b] = String(s || '0:0').split(':').map(Number); return a * 60 + b; }, hhmm = m => { m = ((Math.round(m) % 1440) + 1440) % 1440; return `${pad(Math.floor(m / 60))}:${pad(m % 60)}`; };
const nowMin = () => { const d = new Date(); return d.getHours() * 60 + d.getMinutes() + d.getSeconds() / 60; };
const clock = m => new Date(2000, 0, 1, 0, Math.round(m)).toLocaleTimeString(LOC, { hour: 'numeric', minute: '2-digit' });      // a time to read, in the reader's own style
const US = () => S.settings.units === 'us', num = (n, d = 1) => n.toLocaleString(LOC, { maximumFractionDigits: d });
const vol = ml => US() ? `${Math.round(ml / 29.57)} oz` : ml < 1000 ? `${ml} ml` : `${num(ml / 1000, 2)} L`;
const mmss = s => { s = Math.max(0, Math.ceil(s)); return `${Math.floor(s / 60)}:${pad(s % 60)}`; };
const calm = () => matchMedia('(prefers-reduced-motion: reduce)').matches;
const buzz = p => { try { S.settings.haptic !== false && navigator.vibrate && (!navigator.userActivation || navigator.userActivation.hasBeenActive) && navigator.vibrate(p); } catch { } };
const uid = () => Math.random().toString(36).slice(2, 9);

const ICON = {
  sun: '<circle cx="12" cy="12" r="4.500"/><path d="M12 2.500v2M12 19.500v2M2.500 12h2M19.500 12h2M5.300 5.300l1.400 1.400M17.300 17.300l1.400 1.400M5.300 18.700l1.400-1.400M17.300 6.700l1.400-1.400"/>',
  moon: '<path d="M20 14.500A8.500 8.500 0 0 1 9.500 4a8.500 8.500 0 1 0 10.500 10.500Z"/>', grid: '<path d="M3 18h18M6 18a6 6 0 0 1 12 0M12 8V5M5 11 3.500 9.500M19 11l1.500-1.500"/>',
  chat: '<path d="M4 5h16v11H10l-4 4v-4H4Z"/>', gear: '<path d="M4 7h9M17 7h3M4 17h3M11 17h9"/><circle cx="15" cy="7" r="2"/><circle cx="9" cy="17" r="2"/>',
  arrow: '<path d="M5 12h13M13 7l5 5-5 5"/>', send: '<path d="M5 12h14M13 6l6 6-6 6"/>', x: '<path d="M6 6l12 12M18 6 6 18"/>', voice: '<path d="M4 10v4h4l5 4V6l-5 4Z"/><path d="M16.500 9a4 4 0 0 1 0 6M19 6.500a8 8 0 0 1 0 11"/>', mute: '<path d="M4 10v4h4l5 4V6l-5 4Z"/><path d="m17 10 4 4M21 10l-4 4"/>',
  pause: '<path d="M9 6v12M15 6v12"/>', play: '<path d="M8 5.500v13l10.500-6.500Z"/>', next: '<path d="M6 6v12l8-6ZM18 6v12"/>', plus: '<path d="M12 5v14M5 12h14"/>', minus: '<path d="M5 12h14"/>', check: '<path d="m5 12.500 4.500 4.500L19 7.500"/>',
  cam: '<path d="M4 8h3l2-3h6l2 3h3v11H4Z"/><circle cx="12" cy="13" r="3.500"/>', drop: '<path d="M12 3.500c3.500 4.500 5.500 7.300 5.500 10a5.500 5.500 0 0 1-11 0c0-2.700 2-5.500 5.500-10Z"/>', pill: '<rect x="3.500" y="8" width="17" height="8" rx="4"/><path d="M12 8v8"/>',
  fork: '<path d="M7 3v7a2.500 2.500 0 0 0 5 0V3M9.500 12.500V21M17 21v-8c-2 0-2.500-2-2.500-5s1-5 2.500-5Z"/>', wind: '<path d="M3 9h11a2.500 2.500 0 1 0-2.500-2.500M3 13h15a2.500 2.500 0 1 1-2.500 2.500M3 17h7"/>', walk: '<circle cx="13" cy="4.500" r="1.800"/><path d="m9 21 2.500-6-2-3 1.500-5 3.500 3 2.500.500M11.500 15l3 2 .5 4M11 7 7.500 9.500 7 13"/>',
  bag: '<path d="M5 8h14l1 12H4ZM9 8V6.500a3 3 0 0 1 6 0V8"/>', hanger: '<path d="M12 9V7.500a2 2 0 1 1 2-2M12 9 3 16.500c-1 .8-.5 2 .7 2h16.600c1.200 0 1.700-1.200.7-2Z"/>', brush: '<path d="M4 14h9v5H4ZM5 14v-3M8 14v-3M11 14v-3M13 16.500h8"/>', face: '<circle cx="12" cy="12" r="8.500"/><path d="M8.500 14.500c1.800 2 5.200 2 7 0M9 9.500v.5M15 9.500v.5"/>', heart: '<path d="M12 20S4 15 4 9.200A4.200 4.200 0 0 1 12 7a4.200 4.200 0 0 1 8 2.200C20 15 12 20 12 20Z"/>', road: '<path d="M8 4 4 20M16 4l4 16M12 5v2.500M12 11v3M12 17.500V20"/>', mirror: '<ellipse cx="12" cy="10" rx="6" ry="7.500"/><path d="M12 17.500V21M8.500 21h7M9.500 8l2.500-2.500"/>', shower: '<path d="M4 21V7a4 4 0 0 1 8 0M8 11a4 4 0 0 1 8 0ZM9 14.500v1.500M12 14.500V18M15 14.500v1.500"/>',
  grip: '<path d="M5 9h14M5 15h14"/>', shuffle: '<path d="M3 7h4l9 10h5M3 17h4l2.500-2.800M13 9.500 16 7h5M18.500 4.500 21 7l-2.500 2.500M18.500 14.500 21 17l-2.500 2.500"/>', back: '<path d="m14 6-6 6 6 6"/>', mic: '<rect x="9" y="3" width="6" height="11" rx="3"/><path d="M5.500 11.500a6.500 6.500 0 0 0 13 0M12 18v3M9 21h6"/>', bell: '<path d="M6 16V11a6 6 0 0 1 12 0v5l1.500 2h-15ZM10 20.500h4"/>', note: '<path d="M9 18V6l10-2v12"/><circle cx="6.500" cy="18" r="2.500"/><circle cx="16.500" cy="16" r="2.500"/>', list: '<path d="M8 6h12M8 12h12M8 18h12M4 6h.01M4 12h.01M4 18h.01"/>', swap: '<path d="M7 4 4 7l3 3M4 7h13M17 14l3 3-3 3M20 17H7"/>'
};
const icon = (n, s = 24) => h('span', { class: 'ic', 'aria-hidden': 'true', html: `<svg viewBox="0 0 24 24" width="${s}" height="${s}" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">${ICON[n]}</svg>` });
const iconBtn = (n, label, onclick, p = {}) => h('button', { class: 'ib', type: 'button', 'aria-label': label, title: label, onclick, ...p }, icon(n));

function toast(t, ms = 3200) { const e = $('#toast'); e.textContent = t; e.classList.add('on'); clearTimeout(toast.t); toast.t = setTimeout(() => e.classList.remove('on'), ms); }

// a panel that slides up; returns a close function
function sheet(title, body, opt = {}) {
  const tst = $('#toast'); tst && tst.classList.remove('on');
  const prev = document.activeElement, box = h('div', { class: 'sheet', role: 'dialog', 'aria-modal': 'true', 'aria-label': title }, h('header', {}, h('h2', {}, title), iconBtn('x', _t('Close'), () => close())), h('div', { class: 'sbody' }, body));
  const back = h('div', { class: 'back', onclick: e => e.target === back && close() }, box); $('#layer').append(back); requestAnimationFrame(() => back.classList.add('on'));
  const key = e => e.key === 'Escape' && close(); addEventListener('keydown', key); box.querySelector('button').focus({ preventScroll: true });
  let closed = false; function close() { if (closed) return; closed = true; removeEventListener('keydown', key); back.classList.remove('on'); setTimeout(() => back.remove(), 260); opt.onclose && opt.onclose(); prev && prev.focus && prev.focus({ preventScroll: true }); }
  return close;
}

// ---- memory
const KEY = 'tan-v1';
const FRESH = () => ({
  v: 1, at: 0, ready: false, coach: 'nil',
  profile: { name: '', sex: '', h: 165, w: 62, act: 1, desk: true, wake: '06:30', leave: '08:00', start: '09:00', end: '18:00', sleep: '23:00', commute: 'araba', days: [1, 2, 3, 4, 5], faith: 'ikisi', goal: 5, lang: UI === 'en' ? 'es' : 'en', mood: 'sakin', need: ['enerji'], tone: { sert: 0, coskun: 0, bilgi: 0, saka: 0 } },
  scans: {}, bond: {}, supps: [], meals: [], program: [], closet: null, aff: [], dua: [], playlist: '',
  bag: [_t('Phone'), _t('Wallet'), _t('Keys'), _t('Lunch box'), _t('Water bottle')], tomorrow: null, off: {}, order: [], own: [], len: 'normal', grow: null, days: {}, chat: [],
  settings: { voice: true, sfx: true, hands: true, haptic: true, hidden: true, remind: true, ui: UI, units: /^en-US/i.test(navigator.language || '') ? 'us' : 'metric' }
});
let S = FRESH();
const merge = (a, b) => { for (const k in b) if (b[k] && typeof b[k] === 'object' && !Array.isArray(b[k]) && a[k] && typeof a[k] === 'object' && !Array.isArray(a[k])) merge(a[k], b[k]); else a[k] = b[k]; return a; };
const Store = {
  doc: null, timer: 0, cloud: 'yok',
  load() { try { const j = localStorage.getItem(KEY); if (j) S = merge(FRESH(), JSON.parse(j)); } catch { } relabel(); },
  save() { S.at = Date.now(); Native.plan(); const ks = Object.keys(S.days).sort(); while (ks.length > 400) delete S.days[ks.shift()]; S.chat = S.chat.slice(-30); try { localStorage.setItem(KEY, JSON.stringify(S)); } catch { } clearTimeout(this.timer); if (this.doc) this.timer = setTimeout(() => this.push(), 1500); },
  // on claude.ai the same record is also kept in the person's own private folder of the page's database
  async connect() {
    if (!window.claude || !claude.use) return;
    try {
      const [db, user] = await Promise.all([claude.use('db'), claude.use('user')]); if (!db || !user) return;
      const id = await user.id(); if (!id) return; const doc = db.doc(`data/users/${id}/state`), snap = await doc.get();
      if (snap.exists) { const d = snap.data(); if (d.at > S.at) { const run = S.run; const ui = S.settings.ui; S = merge(FRESH(), JSON.parse(d.json)); if (run && !S.run) S.run = run; const other = (S.settings.ui || 'en') !== ui; try { localStorage.setItem(KEY, JSON.stringify(S)); } catch { } this.doc = doc; this.cloud = 'var'; if (other && !run) location.reload(); return 'newer'; } }
      else if (snap.metadata && snap.metadata.fromCache) return;
      this.doc = doc; this.cloud = 'var'; if (S.ready && (!snap.exists || snap.data().at < S.at)) this.push();
    } catch { }
  },
  async push() { if (this.busy) { this.again = true; return; } this.busy = true; try { await this.doc.set({ at: S.at, json: JSON.stringify(S) }); } catch { } this.busy = false; if (this.again) { this.again = false; this.push(); } },
  wipe() { S = FRESH(); try { localStorage.removeItem(KEY); } catch { } if (this.doc) this.doc.delete().catch(() => { }); }
};
// the ready-made bag and wardrobe names follow the app's language; anything the person typed stays as typed
function relabel() {
  const back = {}; for (const k in TRD) { const e = k.split('##')[0]; back[UI === 'tr' ? e : TRD[k]] = UI === 'tr' ? TRD[k] : e; } const f = x => Object.hasOwn(back, x) ? back[x] : x;
  S.settings.ui = UI; S.bag = S.bag.map(f); if (S.closet) for (const k in S.closet) S.closet[k].forEach(g => g[2] = f(g[2])); if (S.tomorrow && S.tomorrow.outfit) for (const g of Object.values(S.tomorrow.outfit)) if (g) g[2] = f(g[2]); if (P().lang === UI) P().lang = UI === 'en' ? 'es' : 'en';
}
function setLanguage(l) { if (l === UI) return; S.settings.ui = l; S.at = Date.now(); try { localStorage.setItem(KEY, JSON.stringify(S)); } catch { } location.reload(); }
const today = () => { const k = dayKey(); return S.days[k] || (S.days[k] = { steps: {}, water: 0, grat: [], breaks: 0, log: {} }); };
const P = () => S.profile;
const waterGoal = () => Math.round(clamp(P().w * 32 + P().act * 150, 1500, 3200) / 100) * 100;       // a common 30 to 35 ml per kilo rule of thumb
const drink = ml => { const d = today(); d.water = Math.max(0, d.water + ml); Store.save(); };
const isWorkday = (d = new Date()) => P().days.includes(d.getDay());
const dayDone = d => !!(d && d.done);
// mornings finished since Monday, against the number the person picked
const thisWeek = () => { const d = new Date(), lead = (d.getDay() + 6) % 7; let n = 0; for (let i = 0; i <= lead; i++) if (dayDone(S.days[dayKey(addDays(d, -i))])) n++; return n; };
const weekLine = () => { const n = thisWeek(), g = P().goal; return n >= g ? _t('{0} of {1}. This week is yours', n, g) : n ? _t('{0} of {1} mornings this week', n, g) : _t('First morning of the week'); };
// back after a gap: the last working morning, or the last two days, were missed
const isComeback = () => { const past = Object.keys(S.days).filter(k => k < dayKey() && dayDone(S.days[k])); if (!past.length) return false; let miss = 0; for (let i = 1; i < 3; i++) if (!dayDone(S.days[dayKey(addDays(new Date(), -i))])) miss++; return miss === 2; };
// consecutive mornings; one missed day a week is only a cloud and does not break it
function streak() {
  let n = 0, cloud = 0, d = new Date(); if (!dayDone(S.days[dayKey(d)])) d = addDays(d, -1);
  for (let i = 0; i < 400; i++, d = addDays(d, -1)) { if (dayDone(S.days[dayKey(d)])) n++; else { if (cloud && i - cloud < 7 || !n) break; cloud = i || 1; if (!dayDone(S.days[dayKey(addDays(d, -1))])) break; } }
  return n;
}
