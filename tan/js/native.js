'use strict';
// The installed phone app (see ../app): the phone's own voice, and reminders that ring while Sunup is closed.
// In a browser every call here quietly does nothing.
const Native = {
  on: !!(window.Capacitor && Capacitor.isNativePlatform && Capacitor.isNativePlatform()), voices: [], langs: [], allowed: false, timer: 0,
  call(plugin, method, o) { return Capacitor.nativePromise(plugin, method, o || {}); },
  async init() {
    if (!this.on) return; document.documentElement.dataset.app = '';
    const voices = async () => { try { this.voices = (await this.call('TextToSpeech', 'getSupportedVoices')).voices || []; this.langs = (await this.call('TextToSpeech', 'getSupportedLanguages')).languages || []; } catch { } }; await voices(); if (!this.langs.length) setTimeout(voices, 2500);      // the speech engine can need a moment to start
    try { await this.call('LocalNotifications', 'createChannel', { id: 'sunup', name: 'Sunup', importance: 4, vibration: true }); this.allowed = (await this.call('LocalNotifications', 'checkPermissions')).display === 'granted'; } catch { }
    this.plan(500);
  },
  tag: l => l === UI ? (UI === 'tr' ? 'tr-TR' : /^en/i.test(navigator.language || '') ? navigator.language : 'en-US') : LANGS[l][1],
  speaks(l) { return this.langs.some(x => x.toLowerCase().startsWith(l)); },
  // the four coaches get four different voices of the phone, where it has that many
  voice(coach, l) { const v = this.voices.map((x, i) => ({ ...x, i })).filter(x => x.lang.toLowerCase().startsWith(l) && x.localService !== false), fit = v.find(x => LIKE[coach].test(x.voiceURI || x.name)); return fit ? fit.i : v.length > 3 ? v[COACH_IDS.indexOf(coach) % v.length].i : -1; },
  say(text, l, rate, pitch, volume, coach) { return this.call('TextToSpeech', 'speak', { text, lang: this.tag(l), rate, pitch, volume, voice: this.voice(coach, l), queueStrategy: 0 }); },
  hush() { if (this.on) this.call('TextToSpeech', 'stop').catch(() => { }); },
  awake(v) { if (this.on) this.call('KeepAwake', v ? 'keepAwake' : 'allowSleep').catch(() => { }); },
  async ask() { if (!this.on) return false; try { this.allowed = (await this.call('LocalNotifications', 'requestPermissions')).display === 'granted'; } catch { } this.plan(100); return this.allowed; },
  // hand the next seven days to the phone; done again whenever something changes
  plan(ms = 4000) { if (!this.on) return; clearTimeout(this.timer); this.timer = setTimeout(() => this.schedule().catch(() => { }), ms); },
  async schedule() {
    if (!this.allowed || !S.ready) return; const old = (await this.call('LocalNotifications', 'getPending')).notifications || []; if (old.length) await this.call('LocalNotifications', 'cancel', { notifications: old.map(n => ({ id: n.id })) });
    const L = [], now = Date.now(), C = COACH[S.coach]; for (let d = 0; d < 7; d++) {
      const day = addDays(new Date(), d), key = dayKey(day), at = m => { const x = new Date(day); x.setHours(0, 0, 0, 0); x.setMinutes(m); return x; }, put = (id, m, title, body) => { const x = at(m); if (x.getTime() > now + 30000) L.push({ id: (d + 1) * 1000 + id, title, body, channelId: 'sunup', schedule: { at: x.toISOString(), allowWhileIdle: true } }); };
      if (!dayDone(S.days[key])) put(0, mins(P().wake), _t('Raise the sun'), say(S.coach, C.wake));
      events(day).forEach((e, i) => { if (!e.done) put(i + 1, e.m, e.name, Remind.line(e)); });
    }
    if (L.length) await this.call('LocalNotifications', 'schedule', { notifications: L }); this.count = L.length;
  }
};
// the phone's back button: close what is open, else go to Today; false leaves the app
function onBack() { const x = document.querySelector('.back .sheet header button'), b = document.querySelector('.onb .ptop .ib'); if (x) { x.click(); return true; } if (Player.now && Player.now.alive) { Player.now.close(); return true; } if (b) { b.click(); return true; } if (S.ready && (route !== 'bugun' || document.querySelector('.fin'))) { go('bugun'); return true; } return false; }
if (!Native.on && matchMedia('(display-mode: standalone)').matches) { history.pushState({}, ''); addEventListener('popstate', () => { if (onBack()) history.pushState({}, ''); else history.back(); }); }
