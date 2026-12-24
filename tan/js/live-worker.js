// The voice maker, off the main thread: text in, sound out. Supertonic 3 on ONNX Runtime; see tools/voices/live.py for the files.
import * as ort from '../live/ort.js';
let M = null, line = Promise.resolve(), dropped = 0; const T = (t, d, s) => new ort.Tensor(t, d, s);
onmessage = ({ data: m }) => {
  if (m.type === 'drop') { dropped = m.before; return; }
  line = line.then(() => m.type === 'load' ? load(m.files) : m.n < dropped ? null : make(m)).then(r => postMessage({ n: m.n, ...r }, r && r.wave ? [r.wave.buffer] : [])).catch(e => postMessage({ n: m.n, error: String(e && e.message || e) }));
};
async function load(f) {
  ort.env.wasm.numThreads = 1; ort.env.wasm.wasmBinary = f.ort; const o = { executionProviders: ['wasm'] }, S = {}; for (const k of ['dp', 'te', 've', 'vo']) { S[k] = await ort.InferenceSession.create(new Uint8Array(f[k]), o); f[k] = null; }
  const [N, a, b, , c, d] = [...new BigInt64Array(f.vb, 0, 6)].map(Number); M = { ...S, ix: new Int32Array(f.ix), vb: new Float32Array(f.vb, 48), N, A: a * b, D: c * d }; return { ok: true };
}
async function make({ text, lang, voice, speed, steps }) {
  const t0 = performance.now(), ids = [...`<${lang}>${text.normalize('NFKD')}</${lang}>`].map(c => M.ix[c.codePointAt(0)]).filter(x => x >= 0), n = ids.length, ti = T('int64', BigInt64Array.from(ids, BigInt), [1, n]), tm = T('float32', new Float32Array(n).fill(1), [1, 1, n]), at = M.N * M.A + voice * M.D;
  const ttl = T('float32', M.vb.slice(voice * M.A, (voice + 1) * M.A), [1, 50, 256]), sd = T('float32', M.vb.slice(at, at + M.D), [1, 8, 16]), secs = (await M.dp.run({ text_ids: ti, style_dp: sd, text_mask: tm })).duration.data[0] / speed, emb = (await M.te.run({ text_ids: ti, style_ttl: ttl, text_mask: tm })).text_emb, L = Math.max(1, Math.ceil(secs * 44100 / 3072)), lm = T('float32', new Float32Array(L).fill(1), [1, 1, L]);
  let z = T('float32', Float32Array.from({ length: 144 * L }, () => Math.sqrt(-2 * Math.log(1 - Math.random())) * Math.cos(2 * Math.PI * Math.random())), [1, 144, L]); for (let i = 0; i < steps; i++) z = (await M.ve.run({ noisy_latent: z, text_emb: emb, style_ttl: ttl, latent_mask: lm, text_mask: tm, current_step: T('float32', [i], [1]), total_step: T('float32', [steps], [1]) })).denoised_latent;
  const all = (await M.vo.run({ latent: z })).wav_tts.data, end = Math.min(all.length, Math.floor(secs * 44100)); let a = 0, b = end - 1; while (a < b && Math.abs(all[a]) < .01) a++; while (b > a && Math.abs(all[b]) < .01) b--; const wave = all.slice(Math.max(0, a - 1100), Math.min(end, b + 3600)); let e = 0, c = 0; for (const x of wave) if (Math.abs(x) > .01) { e += x * x; c++; } const g = .115 / Math.sqrt(e / (c || 1)); for (let i = 0; i < wave.length; i++) wave[i] = Math.tanh(wave[i] * g); return { wave, ms: performance.now() - t0 };
}
