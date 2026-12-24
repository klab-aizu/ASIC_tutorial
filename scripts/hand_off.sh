#!/bin/bash
# The last steps of session 28. Everything goes to work/hand_off/reader.
#   scripts/hand_off.sh synth            the complete synthesis with Genus, labs/28_hand_off/synth.tcl
#   scripts/hand_off.sh synth my.sdc     the same with other constraints, results in work/hand_off/my
#   scripts/hand_off.sh synth cold       the same with the cells at -40 C, results in work/hand_off/cold
#   scripts/hand_off.sh timing [cold]    PrimeTime checks the netlist in four corners
#   scripts/hand_off.sh compare my.sdc   PrimeTime compares your constraints with reader.sdc
#   scripts/hand_off.sh gates [cold] [gui] [+n=20] [+clk=10]   ModelSim simulates the netlist with its delays
: "${TUT_ROOT:?Run: source scripts/setup/env.sh}"
STEP=$1; shift; L=$TUT_ROOT/labs/28_hand_off; NAME=reader; HO_CORNER=ss_100C_1v60; SDC=$L/reader.sdc; GUI=; ARGS=
for a in "$@"; do case $a in *.sdc) [ -f "$a" ] || { echo "There is no file $a"; exit 2; }; SDC=$(cd "$(dirname "$a")" && pwd)/$(basename "$a"); NAME=$(basename "$a" .sdc);; cold) NAME=cold; HO_CORNER=ss_n40C_1v60;; gui) GUI=1;; +*) ARGS="$ARGS $a";; *) STEP=;; esac; done
[ "$STEP" = compare ] && NAME=reader
W=$TUT_ROOT/work/hand_off/$NAME; mkdir -p "$W"; cd "$W" || exit 1
case $STEP in
synth)
  command -v genus > /dev/null || { echo "genus not found"; exit 2; }
  export HO_SDC=$SDC HO_CORNER HO_FILES; HO_FILES=$(sed "s#^#$TUT_ROOT/#" "$L/files.txt" | tr '\n' ' ')
  rm -f reader.v; genus -batch -files "$L/synth.tcl" -log genus > genus.out 2>&1 < /dev/null
  [ -f reader.v ] && grep -q "^HAND_OFF_DONE" genus.out || { grep -m5 -i "^error" genus.out; echo "Synthesis failed, see work/hand_off/$NAME/genus.out"; exit 1; }
  echo "check of the constraints:"; sed -n '/^Lint summary/,/Total:/p' check_timing.rpt | grep -v ' 0 *$\|^ *$\|^Lint'
  awk '$1 == "reader" { printf "area: %.0f um2 in %d cells\n", $6, $3 }' area.rpt
  awk '/Slack:=/ { printf "slack of the slowest path: %.3f ns\n", $2 / 1000; exit }' timing.rpt
  echo "The results are in work/hand_off/$NAME";;
timing)
  [ -f reader.v ] || { echo "Run scripts/hand_off.sh synth first"; exit 2; }
  . "$TUT_ROOT/scripts/lib/pt_db.sh"; export HO_TOP=reader CELLS
  for c in ss_n40C_1v60 tt_025C_1v80 ff_n40C_1v95; do N=sky130_fd_sc_hd__$c; [ -f "$CELLS/$N.db" ] || MISS="$MISS $N"; done
  if [ -n "$MISS" ]; then echo "Preparing three more corners for PrimeTime (only the first time)"
    for N in $MISS; do mkdir -p "$CELLS/$N"; ( cd "$CELLS/$N" && printf 'read_lib %s\nwrite_lib %s -format db -output new.db\nexit\n' "$SC/lib/$N.lib" "$N" > lc.tcl && lc_shell -f lc.tcl > lc.out 2>&1 < /dev/null && mv new.db "../$N.db" ) & done; wait; fi
  rm -f corners.txt; pt_shell -file "$TUT_ROOT/scripts/lib/corners.tcl" > pt.out 2>&1 < /dev/null
  [ -f corners.txt ] && cat corners.txt || { echo "PrimeTime failed, see work/hand_off/$NAME/pt.out"; exit 1; };;
compare)
  [ -f reader.v ] || { echo "Run scripts/hand_off.sh synth first"; exit 2; }
  . "$TUT_ROOT/scripts/lib/pt_db.sh"; export HO_GOOD=$L/reader.sdc HO_SDC=$SDC CELLS
  rm -f compare.txt; pt_shell -file "$TUT_ROOT/scripts/lib/compare.tcl" > compare.out 2>&1 < /dev/null
  [ -f compare.txt ] && cat compare.txt || { echo "PrimeTime failed, see work/hand_off/reader/compare.out"; exit 1; }
  grep -q "RESULT: PASS" compare.txt;;
gates)
  [ -f reader.v ] || { echo "Run scripts/hand_off.sh synth first"; exit 2; }
  CELLS=$TUT_ROOT/work/cells; mkdir -p "$CELLS"
  [ -d "$CELLS/sky130_sdf" ] || ( cd "$CELLS" && vlib sky130_sdf > /dev/null && vlog -quiet -suppress 2892 -work sky130_sdf -timescale 1ns/1ps +define+SKY130_FD_SC_HD__LPFLOW_BLEEDER_1_V "$SC/verilog/primitives.v" "$SC/verilog/sky130_fd_sc_hd.v" > vlog_sdf.log 2>&1 ) ||
    { rm -rf "$CELLS/sky130_sdf"; echo "The cell models don't compile, see work/cells/vlog_sdf.log"; exit 1; }
  [ -d work ] || vlib work > /dev/null
  vlog -quiet -sv -timescale 1ns/1ps reader.v "$L/tb_reader.sv" > compile.log 2>&1 || { cat compile.log; exit 1; }
  OPT="-t 1ps -voptargs=+acc -L $CELLS/sky130_sdf -sdfmax /tb_reader/dut=reader.sdf work.tb_reader $ARGS"
  [ -n "$GUI" ] && exec vsim -gui -onfinish stop $OPT -do "do $L/wave_gates.do; run -all; wave zoom full"
  vsim -c -quiet $OPT -do "run -all; quit -f" > sim.log 2>&1 < /dev/null
  N=$(grep -c '\*\* Error: .*\$\(setup\|hold\|recovery\|removal\|width\)' sim.log); echo "timing violations: $N"
  grep '^# ' sim.log | grep "picture\|RESULT\|_ready is" | sed 's/^# //' ; [ "$N" = 0 ] && grep -q "RESULT: PASS" sim.log;;
*) sed -n '2,8s/^# \?//p' "$TUT_ROOT/scripts/hand_off.sh"; exit 2;;
esac
