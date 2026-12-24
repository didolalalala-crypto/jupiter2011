#!/usr/bin/env python3
"""Pack the voices that speak live in the AI chat: tan/live/ (about 160 MB, not kept in git; the page works without it).

usage: live.py SUPERTONIC_DIR ORT_DIST_DIR tan/live
SUPERTONIC_DIR: the files of sherpa-onnx-supertonic-3-tts-int8 (Supertonic 3 by Supertone, OpenRAIL-M).  ORT_DIST_DIR: node_modules/onnxruntime-web/dist (MIT).
"""
import json, os, shutil, sys
model, dist, out = sys.argv[1:4]; os.makedirs(out, exist_ok=True)
items = {'ort': dist + '/ort-wasm-simd-threaded.wasm', 'dp': model + '/duration_predictor.int8.onnx', 'te': model + '/text_encoder.int8.onnx', 've': model + '/vector_estimator.int8.onnx', 'vo': model + '/vocoder.int8.onnx', 'ix': model + '/unicode_indexer.bin', 'vb': model + '/voice.bin'}
data, at = b'', {}
for k, f in items.items(): b = open(f, 'rb').read(); at[k] = [len(data), len(b)]; data += b + b'\0' * (-len(b) % 16)
STEP = 30 * 2 ** 20; parts = []                    # claude.ai takes files up to 32 MB
for i in range(0, len(data), STEP): n = f'{i // STEP}.wasm'; open(f'{out}/{n}', 'wb').write(data[i:i + STEP]); parts.append([n, len(data[i:i + STEP])])
shutil.copy(dist + '/ort.wasm.bundle.min.mjs', out + '/ort.js')
json.dump({'v': 1, 'size': len(data), 'parts': parts, 'items': at}, open(out + '/index.json', 'w'))
open(out + '/NOTICE.txt', 'w').write('Voices: Supertonic 3 by Supertone Inc., OpenRAIL-M, https://huggingface.co/Supertone/supertonic-3/blob/main/LICENSE\nIts use restrictions pass on to everyone who receives these files; among them: do not impersonate anyone without consent, and say that the speech is machine made.\nRuntime: ONNX Runtime Web, MIT, https://github.com/microsoft/onnxruntime\n')
print(parts, at)
