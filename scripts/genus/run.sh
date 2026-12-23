#!/bin/bash
# Synthesis in batch mode. Add "gui" to keep Genus open with its window.
: "${TUT_ROOT:?Run: source scripts/setup/env.sh}"
[ -f "$RAM_LIB" ] || "$TUT_ROOT/scripts/setup/make_ram_lib.sh"
mkdir -p "$TUT_ROOT/work/syn"; cd "$TUT_ROOT/work/syn"
if [ "$1" = gui ]; then
  genus -gui -files "$TUT_ROOT/scripts/genus/synth.tcl" -log genus
else
  genus -batch -files "$TUT_ROOT/scripts/genus/synth.tcl" -log genus > run.out 2>&1 < /dev/null
  grep -q SYNTHESIS_DONE run.out || { echo "Genus failed. See work/syn/run.out"; grep -m5 -E "^Error" run.out; exit 1; }
  grep -E "Slack:=" rpt/timing.rpt | head -1
  echo "Reports are in work/syn/rpt"
fi
