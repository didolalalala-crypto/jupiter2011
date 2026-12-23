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
at = 0
for k in range(1, PIECES + 1):
    c = len(lines) if k == PIECES else round(len(lines) * k / PIECES)
    # cut after ) or } and before a word, so a lost line break does no harm
    while k < PIECES and not (lines[c - 1][-1] in ")}," and re.match(r"[A-Za-z_]", lines[c])): c += 1
    (out / f"long{k}.txt").write_text("\n".join(lines[at:c]) + "\n")
    print(f"long{k}.txt", c - at, "lines", (out / f"long{k}.txt").stat().st_size, "bytes")
    at = c
print("together", len(lines), "lines")
(root / "CubeOfKnowledge_ALL.txt").write_text("\n".join(lines) + "\n")        # everything in one file

# a tablet pastes at most 131072 characters at once: the fewest pieces that fit, two_pieces/part1.txt ...
LIMIT = 126000
out = root / "two_pieces"
out.mkdir(exist_ok=True)
for f in out.glob("*"): f.unlink()
total = sum(len(l) + 1 for l in lines)
count = -(-total // LIMIT)
at = 0
for k in range(1, count + 1):
    c, size = at, 0
    while c < len(lines) and (k == count or size < total / count): size += len(lines[c]) + 1; c += 1
    while k < count and not (lines[c - 1][-1] in ")}" and re.match(r"(local|function) ", lines[c])): c += 1
    text = "\n".join(lines[at:c]) + "\n"
    assert len(text) < 131072, "too long for one paste"
    (out / f"part{k}.txt").write_text(text)
    print(f"part{k}.txt", c - at, "lines", len(text), "characters")
    at = c
