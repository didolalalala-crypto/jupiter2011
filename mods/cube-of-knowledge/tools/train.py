#!/usr/bin/env python3
"""Başlangıç beynini evrimleştirip src/25_brain.lua dosyasına yazar.
   1. aşama bireyleri, 2. aşama toplumları yarıştırır.
   python3 tools/train.py [1. aşama nesil] [2. aşama nesil]     (klasörün içinden, birkaç dakika sürer)"""
import re, subprocess, sys, tempfile, pathlib
GEN = int(sys.argv[1]) if len(sys.argv) > 1 else 6
TEAM = int(sys.argv[2]) if len(sys.argv) > 2 else 16
PROCS, STD = 4, 0.45 * 0.577
FEATS = "bias hunger tired threat hurt lonely lwood lstone lfood lore lfiber tool home war curious project".split()
src = pathlib.Path("src/30_mind.lua").read_text("utf-8")
block = src[src.index("local INSTINCT = {"):]
block = block[:block.index("\n}\n")]
brain = {}
for a, body in re.findall(r"(\w+) = \{([^{}]*)\}", block):          # elle yazılmış içgüdüden başla
    w = dict.fromkeys(FEATS, 0.0)
    w.update({k: float(v) for k, v in re.findall(r"(\w+) = (-?[\d.]+)", body)})
    brain[a] = [w[f] for f in FEATS]
assert len(brain) == 18
tmp = pathlib.Path(tempfile.mkdtemp())
total = 0
def nesil(tool, first, worlds):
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
    grad, n, fit = nesil("tools/train.lua", g * 1000, 30)
    for a in brain: brain[a] = [w + 0.9 * d / n / STD for w, d in zip(brain[a], grad[a])]
    total += n
    print("birey %d: %d zihin, başarı %.3f" % (g, n, fit), flush=True)
for g in range(1, TEAM + 1):
    grad, n, fit = nesil("tools/train_team.lua", 100000 + g * 1000, 15)
    for a in brain: brain[a] = [w + 0.22 * d / n for w, d in zip(brain[a], grad[a])]
    total += n * 16
    print("toplum %d: %d çift dünya, başarı %.3f" % (g, n, fit), flush=True)
lua = "-- tools/train.py ile üretildi: %d + %d nesil, yaklaşık %d zihin. Elle değiştirme.\nlocal BRAIN = {\n" % (GEN, TEAM, total)
lua += "".join("  %s = {%s},\n" % (a, ", ".join("%.2f" % x for x in w)) for a, w in brain.items()) + "}\n"
pathlib.Path("src/25_brain.lua").write_text(lua, "utf-8")
