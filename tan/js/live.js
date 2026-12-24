'use strict';
// The AI coach says things nobody recorded. With this one optional download each coach says them in their own voice, on the device, in any browser.
// Without it the chat speaks with whatever voices the device has (see castVoices).
// In the phone app they are part of the app: they wake when a sentence was never recorded, such as a line or a prayer of the person's own, and sleep again after a while.
const Live = {
  idx: null, state: '', k: 0, w: null, n: 0, jobs: {}, steps: 8,
  // which of the model's voices each coach has, how fast, and how much lower: the same people as in the Turkish recordings
  cast: { nil: [4, .94, 1], ates: [5, 1.08, 1], defne: [3, 1.02, 1], mujgan: [0, 1, 1], chad: [6, 1.06, 1], bestie: [1, 1.08, 1] },
  get mb() { return Math.round(this.idx.size / 1e6); },
  async init() { if (!Native.on && !window.claude || !window.indexedDB || !window.Worker || navigator.deviceMemory < 3) return; try { const r = await fetch('live/index.json'); if (r.ok) this.idx = await r.json(); } catch { } this.tell(); if (this.idx && !Native.on && S.settings.live) this.start(); },
  // in the app: ready before it is needed, gone from memory when it has not been for three minutes
  soon() { if (Native.on && this.idx && S.settings.live !== false && this.state !== 'failed') this.start(); },
  rest() { clearTimeout(this.idle); if (Native.on) this.idle = setTimeout(() => { if (Object.keys(this.jobs).length || Voice.speaking) return this.rest(); this.w && this.w.terminate(); this.w = null; this.state = ''; }, 180000); },
  tell() { document.dispatchEvent(new Event('live')); },
  db() { return new Promise((ok, no) => { const r = indexedDB.open('didit-live', 1); r.onupgradeneeded = () => r.result.createObjectStore('p'); r.onsuccess = () => ok(r.result); r.onerror = no; }); },
  async kept(name, put) { const d = await this.db(); return new Promise((ok, no) => { const s = d.transaction('p', put ? 'readwrite' : 'readonly').objectStore('p'), r = put ? s.put(put, name) : s.get(name); r.onsuccess = () => ok(r.result); r.onerror = no; }); },
  async drop() { S.settings.live = false; Store.save(); this.w && this.w.terminate(); this.w = null; this.state = ''; this.tell(); try { indexedDB.deleteDatabase('didit-live'); } catch { } },
  // fetch what is missing, hand it to the worker. A page that died while loading does not try again by itself.
  async start(asked) {
    if (!this.idx || this.state === 'getting' || this.state === 'waking' || this.state === 'ready') return; const mark = v => { try { v ? localStorage.setItem('didit-live', v) : localStorage.removeItem('didit-live'); } catch { } }; let died = false; try { died = localStorage.getItem('didit-live') === 'waking'; } catch { }
    if (died && !asked) { mark(''); S.settings.live = false; Store.save(); this.state = 'full'; return this.tell(); } S.settings.live = true; Store.save(); this.state = 'getting'; this.k = 0; this.tell();
    try {
      const got = this.idx.parts.map(() => 0), blobs = [], left = this.idx.parts.map((p, i) => [p, i]), up = () => { this.k = got.reduce((a, b) => a + b, 0) / this.idx.size; this.tell(); };
      const one = async () => { for (let j; (j = left.shift());) { const [[name, size], i] = j, key = this.idx.v + '/' + name; let b = Native.on ? null : await this.kept(key).catch(() => null); if (!b || b.size !== size) { const r = await fetch('live/' + name); if (!r.ok) throw new Error(r.status); const rd = r.body.getReader(), c = []; for (; ;) { const { done, value } = await rd.read(); if (done) break; c.push(value); got[i] += value.length; up(); } b = new Blob(c); if (b.size !== size) throw new Error('short'); if (!Native.on) await this.kept(key, b).catch(() => { }); } got[i] = size; blobs[i] = b; up(); } }; await Promise.all([one(), one()]);
      this.state = 'waking'; this.tell(); mark('waking'); const all = new Blob(blobs), files = {}; for (const [k, [o, l]] of Object.entries(this.idx.items)) files[k] = await all.slice(o, o + l).arrayBuffer();
      const w = this.w = new Worker('js/live-worker.js', { type: 'module' }); w.onmessage = ({ data: m }) => { const j = this.jobs[m.n]; if (j) { delete this.jobs[m.n]; m.error ? j[1](new Error(m.error)) : j[0](m); } }; w.onerror = e => { e.preventDefault && e.preventDefault(); for (const j of Object.values(this.jobs)) j[1](new Error('worker')); this.jobs = {}; };
      await this.ask({ type: 'load', files }, Object.values(files)); mark(''); this.state = 'ready'; this.tell(); this.rest(); this.learn(); if (asked) toast(_t('Your coaches have their own voices now.'));
    } catch { mark(''); this.w && this.w.terminate(); this.w = null; this.state = 'failed'; if (!Native.on) { S.settings.live = false; Store.save(); } this.tell(); }
  },
  ask(m, give = []) { return new Promise((ok, no) => { m.n = ++this.n; this.jobs[m.n] = [ok, no]; this.w.postMessage(m, give); }); },
  split(t) { const out = []; for (const s of t.replace(/[*_#`~]|\p{Extended_Pictographic}|\uFE0F/gu, '').replace(/\s+/g, ' ').trim().split(/(?<=[.!?…])\s+/)) { if (out.length && out[out.length - 1].length < (out.length === 1 ? 12 : 28)) out[out.length - 1] += ' ' + s; else out.push(s); } return out.flatMap(s => s.length > 220 ? s.match(/.{1,200}(?:[,;:]\s|\s|$)/g) || [s] : [s]).map(s => s.trim()).filter(Boolean); },
  // sentence after sentence: the next one is made while this one is heard, and the first is kept short so it comes soon
  async say(text, coach, lang, id) {
    Voice.speaking = false; this.soon(); for (let i = 0; i < 90 && (this.state === 'waking' || Native.on && this.state === 'getting'); i++) { await sleep(100); if (id !== Voice.id) return true; } this.rest(); if (this.state !== 'ready') return false; Snd.wake(); const c = Snd.ctx; if (!c) return false; if (c.state !== 'running') { await Promise.race([c.resume().catch(() => { }), sleep(300)]); if (c.state !== 'running') return false; }
    this.w.postMessage({ type: 'drop', before: this.n + 1 }); const [voice, sp, pitch] = this.cast[coach], L = this.split(text); if (!L.length) return true; const make = t => { const j = this.ask({ type: 'say', text: t, lang, voice, speed: sp / pitch, steps: this.steps }); j.catch(() => { }); return j; };
    const an = this.ears(c); let next = make(L[0]);
    for (let i = 0; i < L.length; i++) {
      const r = await next; if (id !== Voice.id) return true; if (!r.wave) return false; const secs = r.wave.length / 44100, pace = r.ms / 1000 / secs; this.steps = clamp(this.steps + (pace > 1.1 ? -1 : pace < .55 ? 1 : 0), 7, 10); next = i + 1 < L.length ? make(L[i + 1]) : null;
await this.play(r.wave, L[i], pitch, an); if (id !== Voice.id) return true; Voice.speaking = false; Voice.now = null;
    } return true;
  },
  ears(c) { const an = c.createAnalyser(); an.fftSize = 512; const g = c.createGain(); g.gain.value = 1.15; an.connect(g).connect(c.destination); return an; },
  play(wave, text, pitch, an) { const c = Snd.ctx, b = c.createBuffer(1, wave.length, 44100), ms = wave.length / 44.1 / pitch; b.copyToChannel(wave, 0); Voice.speaking = true; return new Promise(ok => { const s = Voice.src = c.createBufferSource(); s.buffer = b; s.playbackRate.value = pitch; s.connect(an); s.onended = ok; s.start(); Voice.mouth(text, ms, an); setTimeout(ok, ms + 900); }); },
  // The Turkish coaches are the same people live and recorded, so they can say the person's name. Lines with the name are made ahead,
  // in quiet moments while the voices are awake, and kept on the device: later they come at once, without waking anything.
  async learn() {
    if (this.learning || UI !== 'tr' || !P().name) return; this.learning = true; const who = S.coach, [voice, sp, pitch] = this.cast[who], C = COACH[who];
    try {
      for (const t of [C.wake, C.end, C.eve, C.night, Object.values(C.step), C.praise, C.skip, C.brk].flat(9).filter(x => typeof x === 'string' && x.includes('{ad}')).map(named)) {
        const key = `say/${who}/${t}`; if (await this.kept(key).catch(() => 1)) continue; let still = 0; while (this.state === 'ready' && still < 3) { await sleep(500); still = Voice.speaking || Object.keys(this.jobs).length ? 0 : still + 1; } if (this.state !== 'ready' || S.coach !== who) break;
        const r = await this.ask({ type: 'say', text: t, lang: 'tr', voice, speed: sp / pitch, steps: 10 }); if (r.wave) await this.kept(key, Int16Array.from(r.wave, x => Math.max(-1, Math.min(1, x)) * 32767));
      }
    } catch { } this.learning = false;
  },
  async recall(text, coach, id) {
    const v = await this.kept(`say/${coach}/${text}`).catch(() => null); if (!v || id !== Voice.id) return !!v; Snd.wake(); const c = Snd.ctx; if (!c) return false; if (c.state !== 'running') { await Promise.race([c.resume().catch(() => { }), sleep(300)]); if (c.state !== 'running') return false; }
    await this.play(Float32Array.from(v, x => x / 32767), text, this.cast[coach][2], this.ears(c)); return true;
  }
};
