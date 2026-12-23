#!/bin/sh
# Runs all test sections in parallel (from inside this folder).
T=$(mktemp -d)
for lua in luajit lua5.1 lua5.4; do
  command -v $lua > /dev/null || continue
  f=CubeOfKnowledge.min.lua
  [ $lua = luajit ] && f=CubeOfKnowledge.lua
  for part in 1,3,4 2 5,6 7 8 9 10 11,12 13; do echo "$lua test/run.lua $f $part > $T/$lua-$part 2>&1"; done
done | xargs -P "$(nproc)" -I{} sh -c "{}"
sh test/globals.sh > "$T/globals"
grep -h "FAIL\|stack traceback\|: attempt" "$T"/* && echo "SOMETHING FAILED" && exit 1
echo "$(cat "$T"/* | grep -c '  pass  ') checks passed"
