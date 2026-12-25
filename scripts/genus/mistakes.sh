#!/bin/bash
# Load the practice file with mistakes. Add "gui" to look at the schematic.
#   mistakes.sh [gui] [your copy.v] [constraints.sdc]
: "${TUT_ROOT:?Run: source scripts/setup/env.sh}"
for a in "$@"; do case $a in
  gui) GUI=1 ;;
  *) [ -f "$a" ] || { echo "There is no file $a"; exit 1; }
     case $a in *.sdc) export SDC=$(readlink -f "$a") ;; *) export RTL=$(readlink -f "$a") ;; esac ;;
esac; done
mkdir -p "$TUT_ROOT/work/syn_mistakes"; cd "$TUT_ROOT/work/syn_mistakes"
T=$TUT_ROOT/scripts/genus/mistakes.tcl
if [ -n "$GUI" ]; then genus -gui -files "$T" -log genus; exit; fi
genus -batch -files "$T" -log genus > run.out 2>&1 < /dev/null
grep "^LATCHES" run.out || { grep -m5 "^Error" run.out; exit 1; }
echo "Reports are in work/syn_mistakes"
