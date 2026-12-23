#!/usr/bin/env python3
"""Evolves the starting brain and writes it to src/25_brain.lua.
   Stage 1 lets individuals compete, stage 2 whole societies.
   python3 tools/train.py [stage 1 generations] [stage 2 generations]     (from inside this folder, takes several minutes)"""
import re, subprocess, sys, tempfile, pathlib
GEN = int(sys.argv[1]) if len(sys.argv) > 1 else 6
TEAM = int(sys.argv[2]) if len(sys.argv) > 2 else 22
PROCS, STD = 4, 0.45 * 0.577
FEATS = "bias hunger tired threat hurt lonely lwood lstone lfood lore lfiber tool home war curious project".split()
src = pathlib.Path("src/30_mind.lua").read_text("utf-8")
block = src[src.index("local INSTINCT = {"):]
block = block[:block.index("\n}\n")]
brain = {}
for a, body in re.findall(r"(\w+) = \{([^{}]*)\}", block):          # start from the hand-written instinct
    w = dict.fromkeys(FEATS, 0.0)
    w.update({k: float(v) for k, v in re.findall(r"(\w+) = (-?[\d.]+)", body)})
    brain[a] = [w[f] for f in FEATS]
assert len(brain) == 18
tmp = pathlib.Path(tempfile.mkdtemp())
total = 0
def generation(tool, first, worlds):
    f = tmp / "brain"
    f.write_text("".join(a + " " + " ".join("%.5f" % x for x in w) + "\n" for a, w in brain.items()))
    ps = [subprocess.Popen(["luajit", tool, str(first + p * worlds + 1), str(first + (p + 1) * worlds), str(f)],
                           stdout=subprocess.PIPE, text=True) for p in range(PROCS)]
    grad, n, fit = {a: [0.0] * 16 for a in brain}, 0, 0
    for p in ps:
        out = p.communicate()[0]
        assert p.returncode == 0
        for l in out.splitlines():
            r = l.split()
            if r[0] == "n": n += int(r[1]); fit += float(r[2]) / PROCS
            else:
                for i, x in enumerate(r[1:]): grad[r[0]][i] += float(x)
    return grad, n, fit
for g in range(1, GEN + 1):
    grad, n, fit = generation("tools/train.lua", g * 1000, 30)
    for a in brain: brain[a] = [w + 0.9 * d / n / STD for w, d in zip(brain[a], grad[a])]
    total += n
    print("individuals %d: %d minds, score %.3f" % (g, n, fit), flush=True)
for g in range(1, TEAM + 1):
    grad, n, fit = generation("tools/train_team.lua", 100000 + g * 1000, 15)
    for a in brain: brain[a] = [w + 0.22 * d / n for w, d in zip(brain[a], grad[a])]
    total += n * 16
    print("societies %d: %d world pairs, score %.3f" % (g, n, fit), flush=True)
lua = "-- made by tools/train.py: %d + %d generations, about %d minds. Do not edit by hand.\nlocal BRAIN = {\n" % (GEN, TEAM, total)
lua += "".join("  %s = {%s},\n" % (a, ", ".join("%.2f" % x for x in w)) for a, w in brain.items()) + "}\n"
pathlib.Path("src/25_brain.lua").write_text(lua, "utf-8")
