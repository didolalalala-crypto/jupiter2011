#!/usr/bin/env python3
"""Makes the whole mod small enough for a phone. Nothing is left out: the code is shortened (luamin), compressed
   (LZMA) and written as text, together with a small program that unpacks and runs it.
     one_chip/piece1.txt ... piece4.txt   paste one after the other into ONE Lua Chip, no wires
     chips/part1.lua ... and main.lua     one file per chip, joined with wires
   python3 tools/chips.py [characters per part] [pieces]        (from inside this folder; needs node and luamin)"""
import lzma, pathlib, re, subprocess, sys
LIMIT = int(sys.argv[1]) if len(sys.argv) > 1 else 14000
root = pathlib.Path(__file__).resolve().parent.parent
PIECES = int(sys.argv[2]) if len(sys.argv) > 2 else 4
out = root / "chips"
one = root / "one_chip"
one.mkdir(exist_ok=True)
# no quotes, brackets, minus or < >: nothing a script editor could misread
ALPHABET = "".join(chr(c) for c in range(33, 127) if chr(c) not in "\"\\-[]'`<>")
assert len(ALPHABET) == 85

def luamin(src):                                 # LUAMIN_DIR: a folder where "npm install luamin" was run
    js = ("const l=require(require('path').join(process.env.LUAMIN_DIR||'.','node_modules/luamin'));"
          "process.stdout.write(l.minify(require('fs').readFileSync(0,'utf8')))")
    r = subprocess.run(["node", "-e", js], input=src, capture_output=True, text=True, timeout=60)
    assert r.returncode == 0 and r.stdout, r.stderr
    return r.stdout.strip()

names = "inputs,outputs,spawn,world,camera,env,chip,variables,entity,Entity,print,os,CUBE_CFG"
calls = "OnInit,OnTick,OnActivated,OnDeactivated,OnSpawned,OnDestroy"
src = (root / "CubeOfKnowledge.lua").read_text()
code = luamin(f"local {names} = ...\nlocal {calls}\n{src}\nreturn {{{','.join(f'{c}={c}' for c in calls.split(','))}}}")
data = lzma.compress(code.encode(), format=lzma.FORMAT_RAW, filters=[{"id": lzma.FILTER_LZMA1, "preset": 9 | lzma.PRESET_EXTREME,
    "dict_size": 1 << 20, "lc": 3, "lp": 0, "pb": 0, "nice_len": 273, "mf": lzma.MF_BT4, "depth": 1000}])
check = 0
for b in code.encode(): check = (check * 31 + b) % 1000003
data += b"\0" * (-len(data) % 4)
text = ""
for i in range(0, len(data), 4):
    v = int.from_bytes(data[i:i + 4], "big")
    q = ""
    for _ in range(5): q = ALPHABET[v % 85] + q; v //= 85
    text += q
for f in out.glob("part*.lua"): f.unlink()
n = -(-len(text) // (LIMIT - 250))
size = -(-len(text) // n)
for i in range(n):
    t = text[i * size:(i + 1) * size]
    body = "\n".join(t[j:j + 80] for j in range(0, len(t), 80))
    (out / f"part{i + 1}.lua").write_text(
        f"-- CUBE OF KNOWLEDGE, part {i + 1} of {n}: wire the output \"part\" to p{i + 1} of the main chip\n"
        f"local d = [[#{i + 1} \n{body}\n]]\nfunction OnTick() outputs.string.part = d end\n")
socks = sorted(set(re.findall(r"inputs\.(\w+\.\w+)", src))), sorted(set(re.findall(r"outputs\.(\w+\.\w+)", src)))
tmpl = (out / "loader.src.lua").read_text()
tmpl = tmpl.replace("@SOCKETS@", "function CubeSockets()                          -- never called: shows the game which sockets to open\n  return " +
    ", ".join("inputs." + x for x in socks[0]) + "\nend\nfunction CubeOutputs()\n" +
    "\n".join(f"  outputs.{x} = {chr(34) * 2 if x.startswith('string') else 0}" for x in socks[1]) + "\nend")
tmpl = tmpl.replace("@SIZE@", str(len(code))).replace("@SUM@", str(check)).replace("@ALPHABET@", ALPHABET)
# several chips
main = tmpl.replace("@INPUTS@", "\n".join(f"  function() return inputs.string.p{i + 1} end," for i in range(n)))
main = main.replace("@DATA@", "nil").replace("@N@", str(n)).replace("@PIECES@", str(n))
(out / "main.lua").write_text("-- CUBE OF KNOWLEDGE, main chip: wire part 1.." + str(n) + " to p1..p" + str(n) + " and a square block to block\n" + luamin(main) + "\n")
# one chip: the cuts are inside the packed text, where extra line breaks and spaces do no harm
main = tmpl.replace("@INPUTS@", "").replace("@DATA@", '"@@"').replace("@N@", "0").replace("@PIECES@", str(PIECES))
small = luamin(main)
assert small.count('"@@"') == 1
a, b = small.split('"@@"')
lines = [text[j:j + 80] for j in range(0, len(text), 80)]
whole = a + "[[\n" + "\n".join(lines) + "\n]]" + b + "\n"
(one / "all.lua").write_text(whole)
assert len(whole) < 99000, "a Lua Chip reads only the first 100000 characters"
(root / "CubeOfKnowledge_CHIP.txt").write_text(whole)        # the file to paste
for f in one.glob("piece*"): f.unlink()
rows, cut, k = whole.split("\n"), [], 0
goal = len(whole) / PIECES
piece, size_ = [], 0
for row in rows:
    piece.append(row); size_ += len(row) + 1
    if size_ >= goal * (k + 1) and k < PIECES - 1:
        cut.append("\n".join(piece) + "\n"); piece = []; k += 1
cut.append("\n".join(piece))
assert "".join(cut) == whole and len(cut) == PIECES
for q in cut[:-1]: assert q.rstrip("\n").split("\n")[-1] in lines            # every cut is inside the packed text
for i, q in enumerate(cut): (one / f"piece{i + 1}.txt").write_text(q)
print("code", len(src), "-> short", len(code), "-> packed", len(data), "-> text", len(text))
for f in sorted(list(out.glob("*.lua")) + list(one.glob("*"))): print(f.parent.name + "/" + f.name, f.stat().st_size)
