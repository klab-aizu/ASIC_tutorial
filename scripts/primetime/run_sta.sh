#!/bin/bash
# Timing of the routed design in PrimeTime, slow and fast corner.
#   run_sta.sh             normal constraints
#   run_sta.sh fast        with a clock of 6.4 ns
#   run_sta.sh fast eco    the same, for the repaired layout in work/eco
: "${TUT_ROOT:?Run: source scripts/setup/env.sh}"
S=$TUT_ROOT/scripts/primetime; W=$TUT_ROOT/work/sta
for a in "$@"; do case $a in
  fast) export SDC=$TUT_ROOT/design/constraints/uart_sram_fast.sdc; W=${W}_fast ;;
  eco)  export DIR=$TUT_ROOT/work/eco/out; W=${W}_eco ;;
  *) echo "Unknown option $a"; exit 1 ;;
esac; done
[ -f "${DIR:-$TUT_ROOT/work/pnr/out}/uart_sram.spef" ] || { echo "No parasitics in ${DIR:-work/pnr/out}. Run place and route first"; exit 1; }
"$S/make_db.sh" || exit 1
mkdir -p "$W"; cd "$W" || exit 1
for c in ss_100C_1v60 ff_n40C_1v95; do CORNER=$c pt_shell -f "$S/sta.tcl" > sta_$c.log 2>&1 < /dev/null & done; wait
grep -h "^SLACK\|^Error" sta_*.log
