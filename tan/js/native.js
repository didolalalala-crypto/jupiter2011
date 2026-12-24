'use strict';
// The installed phone app (see ../app): the phone's own voice, and reminders that ring while DidIt! is closed.
// In a browser every call here quietly does nothing.
const Native = {
  on: !!(window.Capacitor && Capacitor.isNativePlatform && Capacitor.isNativePlatform()), voices: [], langs: [], allowed: false, timer: 0,
  call(plugin, method, o) { return Capacitor.nativePromise(plugin, method, o || {}); },
  async init() {
    if (!this.on) return; document.documentElement.dataset.app = '';
    const voices = async () => { try { this.voices = (await this.call('TextToSpeech', 'getSupportedVoices')).voices || []; this.langs = (await this.call('TextToSpeech', 'getSupportedLanguages')).languages || []; } catch { } }; await voices(); if (!this.langs.length) setTimeout(voices, 2500);      // the speech engine can need a moment to start
    try { await this.call('LocalNotifications', 'createChannel', { id: 'didit', name: 'DidIt!', importance: 4, vibration: true }); this.allowed = (await this.call('LocalNotifications', 'checkPermissions')).display === 'granted'; } catch { }
    await this.taken(); this.plan(500); document.addEventListener('visibilitychange', () => { if (document.hidden) this.widget().catch(() => { }); });
  },
  tag: l => l === UI ? (UI === 'tr' ? 'tr-TR' : /^en/i.test(navigator.language || '') ? navigator.language : 'en-US') : LANGS[l][1],
  speaks(l) { return this.langs.some(x => x.toLowerCase().startsWith(l)); },
  // the six coaches get six different voices of the phone, where it has that many
  cast(l) { const v = this.voices.map((x, i) => ({ ...x, i })).filter(x => x.lang.toLowerCase().startsWith(l) && x.localService !== false && !/-language$/.test(x.voiceURI)); return v.length ? castVoices(v, x => x.voiceURI || x.name) : null; },
  voice(coach, l) { const c = this.cast(l); return c ? c[coach].i : -1; },
  pitch(coach, l) { const c = this.cast(l); return c ? pitchFor(c, coach, x => x.voiceURI || x.name) : SPLIT[coach].any; },
  say(text, l, rate, pitch, volume, coach) { return this.call('TextToSpeech', 'speak', { text, lang: this.tag(l), rate, pitch, volume, voice: this.voice(coach, l), queueStrategy: 0 }); },
  hush() { if (this.on) this.call('TextToSpeech', 'stop').catch(() => { }); },
  awake(v) { if (this.on) this.call('KeepAwake', v ? 'keepAwake' : 'allowSleep').catch(() => { }); },
  async ask() { if (!this.on) return false; try { this.allowed = (await this.call('LocalNotifications', 'requestPermissions')).display === 'granted'; } catch { } this.plan(100); return this.allowed; },
  // hand the next seven days to the phone; done again whenever something changes
  plan(ms = 4000) { if (!this.on) return; clearTimeout(this.timer); this.timer = setTimeout(() => { this.widget().catch(() => { }); this.schedule().catch(() => { }); }, ms); },
  // the home screen widget: a small record it can live on for three days, and four pictures of the person's own horizon
  async widget() {
    if (!this.on || !S.ready) return; const now = new Date(), d = today(), min = m => { const x = new Date(now); x.setHours(0, 0, 0, 0); return x.getTime() + m * 60000; }, ev = []; for (let i = 0; i < 3; i++) for (const e of events(addDays(now, i))) if (!e.done && e.m < 1440) ev.push([min(e.m) + i * 864e5, e.name, clock(e.m)]);
    const C = COACH[S.coach], words = a => a.map(x => named(x)).filter(x => x.length < 96), about = _t('{0} of {1} mornings this week'), state = { free: spare(), best: bestStreak(), all: Object.keys(S.days).filter(isDone).sort(), coach: C.name, color: C.color, say: { ask: words(C.wake), risk: words(C.risk), day: words([...C.brk, ...C.praise, ...CHEER.slice(0, 8)]), dusk: words(C.eve), night: words(C.night) }, sleep: mins(P().sleep), goal: P().goal, done: [...Array(8)].map((_, i) => dayKey(addDays(now, -i))).filter(k => dayDone(S.days[k])), water: { day: dayKey(), ml: d.water }, unit: US() ? 'oz' : 'ml', events: ev, plan: _t('{0} {0|step|steps}, {1} min', buildPlan(S.len).length, Math.max(1, Math.round(planMin(S.len)))),
      t: { about, raise: _t('Raise the sun'), now: _t('Now'), rest: _t('Rest well'), restSub: _t('The sun is back at {0}').replace('{0}', clock(mins(P().wake))), free: _t('That\'s all for today'), freeSub: _t('Nothing left on the list. Enjoy it.'), add: _t('Add {0} of water', vol(250)), point: UI === 'tr' ? ',' : '.', row: _t('in a row'), first: _t('Start a streak'), bestT: _t('Best {0}'), mornings: _t('{0} mornings'), album: _t('Your sunrises'), left: _t('{0} to go'), full: _t('Full!'), empty: _t('Thirsty…'), days: DAYS() }, goalMl: waterGoal() };
    const seen = Object.keys(S.days).filter(isDone).sort().slice(-28), art = ['h3', mornings(), S.coach, S.wear, UI, dayKey(), seen.map(k => Object.keys(S.days[k].steps).length).join('')].join('-'), r = await this.call('Home', 'widget', { state: JSON.stringify(state), art }); this.placed = r.placed; if (r.need) await this.call('Home', 'art', { art, pictures: { ...widgetArt(), ...await coachArt(), album: await albumArt() } });
  },
  // glasses tapped on the home screen while DidIt! was closed
  async taken() { if (!this.on) return; try { const r = await this.call('Home', 'taken'); if (r.open && VIEW[r.open] && S.ready) setTimeout(() => !$('.play') && go(r.open), 60); if (r.glasses > 0 && /^\d{4}-\d\d-\d\d$/.test(r.day)) { const d = S.days[r.day] || (r.day === dayKey() ? today() : null); if (d) { d.water += r.glasses * 250; Store.save(); this.widget().catch(() => { }); } } } catch { } },
  async pin(widget) { try { return (await this.call('Home', 'pin', { widget })).asked; } catch { return false; } },
  async schedule() {
    if (!this.allowed || !S.ready) return; const old = (await this.call('LocalNotifications', 'getPending')).notifications || []; if (old.length) await this.call('LocalNotifications', 'cancel', { notifications: old.map(n => ({ id: n.id })) });
    const L = [], now = Date.now(), C = COACH[S.coach]; for (let d = 0; d < 7; d++) {
      const day = addDays(new Date(), d), key = dayKey(day), at = m => { const x = new Date(day); x.setHours(0, 0, 0, 0); x.setMinutes(m); return x; }, put = (id, m, title, body) => { const x = at(m); if (x.getTime() > now + 30000) L.push({ id: (d + 1) * 1000 + id, title, body, channelId: 'didit', schedule: { at: x.toISOString(), allowWhileIdle: true } }); };
      if (!dayDone(S.days[key])) put(0, mins(P().wake), _t('Raise the sun'), named(rota(C.wake, S.coach, day)));
      events(day).forEach((e, i) => { if (!e.done) put(i + 1, e.m, e.name, Remind.line(e, day)); });
    }
    // one kind word on the day that would end a streak, late enough to be true
    const st = streak(); if (st > 2) for (let d = 0; d < 7; d++) { const day = addDays(new Date(), d); if (isDone(dayKey(day)) || countRun(isDone, day, spare())) continue; const x = new Date(day); x.setHours(0, mins(P().wake) + 200, 0, 0); if (x.getTime() > now + 30000) L.push({ id: 9000, title: _t('{0} mornings in a row', st), body: _t('Today keeps it going. Four steps are enough.'), channelId: 'didit', schedule: { at: x.toISOString(), allowWhileIdle: true } }); break; }
    if (L.length) await this.call('LocalNotifications', 'schedule', { notifications: L }); this.count = L.length;
  }
};
// the app's own sky, drawn small, in the four lights a widget can stand in
function widgetArt() {
  const out = {}; for (const [k, now] of Object.entries({ wait: { t: .3, alt: -.02, x: .5, r: .11 }, day: { t: 1, alt: .5, x: .66, r: .062 }, dusk: { t: 1.45, alt: .12, x: .76, r: .075 }, night: { t: 2, alt: .56, x: .68, r: .05 } })) {
    const cv = document.createElement('canvas'); cv.width = 720; cv.height = 360; const g = cv.getContext('2d'); g.scale(2, 2); Object.assign(Object.create(Sky), { cv, g, w: 360, h: 180, now: { hor: .8, ...now }, extra: [], pop: 1, count: undefined, bare: false }).draw(); out[k] = cv.toDataURL('image/png').split(',')[1];
  } return out;
}
// any drawing as a picture, for the widgets, which cannot draw SVG
const toPng = (svgText, w, h2) => new Promise(ok => { const i = new Image(); i.onload = () => { const c = document.createElement('canvas'); c.width = w; c.height = h2; c.getContext('2d').drawImage(i, 0, 0, w, h2); ok(c.toDataURL('image/png').split(',')[1]); }; i.onerror = () => ok(''); i.src = 'data:image/svg+xml;charset=utf-8,' + encodeURIComponent(svgText); });
// a coach with one face, as a picture of its own
async function coachShot(c, x, view, w, h2) {
  if (Room.can()) try { await Room.load(c); const b = new Bust3(c, { view }), v = b.svg; await sleep(0); b.set(x); b.t = 1300; b.blink = 1e9; for (let i = 0; i < 12; i++) for (const k in x) b.cur[k] = x[k]; v.width = w; v.height = h2; b.fixed = true; return b.draw(false) ? v.toDataURL('image/png').split(',')[1] : ''; } catch { }
  const b = new FlatBust(c, { view }); b.set(x); b.t = 100; b.head.nextBlink = 1e9; for (let i = 0; i < 40; i++) b.tick(16, false); b.svg.setAttribute('width', w); b.svg.setAttribute('height', h2); return toPng(new XMLSerializer().serializeToString(b.svg), w, h2);
}
// the coach in the moods a day can bring, wearing what the streak has won
async function coachArt() {
  const M = { ask: { smile: .9, brow: 1, lookUp: .7 }, joy: { smile: 1.7, w: 14, open: .5, brow: .5 }, wink: { smile: 1.7, w: 14, open: .5, close: 1 }, worry: { smile: -.7, w: 8.5, brow: 1.6, lookUp: .3 }, sleep: { smile: .5, close: 1 } }, out = {};
  for (const [k, x] of Object.entries(M)) { out['coach-' + k] = await coachShot(S.coach, x, '-82 -104 164 196', 410, 490); } return out;
}
// four weeks of sunrises, seven to a row, today last
function albumArt() {
  const now = new Date(), cell = (k, x, y) => { const d = S.days[k], at = `x="${x}" y="${y}" width="96" height="112"`; return dayDone(d) ? `<svg ${at} viewBox="0 0 100 120" preserveAspectRatio="xMidYMid slice">${dawnSVG(k, d).replace(/^<svg[^>]*>|<\/svg>$/g, '')}</svg>` : `<rect ${at} rx="16" fill="#fff" opacity="${k === dayKey() ? .26 : .1}"/>`; };
  let s = ''; for (let i = 0; i < 28; i++) s += `<g clip-path="url(#c${i})">${cell(dayKey(addDays(now, i - 27)), (i % 7) * 104, Math.floor(i / 7) * 120)}</g>`; const clips = [...Array(28)].map((_, i) => `<clipPath id="c${i}"><rect x="${(i % 7) * 104}" y="${Math.floor(i / 7) * 120}" width="96" height="112" rx="16"/></clipPath>`).join('');
  return toPng(`<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 720 472" width="720" height="472"><defs>${clips}</defs>${s}</svg>`, 720, 472);
}
// the phone's back button: close what is open, else go to Today; false leaves the app
function onBack() { const x = document.querySelector('.back .sheet header button'), b = document.querySelector('.onb .ptop .ib'); if (x) { x.click(); return true; } if (Player.now && Player.now.alive) { Player.now.close(); return true; } if (b) { b.click(); return true; } if (S.ready && (route !== 'bugun' || document.querySelector('.fin'))) { go('bugun'); return true; } return false; }
if (!Native.on && matchMedia('(display-mode: standalone)').matches) { history.pushState({}, ''); addEventListener('popstate', () => { if (onBack()) history.pushState({}, ''); else history.back(); }); }
