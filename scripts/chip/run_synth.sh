#!/bin/bash
# Synthesis of the chip with pads
: "${TUT_ROOT:?Run: source scripts/setup/env.sh}"
[ -f "$RAM_LIB" ] || "$TUT_ROOT/scripts/setup/make_ram_lib.sh"
"$TUT_ROOT/scripts/chip/make_pad_lef.sh"
mkdir -p "$TUT_ROOT/work/chip_syn"; cd "$TUT_ROOT/work/chip_syn"
genus -batch -files "$TUT_ROOT/scripts/chip/synth.tcl" -log genus > run.out 2>&1 < /dev/null
grep -q "^SYNTHESIS_DONE" run.out || { echo "Genus failed. See work/chip_syn/run.out"; grep -m5 "^Error" run.out; exit 1; }
grep "Slack:=" rpt/timing.rpt | head -1
