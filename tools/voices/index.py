#!/usr/bin/env python3
"""Join the packs into tan/voice/index.json, and copy each coach's first words into the small packs intro and intro-tr, which travel inside the phone app.
usage: index.py PARTS_DIR tan/voice lines.json [COMMIT]
COMMIT: the pushed commit that holds these MP3s; the phone app fetches them from there, so a later recording never mixes with an older app."""
import glob, json, os, sys
src, out, lines = sys.argv[1:4]; commit = sys.argv[4] if len(sys.argv) > 4 else ''; d = {os.path.basename(f)[:-5]: json.load(open(f)) for f in sorted(glob.glob(src + '/*.json'))}
WHO = {'river': 'nil', 'blaze': 'ates', 'daphne': 'defne', 'marge': 'mujgan', 'chad': 'chad', 'bestie': 'bestie'}; first = json.load(open(lines))['first']
for tail in ('', '-tr'):
    data, at = b'', {}
    for name, c in WHO.items():
        mp3 = open(f'{src}/{name}{tail}.mp3', 'rb').read()
        for t in first[c + tail]: o, l = d[name + tail][t]; at[f'{c}:{t}'] = [len(data), l]; data += mp3[o:o + l]
    open(f'{out}/intro{tail}.mp3', 'wb').write(data); d['intro' + tail] = at; print('intro' + tail, len(at), 'clips', len(data) // 1024, 'KB')
if commit: d['_from'] = {'v': commit[:8], 'url': f'https://raw.githubusercontent.com/didolalalala-crypto/jupiter2011/{commit}/tan/voice/'}
json.dump(d, open(out + '/index.json', 'w'), ensure_ascii=False, separators=(',', ':')); print({k: len(v) for k, v in d.items()})
