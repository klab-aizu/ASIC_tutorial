#!/bin/bash
# Load the practice file with mistakes. Add "gui" to look at the schematic.
: "${TUT_ROOT:?Run: source scripts/setup/env.sh}"
mkdir -p "$TUT_ROOT/work/syn_mistakes"; cd "$TUT_ROOT/work/syn_mistakes"
T=$TUT_ROOT/scripts/genus/mistakes.tcl
if [ "$1" = gui ]; then genus -gui -files "$T" -log genus; exit; fi
genus -batch -files "$T" -log genus > run.out 2>&1 < /dev/null
grep "^LATCHES" run.out || { grep -m5 "^Error" run.out; exit 1; }
echo "Reports are in work/syn_mistakes"
