'use strict';
// ---- sounds made on the spot: no audio files
const Snd = {
  ctx: null, out: null,
  wake() { try { if (!this.ctx) { const C = window.AudioContext || window.webkitAudioContext; if (!C) return; this.session(); const c = this.ctx = new C({ latencyHint: 'balanced' }); this.out = c.createGain(); this.out.gain.value = .9; const k = c.createDynamicsCompressor(); this.out.connect(k).connect(c.destination); const n = c.sampleRate * 2.6, b = c.createBuffer(2, n, c.sampleRate); for (let ch = 0; ch < 2; ch++) { const d = b.getChannelData(ch); for (let i = 0; i < n; i++) d[i] = (Math.random() * 2 - 1) * Math.pow(1 - i / n, 2.6); } this.rev = c.createConvolver(); this.rev.buffer = b; const rg = c.createGain(); rg.gain.value = .5; this.rev.connect(rg).connect(this.out); } if (this.ctx.state !== 'running' && this.ctx.state !== 'closed') this.ctx.resume().catch(() => { }); } catch { } },
  // on an iPhone sound made by a page is muted by the silent switch unless the page says it plays something; with the microphone open it has to say that instead
  session(t = 'playback') { try { if (navigator.audioSession) navigator.audioSession.type = t; } catch { } },
  tone(f, t = 0, dur = .5, type = 'sine', vol = .2, wet = .3, to = this.out) { const c = this.ctx; if (!c) return; const at = c.currentTime + t, o = c.createOscillator(), g = c.createGain(); o.type = type; o.frequency.value = f; g.gain.setValueAtTime(0, at); g.gain.linearRampToValueAtTime(vol, at + .008); g.gain.exponentialRampToValueAtTime(.0001, at + dur); o.connect(g).connect(to); if (wet) { const w = c.createGain(); w.gain.value = wet; g.connect(w).connect(this.rev); } o.start(at); o.stop(at + dur + .05); return o; },
  fx(n) {
    if (!S.settings.sfx || !this.ctx) return;
    if (n === 'chime') { [660, 990, 1320].forEach((f, i) => this.tone(f, i * .05, 1.4, 'sine', .11 / (i + 1), .5)); }
    else if (n === 'step') { [523, 659, 784, 1047].forEach((f, i) => this.tone(f, i * .085, .9, 'triangle', .1, .4)); }
    else if (n === 'done') { [392, 523, 659, 784, 1047, 1319].forEach((f, i) => this.tone(f, i * .13, 1.8, 'triangle', .11, .6)); }
    else if (n === 'tick') this.tone(880, 0, .06, 'square', .025, 0);
    else if (n === 'in') { const o = this.tone(262, 0, .7, 'sine', .1, .4); o && o.frequency.linearRampToValueAtTime(392, this.ctx.currentTime + .5); }
    else if (n === 'ex') { const o = this.tone(392, 0, .7, 'sine', .1, .4); o && o.frequency.linearRampToValueAtTime(262, this.ctx.currentTime + .5); }
    else if (n === 'pop') { const o = this.tone(700 + Math.random() * 400, 0, .13, 'sine', .22, .1); o && o.frequency.exponentialRampToValueAtTime(180, this.ctx.currentTime + .11); }
    else if (n === 'drop') { const o = this.tone(420 + Math.random() * 200, 0, .16, 'sine', .16, .4); o && o.frequency.exponentialRampToValueAtTime(1100, this.ctx.currentTime + .1); }
    else if (n === 'spin') this.tone(500 + Math.random() * 90, 0, .04, 'triangle', .08, 0);
  }
};
// browsers only let sound start on a touch, and they disagree on which part of it counts
for (const e of ['pointerdown', 'pointerup', 'touchend', 'click', 'keydown']) addEventListener(e, () => Snd.wake(), true); document.addEventListener('visibilitychange', () => { if (!document.hidden && Snd.ctx) Snd.wake(); });

