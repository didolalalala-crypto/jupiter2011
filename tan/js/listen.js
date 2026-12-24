'use strict';
// Following a voice with the microphone, on the device: no words are recognised, recorded or sent anywhere.
// It hears syllables (the beats in how loud the voice is) and walks through a known sentence with them, so any accent and any language works offline.
const Ear = {
  stream: null, an: null, level: 0, job: null, failed: false,
  get on() { return !!this.stream; },
  can: () => !!(navigator.mediaDevices && navigator.mediaDevices.getUserMedia),
  async open() {
    if (this.stream) return true; if (!this.can()) { this.failed = true; return false; } Snd.wake(); const c = Snd.ctx; if (!c) return false;
    // no echo cancelling: it would push the coach's voice into the phone's call volume, and we only listen when the coach is quiet
    Snd.session('play-and-record'); try { this.stream = await navigator.mediaDevices.getUserMedia({ audio: { echoCancellation: false, noiseSuppression: false, autoGainControl: false } }); } catch { Snd.session(); this.failed = true; return false; }
    if (c.state !== 'running') await c.resume().catch(() => { }); const s = this.src = c.createMediaStreamSource(this.stream), hp = c.createBiquadFilter(), lp = c.createBiquadFilter(), an = this.an = c.createAnalyser(); hp.type = 'highpass'; hp.frequency.value = 160; lp.type = 'lowpass'; lp.frequency.value = 2600; an.fftSize = 1024; s.connect(hp).connect(lp).connect(an); this.data = new Float32Array(an.fftSize); this.floor = .004; this.failed = false; return true;
  },
  close() { this.cancel(); if (this.stream) { for (const t of this.stream.getTracks()) t.stop(); Snd.session(); } try { this.src && this.src.disconnect(); } catch { } this.stream = this.an = this.src = null; this.level = 0; },
  cancel() { const j = this.job; this.job = null; j && j('stopped'); },
  loud() { this.an.getFloatTimeDomainData(this.data); let e = 0; for (const x of this.data) e += x * x; return Math.sqrt(e / this.data.length); },
  // walks through the words; onWord(n) says how many are spoken. Ends as 'done', or as 'quiet' when nobody speaks for `quiet` ms or after `max` ms
  follow(words, lang, onWord, { max = 20000, quiet = 9000 } = {}) {
    this.cancel(); if (!this.an) return Promise.resolve('quiet'); const B = Beats(words, lang, this.floor);
    return new Promise(ok => {
      let shown = 0, t0 = performance.now(), prev = t0; const end = r => { clearInterval(tm); if (this.job === end) this.job = null; this.level = 0; this.floor = B.floor; if (r === 'done') onWord(words.length); ok(r); }; this.job = end; onWord(0);
      const tm = setInterval(() => { const t = performance.now(); B.push(this.loud(), Math.min(80, t - prev)); prev = t; this.level = B.level; if (B.lit !== shown) onWord(shown = B.lit); if (B.done) end('done'); else if (B.still > quiet || t - t0 > max) end(B.lit >= words.length * .5 ? 'done' : 'quiet'); }, 20);
    });
  }
};
// how far through the words a voice has come, from its loudness alone. The speed comes from the beats heard so far, a breath snaps to the nearest comma or full stop.
// The numbers were fitted on 306 recordings (four voices, three speeds): half a word off on average, the last word lands as the voice stops.
function Beats(words, lang, floor = .004) {
  const beats = words.map(w => syllables(w, lang)), ends = []; beats.reduce((a, b, i) => ends[i] = a + b, 0); const total = ends[ends.length - 1], stops = ends.filter((e, i) => e < total && /[.,!?;:…]["')]*$/.test(words[i]));
  let env = 0, low = 1, high = 0, up = false, n = 0, voiced = 0, last = -1e9, t = 0, base = 0, from = 0, said = 0;
  return { floor, lit: 0, still: 0, level: 0, done: false, push(x, dt) {
    t += dt; env += (x - env) * (x > env ? .885 : .217); this.floor = x < this.floor ? lerp(this.floor, x, .3) : Math.min(.05, this.floor + dt * (voiced ? .0000012 : .000006)); const gate = Math.max(.007, this.floor * 2.6), talk = env > gate; this.level = clamp((env - gate) / .1);
    if (talk) { if (this.still > 120 && voiced > 200) { const s = stops.filter(e => e > base && Math.abs(e - said) <= 4.5).sort((a, b) => Math.abs(a - said) - Math.abs(b - said))[0]; if (s != null) { base = s; from = voiced; } } voiced += dt; this.still = 0; } else this.still += dt;
    if (!up) { low = Math.min(low, env); if (talk && env > low * 1.186 && env > gate * 1.15) { up = true; high = env; } } else { high = Math.max(high, env); if (env < high * .577) { up = false; low = env; if (t - last > 95) { n++; last = t; } } }
    const speed = clamp((10.65 + n * 1.093) / (1.946 + voiced / 1000), 2, 8); if (voiced > 60) said = Math.max(said, base + (voiced - from) / 1000 * speed);
    while (this.lit < words.length && said >= ends[this.lit] - Math.min(.822, beats[this.lit] * .6)) this.lit++;
    this.done = this.lit >= words.length && this.still > 200 || said >= total * .7 && this.still > 450 || said >= total * .4 && this.still > 1300;
  } };
}
// how many beats a word has; a close guess is enough
function syllables(w, lang) {
  const s = w.toLocaleLowerCase(lang).replace(/[^\p{L}]/gu, ''); if (!s) return 0; if (lang === 'tr') return Math.max(1, (s.match(/[aeıioöuüâîû]/g) || []).length);
  let n = (s.match(/[aeiouyáéíóúàèìòùâêîôûäöüëïœæ]+/g) || []).length; if (lang === 'en') { if (/[^aeiouy]e$/.test(s) && !/[^aeiou]le$/.test(s) && n > 1) n--; if (/[^aeioutd]ed$/.test(s) && n > 1) n--; } if (lang === 'fr' && /[^aeiouéè](e|es|ent)$/.test(s) && n > 1) n--; if ((lang === 'es' || lang === 'it') && /[íìúù][aeo]|[aeo][íìúù]/.test(s)) n++; return Math.max(1, n);
}
// a sentence that starts see-through and fills in word by word
function Sing(text) {
  const words = text.split(/\s+/).filter(Boolean), el = h('span', { class: 'sing' + (text.length > 84 ? ' long' : ''), role: 'text', 'aria-label': text }), spans = words.map(w => h('span', { 'aria-hidden': 'true' }, w)); spans.forEach((s, i) => el.append(s, i < spans.length - 1 ? ' ' : ''));
  return { el, words, set(n) { spans.forEach((s, i) => { s.classList.toggle('said', i < n); s.classList.toggle('now', i === n); }); }, all() { this.set(words.length); el.classList.add('full'); },
    // without a microphone the words fill in at a calm reading pace
    async pace(ok, lang = UI) { this.set(0); await sleep(500); for (let i = 0; i < words.length; i++) { if (!ok()) return false; this.set(i + 1); await sleep(110 + syllables(words[i], lang) * 175); } return ok(); } };
}
