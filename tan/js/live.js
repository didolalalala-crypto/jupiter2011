'use strict';
// The AI coach says things nobody recorded. With this one optional download each coach says them in their own voice, on the device, in any browser.
// Without it the chat speaks with whatever voices the device has (see castVoices).
const Live = {
  idx: null, state: '', k: 0, w: null, n: 0, jobs: {}, steps: 4,
  // which of the model's voices each coach has, how fast, and how much lower: the same people as in the Turkish recordings
  cast: { nil: [4, .94, 1], ates: [5, 1.08, 1], defne: [3, 1.02, 1], mujgan: [1, 1, .88] },
  get mb() { return Math.round(this.idx.size / 1e6); },
  async init() { if (Native.on || !window.claude || !window.indexedDB || !window.Worker) return; try { const r = await fetch('live/index.json'); if (r.ok) this.idx = await r.json(); } catch { } this.tell(); if (this.idx && S.settings.live) this.start(); },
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
      const one = async () => { for (let j; (j = left.shift());) { const [[name, size], i] = j, key = this.idx.v + '/' + name; let b = await this.kept(key).catch(() => null); if (!b || b.size !== size) { const r = await fetch('live/' + name); if (!r.ok) throw new Error(r.status); const rd = r.body.getReader(), c = []; for (; ;) { const { done, value } = await rd.read(); if (done) break; c.push(value); got[i] += value.length; up(); } b = new Blob(c); if (b.size !== size) throw new Error('short'); await this.kept(key, b).catch(() => { }); } got[i] = size; blobs[i] = b; up(); } }; await Promise.all([one(), one()]);
      this.state = 'waking'; this.tell(); mark('waking'); const all = new Blob(blobs), files = {}; for (const [k, [o, l]] of Object.entries(this.idx.items)) files[k] = await all.slice(o, o + l).arrayBuffer();
      const w = this.w = new Worker('js/live-worker.js', { type: 'module' }); w.onmessage = ({ data: m }) => { const j = this.jobs[m.n]; if (j) { delete this.jobs[m.n]; m.error ? j[1](new Error(m.error)) : j[0](m); } }; w.onerror = e => { e.preventDefault && e.preventDefault(); for (const j of Object.values(this.jobs)) j[1](new Error('worker')); this.jobs = {}; };
      await this.ask({ type: 'load', files }, Object.values(files)); mark(''); this.state = 'ready'; this.tell(); if (asked) toast(_t('Your coaches have their own voices now.'));
    } catch { mark(''); this.w && this.w.terminate(); this.w = null; this.state = 'failed'; S.settings.live = false; Store.save(); this.tell(); }
  },
  ask(m, give = []) { return new Promise((ok, no) => { m.n = ++this.n; this.jobs[m.n] = [ok, no]; this.w.postMessage(m, give); }); },
  split(t) { const out = []; for (const s of t.replace(/[*_#`~]|\p{Extended_Pictographic}|\uFE0F/gu, '').replace(/\s+/g, ' ').trim().split(/(?<=[.!?…])\s+/)) { if (out.length && out[out.length - 1].length < (out.length === 1 ? 12 : 28)) out[out.length - 1] += ' ' + s; else out.push(s); } return out.flatMap(s => s.length > 220 ? s.match(/.{1,200}(?:[,;:]\s|\s|$)/g) || [s] : [s]).map(s => s.trim()).filter(Boolean); },
  // sentence after sentence: the next one is made while this one is heard, and the first is kept short so it comes soon
  async say(text, coach, lang, id) {
    if (this.state === 'waking') for (let i = 0; i < 80 && this.state === 'waking'; i++) await sleep(100); if (this.state !== 'ready') return false; Snd.wake(); const c = Snd.ctx; if (!c) return false; if (c.state !== 'running') { await Promise.race([c.resume().catch(() => { }), sleep(300)]); if (c.state !== 'running') return false; }
    this.w.postMessage({ type: 'drop', before: this.n + 1 }); const [voice, sp, pitch] = this.cast[coach], L = this.split(text); if (!L.length) return true; const make = t => { const j = this.ask({ type: 'say', text: t, lang, voice, speed: sp / pitch, steps: this.steps }); j.catch(() => { }); return j; };
    const an = c.createAnalyser(); an.fftSize = 512; const g = c.createGain(); g.gain.value = 1.15; an.connect(g).connect(c.destination); Voice.speaking = false; let next = make(L[0]);
    for (let i = 0; i < L.length; i++) {
      const r = await next; if (id !== Voice.id) return true; if (!r.wave) return false; const secs = r.wave.length / 44100, pace = r.ms / 1000 / secs; this.steps = clamp(this.steps + (pace > 1.1 ? -1 : pace < .55 ? 1 : 0), 3, 8); next = i + 1 < L.length ? make(L[i + 1]) : null;
      const b = c.createBuffer(1, r.wave.length, 44100); b.copyToChannel(r.wave, 0); Voice.speaking = true; await new Promise(ok => { const s = Voice.src = c.createBufferSource(); s.buffer = b; s.playbackRate.value = pitch; s.connect(an); s.onended = ok; s.start(); Voice.mouth(L[i], secs * 1000 / pitch, an); setTimeout(ok, secs * 1000 / pitch + 900); }); if (id !== Voice.id) return true; Voice.speaking = false; Voice.now = null;
    } return true;
  }
};
