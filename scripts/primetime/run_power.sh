#!/bin/bash
# Power of the routed design, typical corner, with the activity of the gate-level simulation
: "${TUT_ROOT:?Run: source scripts/setup/env.sh}"
[ -f "$TUT_ROOT/work/db/ram_TT.db" ] || { echo "Run scripts/primetime/run_sta.sh first"; exit 1; }
[ -f "$TUT_ROOT/work/sim_gate/uart_sram.saif" ] || { echo "Run scripts/sim/run_gate.sh saif first"; exit 1; }
mkdir -p "$TUT_ROOT/work/sta"; cd "$TUT_ROOT/work/sta"
CORNER=tt_025C_1v80 pt_shell -f "$TUT_ROOT/scripts/primetime/power.tcl" > power.log 2>&1 < /dev/null
grep "^POWER\|^Error" power.log
