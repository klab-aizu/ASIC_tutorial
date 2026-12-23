#!/bin/bash
# Timing of the routed chip in PrimeTime, slow and fast corner
: "${TUT_ROOT:?Run: source scripts/setup/env.sh}"
S=$TUT_ROOT/scripts/chip; DB=$TUT_ROOT/work/db
[ -f "$TUT_ROOT/work/chip_pnr/out/uart_sram_chip.spef" ] || { echo "Run scripts/chip/run_pnr.sh first"; exit 1; }
[ -f "$DB/ram_TT.db" ] || { echo "Run scripts/primetime/run_sta.sh first. It converts the cell and RAM libraries"; exit 1; }
if [ ! -f "$DB/pad_ff_n40C_1v95.db" ]; then
  cd "$DB"; lc_shell -f "$S/make_db.tcl" > lc_pad.log 2>&1 < /dev/null
  [ -f pad_ff_n40C_1v95.db ] || { echo "Library Compiler failed. See work/db/lc_pad.log"; exit 1; }
fi
mkdir -p "$TUT_ROOT/work/chip_sta"; cd "$TUT_ROOT/work/chip_sta"
for c in ss_100C_1v60 ff_n40C_1v95; do CORNER=$c pt_shell -f "$S/sta.tcl" > sta_$c.log 2>&1 < /dev/null & done; wait
grep -h "^SLACK\|^Error" sta_*.log
