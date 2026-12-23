#!/usr/bin/env python3
"""Joins the src/*.lua parts into one chip script.
   CubeOfKnowledge.lua      readable version
   CubeOfKnowledge.min.lua  no comments, shorter, for pasting on a phone"""
import pathlib, re
root = pathlib.Path(__file__).resolve().parent.parent
src = "\n".join(p.read_text("utf-8").rstrip() for p in sorted((root / "src").glob("*.lua"))) + "\n"
(root / "CubeOfKnowledge.lua").write_text(src, "utf-8")

TOK = re.compile(r'--\[\[.*?\]\]|--[^\n]*|"(?:\\.|[^"\\\n])*"|\'(?:\\.|[^\'\\\n])*\'|[^-"\']+|-', re.S)
out = "".join("" if t.startswith("--") else t for t in TOK.findall(src))
lines = [re.sub(r"[ \t]+$", "", re.sub(r"^[ \t]+", "", l)) for l in out.split("\n")]
(root / "CubeOfKnowledge.min.lua").write_text("\n".join(l for l in lines if l) + "\n", "utf-8")
for n in ("CubeOfKnowledge.lua", "CubeOfKnowledge.min.lua"):
    print(n, (root / n).stat().st_size, "bytes")
