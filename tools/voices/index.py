#!/usr/bin/env python3
"""Join the per-voice offsets into tan/voice/index.json.   usage: index.py PARTS_DIR tan/voice"""
import glob, json, os, sys
d = {os.path.basename(f)[:-5]: json.load(open(f)) for f in sorted(glob.glob(sys.argv[1] + '/*.json'))}
json.dump(d, open(sys.argv[2] + '/index.json', 'w'), ensure_ascii=False, separators=(',', ':'))
print({k: len(v) for k, v in d.items()})
