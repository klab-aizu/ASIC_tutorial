#!/bin/bash
# Power of the routed design, typical corner, with the activity of the gate-level simulation.
# "gui" keeps PrimeTime open. DIR, SAIF and OUT choose another netlist, activity file and result folder.
: "${TUT_ROOT:?Run: source scripts/setup/env.sh}"
S=$TUT_ROOT/scripts/primetime
"$S/make_db.sh" || exit 1
[ -f "${SAIF:-$TUT_ROOT/work/sim_gate/uart_sram.saif}" ] || { echo "Run scripts/sim/run_gate.sh saif first"; exit 1; }
W=${OUT:-$TUT_ROOT/work/power}; mkdir -p "$W"; cd "$W" || exit 1
export CORNER=tt_025C_1v80
if [ "$1" = gui ]; then KEEP=1 pt_shell -gui -f "$S/power.tcl"; exit; fi
pt_shell -f "$S/power.tcl" > power.log 2>&1 < /dev/null
grep "^POWER\|^Error" power.log
