'use strict';
// ---- sounds made on the spot: no audio files
const Snd = {
  ctx: null, out: null,
  wake() { try { if (!this.ctx) { const C = window.AudioContext || window.webkitAudioContext; if (!C) return; const c = this.ctx = new C(); this.out = c.createGain(); this.out.gain.value = .9; const k = c.createDynamicsCompressor(); this.out.connect(k).connect(c.destination); const n = c.sampleRate * 2.6, b = c.createBuffer(2, n, c.sampleRate); for (let ch = 0; ch < 2; ch++) { const d = b.getChannelData(ch); for (let i = 0; i < n; i++) d[i] = (Math.random() * 2 - 1) * Math.pow(1 - i / n, 2.6); } this.rev = c.createConvolver(); this.rev.buffer = b; const rg = c.createGain(); rg.gain.value = .5; this.rev.connect(rg).connect(this.out); } if (this.ctx.state === 'suspended') this.ctx.resume().catch(() => { }); } catch { } },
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
addEventListener('pointerdown', () => Snd.wake(), true); addEventListener('keydown', () => Snd.wake(), true);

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

// ---- the coach's voice: Claude's voice on claude.ai, the phone's own voice elsewhere, captions always
// system voices that suit each character, where the device has them
const LIKE = { nil: /samantha|uk english female|sonia|libby|karen|yelda|x-(sfg|iob|efu)/i, ates: /daniel|alex\b|aaron|uk english male|ryan|guy|david|tolga|cem|x-(iom|tpd|iol|ama)/i, defne: /serena|martha|zira|jenny|google us english|filiz|x-(tpf|iog|cfs)/i, mujgan: /moira|tessa|susan|hazel|catherine|emel|x-(tpc|mfm)/i };
const Voice = {
  t: null, speaking: false, id: 0, voices: [],
  init() { const s = window.speechSynthesis; if (s) { const l = () => this.voices = s.getVoices(); l(); s.addEventListener && s.addEventListener('voiceschanged', l); } if (window.claude && claude.use) claude.use('tts').then(t => this.t = t).catch(() => { }); },
  find(lang) { return this.voices.filter(v => v.lang.replace('_', '-').toLowerCase().startsWith(lang)); },
  has(lang = UI) { return !!this.t || Native.speaks(lang) || this.find(lang).length > 0; },
  async speak(text, { coach = S.coach, lang = UI, rate = 1, volume = 1, force = false } = {}) {
    const id = ++this.id, C = COACH[coach]; this.hush(); if (!text) return;
    const quiet = async () => { await sleep(Math.min(9000, 500 + text.length * 55)); };
    if (!S.settings.voice && !force) return quiet();
    this.speaking = true; Music.duck(true);
    try {
      if (this.t && volume === 1) { try { await this.t.speak(text, { voice: C.voice, rate: clamp(C.rate * rate, .7, 1.5), language: lang }); return; } catch (e) { if (id !== this.id) return; if (e && e.code === 'not_granted') this.t = null; } }
      if (Native.on) { if (!Native.speaks(lang)) return await quiet(); await Promise.race([Native.say(text, lang, clamp(C.rate * rate, .5, 1.6), lang === UI ? C.pitch : 1, volume, coach).catch(() => { }), sleep(3500 + text.length * 140 / rate)]); return; }
      const vs = this.find(lang); if (!window.speechSynthesis || !vs.length) return await quiet();
      await new Promise(ok => { const u = new SpeechSynthesisUtterance(text); u.voice = vs.find(v => LIKE[coach].test(v.name)) || vs.find(v => v.default) || vs[0]; u.lang = u.voice.lang; u.rate = C.rate * rate; u.pitch = lang === UI ? C.pitch : 1; u.volume = volume; u.onend = u.onerror = ok; this.u = u; speechSynthesis.speak(u); setTimeout(ok, 3500 + text.length * 140 / rate); });
    } finally { if (id === this.id) { this.speaking = false; Music.duck(false); } }
  },
  hush() { if (this.speaking) Native.hush(); this.speaking = false; try { this.t && this.t.stop && this.t.stop(); } catch { } try { window.speechSynthesis && speechSynthesis.cancel(); } catch { } Music.duck(false); },
  // sentences hidden under the shower music: only a phone voice can speak that softly
  whisper(text) { if (this.speaking) return false; if (Native.on) { Native.say(text, UI, .85, 1, .14, S.coach).catch(() => { }); return true; } const v = this.find(UI); if (!window.speechSynthesis || !v.length || this.speaking) return false; const u = new SpeechSynthesisUtterance(text); u.voice = v[0]; u.lang = v[0].lang; u.volume = .14; u.rate = .85; speechSynthesis.speak(u); return true; }
};
