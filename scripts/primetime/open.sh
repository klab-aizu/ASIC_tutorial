#!/bin/bash
# Open PrimeTime with the window and leave the prompt to you.
#   open.sh                empty session, to type the commands yourself
#   open.sh ss|ff|tt       load the routed design in that corner
#   open.sh ss fast        with a clock of 6.4 ns
#   open.sh ss fast eco    the repaired layout from work/eco
: "${TUT_ROOT:?Run: source scripts/setup/env.sh}"
S=$TUT_ROOT/scripts/primetime; export CORNER=ss_100C_1v60; LOAD=
for a in "$@"; do case $a in
  ss) LOAD=1 ;; ff) LOAD=1; CORNER=ff_n40C_1v95 ;; tt) LOAD=1; CORNER=tt_025C_1v80 ;;
  fast) export SDC=$TUT_ROOT/design/constraints/uart_sram_fast.sdc ;;
  eco)  export DIR=$TUT_ROOT/work/eco/out ;;
  *) echo "Unknown option $a"; exit 1 ;;
esac; done
"$S/make_db.sh" || exit 1
mkdir -p "$TUT_ROOT/work/sta_gui"; cd "$TUT_ROOT/work/sta_gui" || exit 1
if [ -n "$LOAD" ]; then pt_shell -gui -f "$S/open.tcl"; else pt_shell -gui; fi
