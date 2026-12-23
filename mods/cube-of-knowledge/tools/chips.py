#!/usr/bin/env python3
"""Splits the whole mod into small scripts for several Lua Chips, for phones that can't paste a long one.
   The code is shortened (luamin), compressed and written as text into chips/part1.lua, part2.lua ...
   chips/main.lua puts it back together and runs it. Nothing is left out.
   python3 tools/chips.py [characters per chip]        (from inside this folder; needs node and luamin)"""
import pathlib, re, subprocess, sys, zlib
LIMIT = int(sys.argv[1]) if len(sys.argv) > 1 else 14000
root = pathlib.Path(__file__).resolve().parent.parent
out = root / "chips"
# no quotes, brackets, minus or < >: nothing a script editor could misread
ALPHABET = "".join(chr(c) for c in range(33, 127) if chr(c) not in "\"\\-[]'`<>")
assert len(ALPHABET) == 85

def luamin(src):                                 # LUAMIN_DIR: a folder where "npm install luamin" was run
    js = ("const l=require(require('path').join(process.env.LUAMIN_DIR||'.','node_modules/luamin'));"
          "process.stdout.write(l.minify(require('fs').readFileSync(0,'utf8')))")
    r = subprocess.run(["node", "-e", js], input=src, capture_output=True, text=True, timeout=60)
    assert r.returncode == 0 and r.stdout, r.stderr
    return r.stdout.strip()

names = "inputs,outputs,spawn,world,camera,env,chip,variables,Entity,print,os,CUBE_CFG"
calls = "OnInit,OnTick,OnActivated,OnDeactivated,OnSpawned,OnDestroy"
src = (root / "CubeOfKnowledge.lua").read_text()
code = luamin(f"local {names} = ...\nlocal {calls}\n{src}\nreturn {{{','.join(f'{c}={c}' for c in calls.split(','))}}}")
c = zlib.compressobj(9, zlib.DEFLATED, -15, 9)
data = c.compress(code.encode()) + c.flush()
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
main = (out / "loader.src.lua").read_text()
main = main.replace("@INPUTS@", "\n".join(f"  function() return inputs.string.p{i + 1} end," for i in range(n)))
main = main.replace("@SOCKETS@", "function CubeSockets()                          -- never called: shows the game which sockets to open\n  return " +
    ", ".join("inputs." + x for x in socks[0]) + "\nend\nfunction CubeOutputs()\n" +
    "\n".join(f"  outputs.{x} = {chr(34) * 2 if x.startswith('string') else 0}" for x in socks[1]) + "\nend")
main = main.replace("@N@", str(n)).replace("@SIZE@", str(len(code))).replace("@ALPHABET@", ALPHABET.replace("%", "%"))
head, rest = main.split("local floor, char", 1)
m = re.search(r"local SET = \{[^}]*\}", main).group(0)
small = luamin(main)
(out / "main.lua").write_text("-- CUBE OF KNOWLEDGE, main chip: wire part 1.." + str(n) + " to p1..p" + str(n) + " and a square block to block\n" + small + "\n")
print("code", len(src), "-> short", len(code), "-> packed", len(data), "-> text", len(text))
for f in sorted(out.glob("*.lua")): print(f.name, f.stat().st_size)
