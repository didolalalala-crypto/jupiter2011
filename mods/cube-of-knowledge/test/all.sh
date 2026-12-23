#!/bin/sh
# Runs all test sections in parallel (from inside this folder): the readable script, then the very file that goes into the chip.
T=$(mktemp -d)
for lua in luajit lua5.1 lua5.4; do
  command -v $lua > /dev/null || continue
  for part in 1,3,4,6 2 7 8 9 10 11,12 13 14; do echo "$lua test/run.lua CubeOfKnowledge.lua $part > $T/$lua-$part 2>&1"; done
  echo "$lua test/run.lua CubeOfKnowledge_CHIP.txt 11 > $T/$lua-chip 2>&1"
  for seed in 1 2 3; do echo "$lua test/chip.lua $seed > $T/$lua-chip$seed 2>&1"; done
done | xargs -P "$(nproc)" -I{} sh -c "{}"
sh test/globals.sh > "$T/globals"
grep -h "FAIL\|stack traceback\|: attempt" "$T"/* && echo "SOMETHING FAILED" && exit 1
echo "$(cat "$T"/* | grep -c '  pass  ') checks passed"
