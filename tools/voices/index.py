#!/usr/bin/env python3
"""Join the packs into tan/voice/index.json, and copy the first questions (ask), each coach's first words (intro) and moves they only show in place of others (swap) into small packs, which travel inside the phone app.
usage: index.py PARTS_DIR tan/voice lines.json [COMMIT]
COMMIT: the pushed commit that holds these MP3s; the phone app fetches them from there, so a later recording never mixes with an older app."""
import glob, json, os, sys
src, out, lines = sys.argv[1:4]; commit = sys.argv[4] if len(sys.argv) > 4 else ''; d = {os.path.basename(f)[:-5]: json.load(open(f)) for f in sorted(glob.glob(src + '/*.json'))}
WHO = {'river': 'nil', 'blaze': 'ates', 'daphne': 'defne', 'marge': 'mujgan', 'chad': 'chad', 'bestie': 'bestie'}; L = json.load(open(lines)); extra = {n: d.pop(n) for n in list(d) if n.endswith('+')}          # 'river+' holds lines that only the small packs need
for tail in ('', '-tr'):
    for small, what in (('intro', L['first']), ('ask', L['ask']), ('swap', L['swap'])):
        data, at = b'', {}
        for name, c in WHO.items():
            for t in what[c + tail]:
                n = next(n for n in (name + tail, name + tail + '+', name + tail + '++') if t in (d.get(n) or extra.get(n) or {})); o, l = (d.get(n) or extra[n])[t]; at[f'{c}:{t}'] = [len(data), l]
                with open(f'{src}/{n}.mp3', 'rb') as f: f.seek(o); data += f.read(l)
        open(f'{out}/{small}{tail}.mp3', 'wb').write(data); d[small + tail] = at; print(small + tail, len(at), 'clips', len(data) // 1024, 'KB')
if commit: d['_from'] = {'v': commit[:8], 'url': f'https://raw.githubusercontent.com/didolalalala-crypto/jupiter2011/{commit}/tan/voice/'}
json.dump(d, open(out + '/index.json', 'w'), ensure_ascii=False, separators=(',', ':')); print({k: len(v) for k, v in d.items()})
