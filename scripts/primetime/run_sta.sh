#!/bin/bash
# Timing of the routed design in PrimeTime, slow and fast corner
: "${TUT_ROOT:?Run: source scripts/setup/env.sh}"
S=$TUT_ROOT/scripts/primetime
[ -f "$TUT_ROOT/work/pnr/out/uart_sram.spef" ] || { echo "No parasitics. Run scripts/innovus/run.sh first"; exit 1; }
if [ ! -f "$TUT_ROOT/work/db/ram_TT.db" ]; then
  mkdir -p "$TUT_ROOT/work/db"; cd "$TUT_ROOT/work/db"
  lc_shell -f "$S/make_db.tcl" > lc.log 2>&1 < /dev/null
  grep -q "^LC_DONE" lc.log || { echo "Library Compiler failed. See work/db/lc.log"; exit 1; }
fi
mkdir -p "$TUT_ROOT/work/sta"; cd "$TUT_ROOT/work/sta"
for c in ss_100C_1v60 ff_n40C_1v95; do CORNER=$c pt_shell -f "$S/sta.tcl" > sta_$c.log 2>&1 < /dev/null & done; wait
grep -h "^SLACK\|^Error" sta_*.log
