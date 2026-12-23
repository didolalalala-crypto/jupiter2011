#!/usr/bin/env python3
"""Record the coaches: every line of lines.json becomes an MP3 clip, packed into tan/voice/<name>.mp3 with byte offsets in <name>.json.

usage: make.py lines.json MODEL_DIR OUT_DIR [pack ...]      (then index.py joins the offsets into one file)
Set OLD=dir with earlier <name>.mp3 and <name>.json to keep the clips whose words did not change.
MODEL_DIR holds kokoro-v1.0.onnx and voices-v1.0.bin from the kokoro-onnx releases (Kokoro 82M, Apache 2.0).
Needs: pip install kokoro-onnx misaki num2words addict regex spacy and spaCy's en_core_web_sm; ffmpeg.
"""
import json, os, subprocess, sys
import numpy as np, onnxruntime as ort
from kokoro_onnx import Kokoro

# voice, speed, pitch (below 1 also darkens the voice), language
CAST = {
    'river': ('af_heart', .88, 1, 'en-us'),       # warm, unhurried
    'blaze': ('am_puck', .92, 1, 'en-us'),        # lively, male; this voice is quick by nature
    'daphne': ('bf_emma', 1.0, 1, 'en-gb'),       # crisp, British
    'marge': ('af_bella', 1.0, .88, 'en-us'),     # lower and older
    'lesson-es': ('ef_dora', .9, 1, 'es'), 'lesson-it': ('if_sara', .9, 1, 'it'), 'lesson-fr': ('ff_siwis', .9, 1, 'fr-fr'),
}
lines, model, out = json.load(open(sys.argv[1])), sys.argv[2].rstrip('/') + '/', sys.argv[3]
os.makedirs(out, exist_ok=True)
opt = ort.SessionOptions(); opt.intra_op_num_threads = int(os.environ.get('THREADS', 1))
kokoro = Kokoro.from_session(ort.InferenceSession(model + 'kokoro-v1.0.onnx', opt, providers=['CPUExecutionProvider']), model + 'voices-v1.0.bin')

def speaker(lang):                                # text → phonemes; English through misaki, which knows contractions and stress
    if not lang.startswith('en'): return lambda t: kokoro.tokenizer.phonemize(t, lang)
    from misaki import en, espeak
    g = en.G2P(trf=False, british=lang == 'en-gb', fallback=espeak.EspeakFallback(british=lang == 'en-gb'))
    def f(t):
        p, words = g(t); assert p and '❓' not in p, 'no pronunciation: ' + t; return p
    return f

def clip(say, text, voice, speed, pitch):
    x, sr = kokoro.create(say(text), voice=voice, speed=speed, is_phonemes=True); x = np.asarray(x, dtype=np.float32)
    n = sr // 100; e = np.sqrt(np.convolve(x ** 2, np.ones(n) / n, 'same')); on = np.where(e > .008)[0]
    x = x[max(0, on[0] - sr // 40): on[-1] + sr // 12]                          # no dead air at either end
    loud = np.sqrt((x[np.abs(x) > .01] ** 2).mean()); x = x * (.115 / loud); peak = np.abs(x).max(); x = np.tanh(x * 1.0) if peak > .95 else x
    f = ['-af', f'asetrate={int(sr * pitch)},atempo={1 / pitch:.4f},aresample={sr}'] if pitch != 1 else []
    p = subprocess.run(['ffmpeg', '-v', 'error', '-f', 'f32le', '-ar', str(sr), '-ac', '1', '-i', '-', *f, '-c:a', 'libmp3lame', '-b:a', '32k', '-ar', '24000', '-write_xing', '0', '-id3v2_version', '0', '-f', 'mp3', '-'], input=x.astype(np.float32).tobytes(), capture_output=True, check=True)
    return p.stdout, len(x) / sr

for name in sys.argv[4:] or list(lines):
    voice, speed, pitch, lang = CAST[name]; say = speaker(lang)
    data, index, secs = b'', {}, 0; old = os.environ.get('OLD'); had = json.load(open(f'{old}/{name}.json')) if old else {}; was = open(f'{old}/{name}.mp3', 'rb').read() if old else b''
    todo = [(t, t, speed) for t in lines[name]] + ([(t + '~', t, .66) for t in lines[name]] if name.startswith('lesson') else [])
    for i, (key, text, v) in enumerate(todo):
        mp3, s = (was[had[key][0]:sum(had[key])], had[key][1] / 4000) if key in had else clip(say, text, voice, v, pitch); index[key] = [len(data), len(mp3)]; data += mp3; secs += s
        if i % 40 == 0: print(name, i, '/', len(todo), flush=True)
    open(f'{out}/{name}.mp3', 'wb').write(data); json.dump(index, open(f'{out}/{name}.json', 'w'), ensure_ascii=False)
    print(name, 'done', len(index), 'clips', round(secs), 's', len(data) // 1024, 'KB', flush=True)
