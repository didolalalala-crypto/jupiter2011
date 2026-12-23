#!/bin/sh
# Finds misspelled or out-of-order names: the compiled script may only use these globals.
command -v luac5.1 > /dev/null || exit 0
OK="ipairs pairs math type table outputs inputs pcall tostring os tonumber error next OnTick OnSpawned OnInit OnDestroy OnDeactivated OnActivated world variables spawn print env CUBE_CFG chip camera entity Entity CUBE_TEST"
bad=$(luac5.1 -l -p CubeOfKnowledge.lua | grep -E "(GET|SET)GLOBAL" | awk '{print $NF}' | sort -u | while read -r g; do case " $OK " in *" $g "*) ;; *) echo "$g" ;; esac; done)
[ -z "$bad" ] && echo "  pass  no unknown names" || { echo "  FAIL  unknown names: $bad"; exit 1; }