// ---- endless music: two moods, composed as it plays
const Music = {
  on: false, mood: null, el: null,
  start(mood) {
    this.stop(); Snd.wake(); const c = Snd.ctx; if (!c) return; this.on = true; this.mood = mood; const g = this.g = c.createGain(); g.gain.setValueAtTime(0, c.currentTime); g.gain.linearRampToValueAtTime(.8, c.currentTime + 2.5); g.connect(Snd.out);
    const lively = mood === 'enerji', bpm = lively ? 108 : 58, beat = 60 / bpm, roots = lively ? [[0, 4, 7, 11], [-3, 0, 4, 9], [5, 9, 12, 16], [7, 11, 14, 17]] : [[0, 7, 11, 16], [-3, 4, 7, 12], [5, 9, 12, 16], [-5, 2, 7, 11]], base = lively ? 57 : 53, hz = n => 440 * Math.pow(2, (n - 69) / 12), pent = [0, 2, 4, 7, 9, 12, 14, 16];
    let step = 0, at = c.currentTime + .15; const r = Math.random;
    const nb = c.createBuffer(1, c.sampleRate * 2, c.sampleRate), nd = nb.getChannelData(0); for (let i = 0; i < nd.length; i++) nd[i] = r() * 2 - 1;
    const noise = (t, dur, f, v, type = 'highpass') => { const s = c.createBufferSource(), k = c.createBiquadFilter(), e = c.createGain(); s.buffer = nb; k.type = type; k.frequency.value = f; e.gain.setValueAtTime(v, t); e.gain.exponentialRampToValueAtTime(.0001, t + dur); s.connect(k).connect(e).connect(g); s.start(t, r()); s.stop(t + dur); };
    const pad = (f, t, dur, v) => { for (const det of [-5, 5]) { const o = c.createOscillator(), k = c.createBiquadFilter(), e = c.createGain(); o.type = lively ? 'sawtooth' : 'triangle'; o.frequency.value = f; o.detune.value = det; k.type = 'lowpass'; k.frequency.value = lively ? 900 : 700; e.gain.setValueAtTime(0, t); e.gain.linearRampToValueAtTime(v, t + dur * .35); e.gain.linearRampToValueAtTime(0, t + dur * 1.15); o.connect(k).connect(e); e.connect(g); const w = c.createGain(); w.gain.value = .5; e.connect(w).connect(Snd.rev); o.start(t); o.stop(t + dur * 1.2); } };
    if (!lively) { const s = c.createBufferSource(), k = c.createBiquadFilter(), e = c.createGain(), l = c.createOscillator(), lg = c.createGain(); s.buffer = nb; s.loop = true; k.type = 'lowpass'; k.frequency.value = 480; e.gain.value = .05; l.frequency.value = .09; lg.gain.value = .035; l.connect(lg).connect(e.gain); s.connect(k).connect(e).connect(g); s.start(); l.start(); this.loop = [s, l]; }
    const sched = () => {
      if (!this.on) return;
      while (at < c.currentTime + 1.4) {
        const bar = Math.floor(step / 16) % 4, q = step % 16, ch = roots[bar], t = at;
        if (q === 0) ch.forEach((n, i) => pad(hz(base + n), t, beat * 4, (lively ? .02 : .045) / (1 + i * .15)));
        if (lively) {
          if (q % 4 === 0) { const o = c.createOscillator(), e = c.createGain(); o.frequency.setValueAtTime(130, t); o.frequency.exponentialRampToValueAtTime(42, t + .13); e.gain.setValueAtTime(.42, t); e.gain.exponentialRampToValueAtTime(.001, t + .26); o.connect(e).connect(g); o.start(t); o.stop(t + .3); }
          if (q % 4 === 2) noise(t, .06, 7000, .07); if (q % 8 === 4) noise(t, .13, 1800, .1, 'bandpass');
          if ([0, 3, 6, 10, 12].includes(q)) Snd.tone(hz(base - 24 + ch[0] + (q === 10 ? 7 : 0)), t - c.currentTime, .24, 'triangle', .2, 0, g);
          if ([0, 3, 6, 8, 11, 14].includes(q) && r() < .85) Snd.tone(hz(base + 12 + pent[(step * 3 + bar) % 8]), t - c.currentTime, .3, 'triangle', .065, .35, g);
        } else if (q % 2 === 0 && r() < .34) Snd.tone(hz(base + 12 + pent[Math.floor(r() * 8)]), t - c.currentTime + r() * .05, 2.2, 'sine', .06, .8, g);
        step++; at += beat / 4;
      }
    };
    sched(); this.tm = setInterval(sched, 160);
  },
  duck(on) { if (this.on && this.g) this.g.gain.setTargetAtTime(on ? .28 : .8, Snd.ctx.currentTime, .25); if (this.el) this.el.volume = on ? .3 : 1; },
  stop() { clearInterval(this.tm); if (this.on && this.g) { const g = this.g, l = this.loop; g.gain.cancelScheduledValues(Snd.ctx.currentTime); g.gain.setTargetAtTime(0, Snd.ctx.currentTime, .4); setTimeout(() => { try { l && l.forEach(x => x.stop()); g.disconnect(); } catch { } }, 2200); } this.loop = null; this.on = false; this.mood = null; if (this.el) { this.el.pause(); this.el = null; } },
  file(blob) { this.stop(); const a = this.el = new Audio(URL.createObjectURL(blob)); a.loop = true; a.play().catch(() => toast(_t('This audio file could not be played.'))); this.mood = 'dosya'; },
  // the person's own song stays in this browser
  db() { return new Promise((ok, no) => { const r = indexedDB.open('tan-muzik', 1); r.onupgradeneeded = () => r.result.createObjectStore('s'); r.onsuccess = () => ok(r.result); r.onerror = no; }); },
  async keep(f) { try { const d = await this.db(); await new Promise((ok, no) => { const t = d.transaction('s', 'readwrite'); t.objectStore('s').put({ blob: f, name: f.name }, 'song'); t.oncomplete = ok; t.onerror = no; }); return true; } catch { return false; } },
  async mine() { try { const d = await this.db(); return await new Promise(ok => { const r = d.transaction('s').objectStore('s').get('song'); r.onsuccess = () => ok(r.result || null); r.onerror = () => ok(null); }); } catch { return null; } }
};

