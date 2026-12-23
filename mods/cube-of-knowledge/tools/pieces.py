#!/usr/bin/env python3
"""Cuts the plain (not compressed) mod into pieces that are pasted one after the other into ONE Lua Chip.
   Names are shortened and lines are filled up, so it has fewer lines than the readable script.
   python3 tools/pieces.py [pieces] [characters per line]        (from inside this folder; needs node and luamin)"""
import os, pathlib, re, subprocess, sys
PIECES = int(sys.argv[1]) if len(sys.argv) > 1 else 4
WIDTH = int(sys.argv[2]) if len(sys.argv) > 2 else 90
root = pathlib.Path(__file__).resolve().parent.parent
out = root / "pieces"
out.mkdir(exist_ok=True)
js = ("const l=require(require('path').join(process.env.LUAMIN_DIR||'.','node_modules/luamin'));"
      "process.stdout.write(l.minify(require('fs').readFileSync(0,'utf8')))")
r = subprocess.run(["node", "-e", js], input=(root / "CubeOfKnowledge.lua").read_text(), capture_output=True, text=True, timeout=60)
assert r.returncode == 0 and r.stdout, r.stderr
code = r.stdout.strip()
tokens = re.findall(r'"(?:\\.|[^"\\])*"|\'(?:\\.|[^\'\\])*\'|\[\[.*?\]\]|\s+|[A-Za-z_0-9.]+|.', code, re.S)
assert "".join(tokens) == code
# new lines only where the language allows them: instead of a space, or after , ; { (
lines, line, safe = [], "", []
for t in tokens:
    if t.isspace():
        if len(line) >= WIDTH: lines.append(line); safe.append(False); line = ""
        else: line += " "
        continue
    line += t
    if t in ",;{(" and len(line) >= WIDTH: lines.append(line); safe.append(True); line = ""
lines.append(line); safe.append(False)
head = "CUBE_CFG={DETAIL=1,MAX_BLOCKS=450,MAX_NPCS=14};"
lines.insert(0, head); safe.insert(0, True)
# cut only after , ; { ( so it still works when the phone drops the line break at the end of a piece
cuts, goal = [], len(lines) / PIECES
for k in range(1, PIECES):
    i = round(goal * k)
    while not safe[i - 1]: i += 1
    cuts.append(i)
for f in out.glob("*"): f.unlink()
at = 0
for k, c in enumerate(cuts + [len(lines)]):
    (out / f"piece{k + 1}.txt").write_text("\n".join(lines[at:c]) + "\n")
    print(f"piece{k + 1}.txt", c - at, "lines", (out / f"piece{k + 1}.txt").stat().st_size, "bytes")
    at = c
print("together", len(lines), "lines", sum(len(l) + 1 for l in lines), "bytes")

# the same for the long script, line by line as it is: long_pieces/long1.txt ...
out = root / "long_pieces"
out.mkdir(exist_ok=True)
for f in out.glob("*"): f.unlink()
lines = [head] + (root / "CubeOfKnowledge.min.lua").read_text().rstrip("\n").split("\n")
def whole(text):                                 # does this piece make sense on its own (not cut inside a function)?
    return subprocess.run(["luac5.1", "-p", "-"], input=text, capture_output=True, text=True, cwd="/tmp").returncode == 0
def cut(goal):                                   # the nearest place to line `goal` that is between two functions
    for d in range(len(lines)):
        for c in (goal - d, goal + d):
            if 0 < c < len(lines) and re.match(r"(local )?function ", lines[c]) and whole("\n".join(lines[:c])): return c
at = 0
for k in range(1, PIECES + 1):
    c = len(lines) if k == PIECES else cut(round(len(lines) * k / PIECES))
    if k < PIECES: lines[c - 1] += ";"            # so a lost line break between two pieces does no harm
    (out / f"long{k}.txt").write_text("\n".join(lines[at:c]) + "\n")
    print(f"long{k}.txt", c - at, "lines", (out / f"long{k}.txt").stat().st_size, "bytes")
    at = c
print("together", len(lines), "lines")
(root / "CubeOfKnowledge_ALL.txt").write_text("\n".join(lines) + "\n")        # everything in one file

# a tablet pastes at most 131072 characters at once: two pieces that fit, two_pieces/part1.txt and part2.txt
out = root / "two_pieces"
out.mkdir(exist_ok=True)
for f in out.glob("*"): f.unlink()
total, half, size = sum(len(l) + 1 for l in lines), 0, 0
while size < total / 2: size += len(lines[half]) + 1; half += 1
c = cut(half)
both = "in the SAME chip, part 1 first and part 2 right below it"
parts = [lines[:c] + [f'function OnTick() if not CUBE_HINT then CUBE_HINT = 1 print("PART 2 IS MISSING. Paste both parts {both}") end end;'],      # part 2 replaces this
         [f'if not CUBE_CFG then error("PART 1 IS MISSING. Paste both parts {both}", 0) end'] + lines[c:]]
for k, l in enumerate(parts, 1):
    text = "\n".join(l) + "\n"
    assert whole(text) and len(text) < 131072, f"part {k} is cut in a wrong place or too long for one paste"
    (out / f"part{k}.txt").write_text(text)
    print(f"part{k}.txt", len(l), "lines", len(text), "characters")
