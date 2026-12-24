#!/usr/bin/env python3
"""Record the coaches: every line of lines.json becomes an MP3 clip, packed into tan/voice/<name>.mp3 with byte offsets in <name>.json.

usage: make.py lines.json MODEL_DIR OUT_DIR [pack ...]      (then index.py joins the offsets into one file)
Set OLD=dir with earlier <name>.mp3 and <name>.json to keep the clips whose words did not change.
MODEL_DIR holds kokoro-v1.0.onnx and voices-v1.0.bin from the kokoro-onnx releases (Kokoro 82M, Apache 2.0) and, for Turkish and German, a folder
supertonic with the files of sherpa-onnx-supertonic-3-tts-int8 (Supertonic 3 by Supertone, OpenRAIL-M: say that the voices are machine made).
Needs: pip install sherpa-onnx for Supertonic; pip install kokoro-onnx misaki num2words addict regex spacy and spaCy's en_core_web_sm; ffmpeg.
"""
import json, os, subprocess, sys
import numpy as np, onnxruntime as ort
from kokoro_onnx import Kokoro

# voice, speed, pitch (below 1 also darkens the voice), language
CAST = {
    'river': ('af_heart', .92, 1, 'en-us'),       # warm, unhurried
    'blaze': ('am_puck', 1.0, 1, 'en-us'),        # lively, male
    'daphne': ('bf_emma', 1.0, 1, 'en-gb'),       # crisp, British
    'marge': ('af_kore', 1.0, 1, 'en-us'),        # low and sure by nature: lowering a higher voice cost a quarter of its quality
    'chad': ('am_michael', 1.0, 1, 'en-us'),      # deep and friendly
    'bestie': ('af_jessica', 1.04, 1, 'en-us'),   # bright, young; af_nova came too close to River
    'river-tr': (4, .94, 1, 'tr'),                # F5, gentle and soothing
    'blaze-tr': (5, 1.08, 1, 'tr'),               # M1, lively
    'daphne-tr': (3, 1.02, 1, 'tr'),              # F4, crisp and sure
    'marge-tr': (0, 1.0, 1, 'tr'),                # F1, calm and a little low
    'chad-tr': (6, 1.06, 1, 'tr'),                # M2, deep
    'bestie-tr': (1, 1.08, 1, 'tr'),              # F2, bright and playful
    'lesson-de': (3, .9, 1, 'de'), 'lesson-tr': (3, .9, 1, 'tr'), 'lesson-en': ('bf_emma', .9, 1, 'en-gb'),
    'lesson-es': ('ef_dora', .9, 1, 'es'), 'lesson-it': ('if_sara', .9, 1, 'it'), 'lesson-fr': ('ff_siwis', .9, 1, 'fr-fr'),
}
lines, model, out = json.load(open(sys.argv[1])), sys.argv[2].rstrip('/') + '/', sys.argv[3]
os.makedirs(out, exist_ok=True)
names = sys.argv[4:] or [n for n in lines if n.rstrip('+') in CAST]; threads = int(os.environ.get('THREADS', 1)); kokoro = tonic = None
if any(isinstance(CAST[n.rstrip('+')][0], str) for n in names):
    opt = ort.SessionOptions(); opt.intra_op_num_threads = threads
    kokoro = Kokoro.from_session(ort.InferenceSession(model + 'kokoro-v1.0.onnx', opt, providers=['CPUExecutionProvider']), model + 'voices-v1.0.bin')
if any(isinstance(CAST[n.rstrip('+')][0], int) for n in names):
    import sherpa_onnx as so; m = model + 'supertonic/'
    tonic = so.OfflineTts(so.OfflineTtsConfig(model=so.OfflineTtsModelConfig(num_threads=threads, supertonic=so.OfflineTtsSupertonicModelConfig(duration_predictor=m + 'duration_predictor.int8.onnx', text_encoder=m + 'text_encoder.int8.onnx', vector_estimator=m + 'vector_estimator.int8.onnx', vocoder=m + 'vocoder.int8.onnx', tts_json=m + 'tts.json', unicode_indexer=m + 'unicode_indexer.bin', voice_style=m + 'voice.bin'))))

def speaker(lang):                                # text → phonemes; English through misaki, which knows contractions and stress
    if tonic and lang in ('tr', 'de'): return lambda t: t
    if not lang.startswith('en'): return lambda t: kokoro.tokenizer.phonemize(t, lang)
    from misaki import en, espeak
    g = en.G2P(trf=False, british=lang == 'en-gb', fallback=espeak.EspeakFallback(british=lang == 'en-gb'))
    def f(t):
        p, words = g(t); assert p and '❓' not in p, 'no pronunciation: ' + t; return p
    return f

def create(text, voice, speed, lang):
    if isinstance(voice, str): return kokoro.create(text, voice=voice, speed=speed, is_phonemes=True)
    g = so.GenerationConfig(); g.sid = voice; g.speed = speed; g.num_steps = 10; g.extra = {'lang': lang}; r = tonic.generate(text, g); return r.samples, r.sample_rate

# at 48k a speech quality meter finds no difference from the raw voice; at 32k everything above 8 kHz was gone, like on a telephone
RATE = os.environ.get('RATE', '48k'), '24000'
def clip(say, text, voice, speed, pitch, lang):
    x, sr = create(say(text), voice, speed, lang); x = np.asarray(x, dtype=np.float32)
    n = sr // 100; e = np.sqrt(np.convolve(x ** 2, np.ones(n) / n, 'same')); on = np.where(e > .008)[0]
    x = x[max(0, on[0] - sr // 40): on[-1] + sr // 12]                          # no dead air at either end
    loud = np.sqrt((x[np.abs(x) > .01] ** 2).mean()); x = x * min(.115 / loud, .93 / np.abs(x).max())         # even loudness, never clipped
    f = ['-af', f'asetrate={int(sr * pitch)},atempo={1 / pitch:.4f},aresample={sr}'] if pitch != 1 else []
    p = subprocess.run(['ffmpeg', '-v', 'error', '-f', 'f32le', '-ar', str(sr), '-ac', '1', '-i', '-', *f, '-c:a', 'libmp3lame', '-b:a', RATE[0], '-ar', RATE[1], '-write_xing', '0', '-id3v2_version', '0', '-f', 'mp3', '-'], input=x.astype(np.float32).tobytes(), capture_output=True, check=True)
    return p.stdout, len(x) / sr

for name in names:
    voice, speed, pitch, lang = CAST[name.rstrip('+')]; say = speaker(lang)
    data, index, secs = b'', {}, 0; old = os.environ.get('OLD'); had = json.load(open(f'{old}/{name}.json')) if old else {}; was = open(f'{old}/{name}.mp3', 'rb').read() if old else b''
    todo = [(t, t, speed) for t in lines[name]] + ([(t + '~', t, .66) for t in lines[name]] if name.startswith('lesson') else [])
    for i, (key, text, v) in enumerate(todo):
        mp3, s = (was[had[key][0]:sum(had[key])], had[key][1] / (int(RATE[0][:-1]) * 125)) if key in had else clip(say, text, voice, v, pitch, lang); index[key] = [len(data), len(mp3)]; data += mp3; secs += s
        if i % 40 == 0: print(name, i, '/', len(todo), flush=True)
    open(f'{out}/{name}.mp3', 'wb').write(data); json.dump(index, open(f'{out}/{name}.json', 'w'), ensure_ascii=False)
    print(name, 'done', len(index), 'clips', round(secs), 's', len(data) // 1024, 'KB', flush=True)