// ---- the coach's voice. First choice: recorded lines, one real voice per coach (voice/*.mp3, made with Kokoro; see tools/voices).
// What is not recorded (AI replies, the person's own sentences) is read by Claude's voices on claude.ai or by the device.
const Pack = {
  idx: null, buf: {}, name: { nil: 'river', ates: 'blaze', defne: 'daphne', mujgan: 'marge', chad: 'chad', bestie: 'bestie' },
  async init() { try { const r = await fetch('voice/index.json'); if (r.ok) this.idx = await r.json(); } catch { } if (this.idx) (S.ready ? this.load(this.of(S.coach, UI)) : this.first()).catch(() => { }); addEventListener('online', () => { if (S.ready && !this.ready[this.of(S.coach, UI)]) { this.buf = {}; this.soon(S.coach); } }); },
  // the whole voice of one coach, ahead of time; before someone has chosen, the small pack with everyone's first words is enough
  soon(c) { if (this.idx) this.load(this.of(c, UI)).catch(() => { }); },
  small(L = ['ask', 'intro']) { return L.map(n => n + (UI === 'tr' ? '-tr' : '')).filter(n => this.idx && this.idx[n]); },
  async first() { for (const n of this.small()) await this.load(n); },
  // On a web page the packs lie beside it. The phone app fetches a coach's voice from the internet the first time it is needed and keeps it;
  // until then the first words of every coach come from a small pack inside the app.
  got: {},
  load(n) { if (!n) return Promise.reject(new Error('no pack')); return this.ready[n] ? Promise.resolve(this.ready[n]) : this.buf[n] || (this.buf[n] = this.fetch(n).then(b => { this.ready[n] = b; delete this.got[n]; this.tell(); return b; }).catch(e => { delete this.got[n]; this.tell(n); setTimeout(() => delete this.buf[n], 20000); throw e; })); },
  ready: {}, tell(bad) { document.dispatchEvent(new CustomEvent('pack', { detail: bad })); },
  async fetch(n) {
    const src = Native.on && this.idx._from && !/^(ask|intro|swap)/.test(n) ? this.idx._from : null, key = src && src.v + '/' + n; if (src) { const k = await this.kept(key).catch(() => null); if (k) return k; }
    const r = await fetch((src ? src.url : 'voice/') + n + '.mp3'); if (!r.ok) throw new Error(r.status); if (!src) return r.arrayBuffer();
    const size = Object.values(this.idx[n]).reduce((a, [o, l]) => Math.max(a, o + l), 0), c = [], rd = r.body.getReader(); let have = 0; for (; ;) { const { done, value } = await rd.read(); if (done) break; c.push(value); have += value.length; this.got[n] = Math.min(.99, have / size); this.tell(); }
    if (have < size) throw new Error('short'); const b = await new Blob(c).arrayBuffer(); this.kept(key, b.slice(0)).then(() => this.tidy(src.v)).catch(() => { }); return b;
  },
  db() { return new Promise((ok, no) => { const r = indexedDB.open('didit-voice', 1); r.onupgradeneeded = () => r.result.createObjectStore('p'); r.onsuccess = () => ok(r.result); r.onerror = no; }); },
  async kept(name, put) { const d = await this.db(); return new Promise((ok, no) => { const s = d.transaction('p', put ? 'readwrite' : 'readonly').objectStore('p'), r = put ? s.put(put, name) : s.get(name); r.onsuccess = () => ok(r.result); r.onerror = no; }); },
  // recordings of an earlier version of the app are of no use any more
  async tidy(v) { const d = await this.db(), s = d.transaction('p', 'readwrite').objectStore('p'), r = s.getAllKeys(); r.onsuccess = () => r.result.filter(k => !k.startsWith(v + '/')).forEach(k => s.delete(k)); },
  of(coach, lang) { const n = lang !== UI ? 'lesson-' + lang : this.name[coach] + (UI === 'tr' ? '-tr' : ''); return this.idx && this.idx[n] ? n : null; },
  // cut a text into recorded pieces; a sentence that only carries a number may stay silent (the caption shows it)
  cut(n, text, who = '') {
    const I = who ? new Proxy(this.idx[n], { get: (o, k) => o[who + k] }) : this.idx[n]; let s = text.trim(); if (S.profile.name) s = s.replace(new RegExp(' ' + S.profile.name.replace(/[.*+?^${}()|[\]\\]/g, '\\$&') + '(?![\\p{L}\\d])', 'gu'), ''); const out = []; let miss = 0;
    while (s) { let hit = null; const ends = [...s.matchAll(/[.!?…:](?=\s|$)|$/g)].map(m => m.index + (m[0] ? 1 : 0)).reverse(); for (const e of ends) { const k = s.slice(0, e).trim(); if (I[k] || I[k + '.']) { hit = [I[k] || I[k + '.'], k, e]; break; } } if (hit) { out.push(hit); s = s.slice(hit[2]).trim(); continue; } const e = ends[ends.length - 1] || s.length; if (!/\d/.test(s.slice(0, e))) return null; miss++; s = s.slice(e).trim(); }
    return out.length ? out : null;
  }
};
// system voices that suit each character, where the device has them
const LIKE = { nil: /samantha|uk english female|sonia|libby|karen|yelda|x-(sfg|iob|efu)/i, ates: /daniel|alex\b|aaron|uk english male|ryan|guy|david|tolga|cem|x-(iom|tpd|iol|ama)/i, defne: /serena|martha|zira|jenny|google us english|filiz|x-(tpf|iog|cfs)/i, mujgan: /grandma|moira|tessa|susan|hazel|catherine|emel|x-(tpc|mfm)/i, chad: /alex\b|gordon|arthur|aaron|david|mark|ahmet|x-(tpd|iol|tmc)/i, bestie: /zoe|ava\b|allison|nicky|aria|libby|x-(iob|sfg|efu)/i };
const ODD = /albert|bad news|bahh|bells|boing|bubbles|cellos|good news|jester|organ|superstar|trinoids|whisper|wobble|zarvox|fred|junior|kathy|ralph|eddy|flo\b|grandpa|reed|rocko|sandy|shelley/i;
// which of the device's voices are a man's, as far as the names tell
const MAN = /\b(male|man|erkek|daniel|alex|aaron|arthur|gordon|oliver|thomas|fred|ryan|guy|david|mark|george|james|tolga|ahmet|cem|x-(iom|tpd|iol|rjs|gbd|gbb|aub|aud|ama|tmc))\b/i;
// With too few voices to go round, pitch makes the difference: Blaze goes down to a man's range, Marge a little lower and Daphne in between, River above.
const MEN = ['ates', 'chad'], SPLIT = { ates: { man: .85, any: .55 }, nil: { man: 1.5, any: 1.25 }, defne: { man: 1.3, any: .98 }, mujgan: { man: 1.15, any: .8 }, chad: { man: .7, any: .45 }, bestie: { man: 1.6, any: 1.45 } };
const isMan = me => MAN.test(me) && !/female|woman|kadın/i.test(me);
function pitchFor(cast, coach, id) { const me = id(cast[coach]), shared = Object.keys(cast).some(c => c !== coach && id(cast[c]) === me), man = isMan(me); if (!shared && LIKE[coach].test(me) && man === MEN.includes(coach)) return MEN.includes(coach) ? .95 : COACH[coach].pitch; return SPLIT[coach][man ? 'man' : 'any']; }
// six coaches, six different voices of this device as long as it has them
function castVoices(list, id) { const used = new Set(), out = {}, ok = list.filter(v => !ODD.test(id(v))), all = ok.length ? ok : list; for (const c of ['ates', 'nil', 'defne', 'mujgan', 'chad', 'bestie']) { const fit = v => isMan(id(v)) === MEN.includes(c), free = all.filter(v => !used.has(id(v))), v = list.find(v => !used.has(id(v)) && LIKE[c].test(id(v)) && fit(v)) || free.find(fit) || all.find(fit) || free[0] || all[0]; if (v) { used.add(id(v)); out[c] = v; } } return out; }
// the shape of the mouth for each letter: o open, w half width, r rounding, s extra smile
const SOUND = (() => { const m = {}, set = (l, v) => { for (const c of l) m[c] = v; }; set('aâ', { o: .82, w: 11, r: 0, s: 0 }); set('eêé', { o: .5, w: 11.6, r: 0, s: .15 }); set('iıîíy', { o: .3, w: 12.2, r: 0, s: .35 }); set('oóô', { o: .62, w: 9.6, r: .8, s: 0 }); set('uüöúûw', { o: .36, w: 8.8, r: 1, s: 0 }); set('mbp', { o: 0, w: 10.4, r: 0, s: .1 }); set('fv', { o: .09, w: 10.6, r: 0, s: .1 }); set('szcçjxşt', { o: .2, w: 11.4, r: 0, s: .2 }); set('lndrkgğhq', { o: .3, w: 10.9, r: 0, s: .1 }); set(' ', { o: .12, w: 10.5, r: 0, s: .2 }); set('.,!?;:…', { o: 0, w: 10.5, r: 0, s: .4 }); return m; })();
const Voice = {
  t: null, speaking: false, id: 0, voices: [], now: null, src: null,
  init() { Pack.init(); const s = window.speechSynthesis; if (s) { const l = () => { this.voices = s.getVoices(); this.casts = {}; }; l(); s.addEventListener && s.addEventListener('voiceschanged', l); } if (window.claude && claude.use) claude.use('tts').then(t => this.t = t).catch(() => { }); },
  find(lang) { return this.voices.filter(v => v.lang.replace('_', '-').toLowerCase().startsWith(lang)); },
  has(lang = UI) { return !!(Pack.idx && Pack.of(S.coach, lang)) || !!this.t || Native.speaks(lang) || this.find(lang).length > 0; },
  // what the mouth does right now: the letter being said, opened by how loud the recording is
  shape() {
    const n = this.now; if (!n) { const t = performance.now(); return { ...SOUND.e, o: .2 + .2 * Math.sin(t / 90) }; } const k = (performance.now() - n.t0) / n.dur; if (k < 0 || k >= 1) return SOUND['.']; const L = n.text, i = k * L.length, a = SOUND[L[Math.floor(i)]] || SOUND.l, b = SOUND[L[Math.floor(i) + 1]] || SOUND['.'], f = i % 1, m = { o: lerp(a.o, b.o, f), w: lerp(a.w, b.w, f), r: lerp(a.r, b.r, f), s: lerp(a.s, b.s, f) };
    if (n.an) { n.an.getFloatTimeDomainData(n.d); let e = 0; for (const x of n.d) e += x * x; e = Math.sqrt(e / n.d.length); m.o = e < .012 ? 0 : Math.max(m.o * .85, .1) * clamp(.5 + e * 5, .5, 1.3); } return m;
  },
  mouth(text, ms, an) { this.now = { text: text.toLocaleLowerCase(LOC), t0: performance.now(), dur: ms, an, d: an ? new Float32Array(an.fftSize) : null }; },
  // why nothing was heard the last time: 'blocked' by the browser, 'net' when the recording could not be fetched
  why: '',
  async play(n, parts, id, { volume = 1, rate = 1 } = {}) {
    Snd.wake(); const c = Snd.ctx, file = Pack.ready[n] || await Promise.race([Pack.load(n).catch(() => null), sleep(Native.on ? 2500 : 15000).then(() => null)]); if (id !== this.id) return true; if (!file) { this.why = 'net'; return false; }
    if (c && c.state !== 'running') { await Promise.race([c.resume().catch(() => { }), sleep(Snd.held ? 60 : 1200)]); if (id !== this.id) return true; Snd.held = c.state !== 'running'; } if (!c || c.state !== 'running' || Snd.stuck) return this.tape(file, parts, id, volume, rate);
    const an = c.createAnalyser(); an.fftSize = 512; const g = c.createGain(); g.gain.value = volume; an.connect(g).connect(c.destination);
    // every sentence is unpacked first and then lined up on the sound card's own clock, so that nothing the page is busy with can put a hole between them
    const B = await Promise.all(parts.map(([[off, len]]) => c.decodeAudioData(file.slice(off, off + len)))); if (id !== this.id) return true; const t0 = c.currentTime; let at = t0 + .03; const Q = B.map((b, i) => { const s = c.createBufferSource(); s.buffer = b; s.playbackRate.value = rate; s.connect(an); s.start(at); const q = { s, from: at, ms: b.duration * 1000 / rate, text: parts[i][1] }; at += b.duration / rate + .10; return q; }); const src = this.src = { stop() { for (const q of Q) try { q.s.stop(); } catch { } } };
    // some phones call the sound running while its clock stands still: then the plain player takes over
    if (!Snd.sure) { if (volume > .5) this.mouth(Q[0].text, Q[0].ms, an); await sleep(450); if (id !== this.id) return true; if (c.currentTime === t0) { src.stop(); Snd.stuck = true; return this.tape(file, parts, id, volume, rate); } Snd.sure = true; }
    for (const q of Q) { const wait = (q.from - c.currentTime) * 1000; if (wait > 4) await sleep(wait); if (id !== this.id) return true; const late = (c.currentTime - q.from) * 1000; if (volume > .5) { this.mouth(q.text, q.ms, an); this.now.t0 = performance.now() - late; } if (late < q.ms) await Promise.race([new Promise(ok => q.s.onended = ok), sleep(q.ms - late + 700)]); if (id !== this.id) return true; }
    this.why = ''; return true;
  },
  // the same recording through an ordinary audio player, for when the page's sound engine is held back
  async tape(file, parts, id, volume, rate) {
    for (const [[off, len], text] of parts) {
      const a = new Audio(URL.createObjectURL(new Blob([file.slice(off, off + len)], { type: 'audio/mpeg' }))); a.volume = volume; a.playbackRate = rate; this.src = { stop() { a.pause(); } }; try { await a.play(); } catch (e) { URL.revokeObjectURL(a.src); if (id !== this.id) return true; this.why = 'blocked'; return false; }
      const ms = len / 6 / rate; if (volume > .5) this.mouth(text, ms); await Promise.race([new Promise(ok => a.onended = a.onpause = ok), sleep(ms + 1500)]); URL.revokeObjectURL(a.src); if (id !== this.id) return true;
    }
    this.why = ''; return true;
  },
  // someone tapped to hear it again. A second tap soon after means they hear nothing, so say where to look
  check(el) { const t = performance.now(), again = t - (el.tapped || -1e9) < 12000; el.tapped = t; Native.volume().then(v => { if (v === 0) toast(_t('Your phone\'s media volume is at zero. Turn it up to hear your coach.'), 5000); else if (again && !this.why) toast(_t('Can\'t hear me? Turn up the media volume and check that no headphones are connected.'), 5000); }); },
  explain() { if (this.why) toast(this.why === 'blocked' ? _t('The browser is holding the sound back. Tap once more.') : _t('The voice could not be loaded. Check your internet.'), 5000); },
  // resolves when the words are over: true if they were heard to the end
  async speak(text, { coach = S.coach, lang = UI, rate = 1, volume = 1, force = false } = {}) {
    this.hush(); const id = ++this.id, C = COACH[coach]; if (!text) return true;
    const quiet = async () => { this.mouth(text, 400 + text.length * 50); await sleep(Math.min(9000, 500 + text.length * 55)); };
    if (!S.settings.voice && !force) { await quiet(); return id === this.id; }
    this.speaking = true; this.t0 = performance.now(); Music.duck(true);
    try {
      if (lang === 'tr' && UI === 'tr' && Live.idx && P().name && text.includes(P().name)) { try { if (await Live.recall(text, coach, id)) return id === this.id; if (id !== this.id) return false; if (Live.state === 'ready' && await Live.say(text, coach, lang, id)) return id === this.id; } catch { } if (id !== this.id) return false; this.speaking = true; }
      // the recording: from whichever pack is here already, else from the smallest that has these words
      const n = Pack.of(coach, lang), slow = n && lang !== UI && rate < .8 && Pack.idx[n][text + '~'], has = (slow ? [[n, [[slow, text]]]] : [...(lang === UI ? Pack.small().map(k => [k, Pack.cut(k, text, coach + ':')]) : []), [n, n && Pack.cut(n, text)], ...(lang === UI ? Pack.small(['swap']).map(k => [k, Pack.cut(k, text, coach + ':')]) : [])]).filter(x => x[1]).sort((a, b) => !!Pack.ready[b[0]] - !!Pack.ready[a[0]]); this.why = '';
      if (has.length) { if (S.ready && coach === S.coach && lang === UI) Pack.soon(coach); for (const [k, parts] of has) { try { if (await this.play(k, parts, id, slow ? {} : { rate: lang !== UI && rate < .8 ? rate : 1 })) return id === this.id; } catch { } if (id !== this.id) return false; if (this.why === 'blocked') { this.speaking = false; await quiet(); return id === this.id; } } }
      if (Live.w && ['en', 'tr'].includes(lang)) { try { if (await Live.say(text, coach, lang, id)) return id === this.id; } catch { } if (id !== this.id) return false; this.speaking = true; }
      // Claude's four voices are only told apart in English; in other languages the device's voice, pitched per coach, keeps the characters distinct
      if (this.t && (lang === 'en' || !this.find(lang).length)) { try { this.mouth(text, text.length * 64 / (C.rate * rate)); await this.t.speak(text, { voice: C.voice, rate: clamp(C.rate * rate, .7, 1.5), language: lang }); return id === this.id; } catch (e) { if (id !== this.id) return false; if (e && e.code === 'not_granted') this.t = null; } }
      const speed = C.rate * rate, own = lang === UI; this.mouth(text, text.length * 66 / speed);
      if (Native.on) { if (!Native.speaks(lang)) await quiet(); else await Promise.race([Native.say(text, lang, clamp(speed, .5, 1.6), own ? Native.pitch(coach, lang) : 1, volume, coach).catch(() => { }), sleep(3500 + text.length * 140 / rate)]); return id === this.id; }
      const vs = this.find(lang); if (!window.speechSynthesis || !vs.length) { await quiet(); return id === this.id; }
      await new Promise(ok => { const u = new SpeechSynthesisUtterance(text), cast = this.casts[lang] || (this.casts[lang] = castVoices(vs, v => v.name + ' ' + v.lang)); u.voice = cast[coach]; u.lang = u.voice.lang; u.rate = speed; u.pitch = own ? pitchFor(cast, coach, v => v.name + ' ' + v.lang) : 1; u.volume = volume; u.onstart = () => this.mouth(text, text.length * 66 / speed); u.onend = u.onerror = ok; this.u = u; speechSynthesis.speak(u); setTimeout(ok, 3500 + text.length * 140 / rate); }); return id === this.id;
    } finally { if (id === this.id) { this.speaking = false; this.now = null; Music.duck(false); } }
  },
  hush() { if (this.speaking) Native.hush(); this.id++; this.speaking = false; this.now = null; try { this.src && this.src.stop(); } catch { } this.src = null; try { this.t && this.t.stop && this.t.stop(); } catch { } try { window.speechSynthesis && speechSynthesis.cancel(); } catch { } Music.duck(false); },
  // sentences hidden under the shower music, in the coach's own voice, very softly
  whisper(text) { if (this.speaking) return false; const n = Pack.of(S.coach, UI), parts = n && Pack.cut(n, text); if (parts) { this.play(n, parts, this.id, { volume: .13, rate: .94 }).catch(() => { }); return true; } if (Native.on) { Native.say(text, UI, .85, 1, .14, S.coach).catch(() => { }); return true; } const v = this.find(UI); if (!window.speechSynthesis || !v.length) return false; const u = new SpeechSynthesisUtterance(text); u.voice = v[0]; u.lang = v[0].lang; u.volume = .14; u.rate = .85; speechSynthesis.speak(u); return true; }
};
