#!/usr/bin/env python3
"""Makes CubeOfKnowledge_CHIP.txt, the file that is pasted into the Lua Chip.
   A chip reads only the first 100000 characters (a line end counts as two), so names are shortened and lines are filled up. It stays plain Lua:
   nothing is packed, because packed text freezes the game when the chip is saved.
   LUAMIN_DIR=<folder where "npm install luamin" was run> python3 tools/chip.py      (after tools/build.py)"""
import collections, itertools, pathlib, re, string, subprocess
LIMIT, WIDTH = 98000, 120        # in the game 99800 characters with their line ends still ran and 100270 did not; stay well below
root = pathlib.Path(__file__).resolve().parent.parent
src = (root / "CubeOfKnowledge.lua").read_text()
src = re.sub(r"\ntry\(function\(\) CUBE_TEST.*", "\n", src)          # only for the test scene

# Shorter names for the fields of the script's own tables. A field keeps its name if the game or Lua knows it, if the
# same word is also used as text (it may be looked up by that text), or if it is never read by name (it may be shown).
OWN = set("""inputs outputs num string entity array_entity int vec color npcs start speed chat event status debug population iq speed_now
 find gsub gmatch match format lower upper sub rep byte char""".split())
LIBS = ("math", "string", "table", "os")
TOK = re.compile(r'--\[\[.*?\]\]|--[^\n]*|"(?:\\.|[^"\\\n])*"|\'(?:\\.|[^\'\\\n])*\'|[A-Za-z_]\w*|\d[\w.]*|\.\.\.?|==|\s+|.', re.S)
toks = [t for t in TOK.findall(src) if not t.startswith("--")]
real = [i for i, t in enumerate(toks) if not t.isspace()]
at = lambda k: toks[real[k]] if 0 <= k < len(real) else ""
name = re.compile(r"[A-Za-z_]\w*$")
texts = {t[1:-1] for t in toks if t[0] in "\"'"}
texts |= {w for t in texts if "|" in t for w in re.findall(r"[A-Za-z]+", t)}        # lists of words
shown = {at(k) for k in range(2, len(real)) if at(k - 1) == "." and at(k - 2) in ("MAKE", "ANIM")}       # looked up and shown by name

# the big tables of the script are only ever used as W.name, so each of them can have its own short names
MODS = set("A P U D S W M T B F C TL NL FX CR BL Q H VH".split())
space, read, stack = {}, set(), []               # position -> the table a field belongs to ("" = any other table)
for k in range(1, len(real) - 1):
    a, t, b = at(k - 1), at(k), at(k + 1)
    if t == "{": stack.append(at(k - 2) if a == "=" and at(k - 2) in MODS and at(k - 3) != "." else "")
    elif t == "(": stack.append(None)
    elif t in ")}": stack.pop()
    elif name.match(t):
        if a in (".", ":"):
            if at(k - 2) in LIBS: continue
            space[real[k]] = at(k - 2) if at(k - 2) in MODS and at(k - 3) != "." else ""
            read.add((space[real[k]], t))
        elif a in ("{", ",", ";") and b == "=" and stack and stack[-1] is not None: space[real[k]] = stack[-1]
count = collections.Counter((m, toks[i]) for i, m in space.items())
new = {}
for m in sorted({m for m, _ in count}):
    here = [n for q, n in count if q == m]
    keep = {n for n in here if m == "" and (len(n) == 1 or n in OWN or n in texts or n in shown or ("", n) not in read)}
    fresh = (n for n in itertools.chain(string.ascii_letters + "_", map("".join, itertools.product(string.ascii_letters, string.ascii_letters + string.digits)))
             if n not in keep and n not in ("do", "if", "in", "or"))
    for n in sorted(here, key=lambda n: (-count[m, n], n)):
        if n not in keep: new[m, n] = next(fresh)
for i, m in space.items(): toks[i] = new.get((m, toks[i]), toks[i])
src = "local ipairs, pairs, type, tostring = ipairs, pairs, type, tostring\n" + "".join(toks)

def node(what, text):
    r = subprocess.run(["node"] + what, input=text, capture_output=True, text=True, timeout=60)
    assert r.returncode == 0 and r.stdout, r.stderr
    return r.stdout
text = node(["-e", "const l=require(require('path').join(process.env.LUAMIN_DIR||'.','node_modules/luamin'));"
             "process.stdout.write(l.minify(require('fs').readFileSync(0,'utf8')))"], src)
old = None
while text != old: old, text = text, node([str(root / "tools/merge.js")], text)          # until nothing is left to merge
text = node([str(root / "tools/names.js")], text).strip()

tokens = re.findall(r'"(?:\\.|[^"\\])*"|\'(?:\\.|[^\'\\])*\'|\s+|[A-Za-z_]\w*|\d[\w.]*|\.+|.', text, re.S)
assert "".join(tokens) == text
def short(t):                                    # 0.60 -> .6
    if re.fullmatch(r"\d+\.\d+", t):
        t = t.rstrip("0").rstrip(".")
        if t.startswith("0."): t = t[1:]
    return t
lines, line = [], ""
for t in tokens:
    if t.isspace():
        if len(line) >= WIDTH: lines.append(line); line = ""
        else: line += " "
        continue
    s = short(t)
    if s.startswith(".") and line[-1:] == "." and t[0] == "0": s = "0" + s        # a..0.5 must not become a...5
    line += s
    if t in ",;{(" and len(line) >= WIDTH: lines.append(line); line = ""
lines.append(line)
code = "\n".join(lines) + "\n--END\n"               # the last line shows the player that nothing was cut off
print(len(new), "fields renamed,", len(code), "characters,", len(lines), "lines, limit", LIMIT)
assert len(code) + len(lines) <= LIMIT, "too long for a chip"
(root / "CubeOfKnowledge_CHIP.txt").write_text(code)
