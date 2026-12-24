#!/bin/bash
# Build a version of the design that saves clock power, and measure it. About 5 minutes each.
#   run.sh NAME [NAME ...]    regs, ram or both
#   run.sh wave ram|both     show the clock gate of the RAM in ModelSim
#   run.sh table              print the results, with the normal design from the earlier chapters
#   regs   Genus adds clock gates in front of the registers
#   ram    one clock gate in front of the RAM (design/low_power/uart_sram.v)
#   both   regs and ram together
: "${TUT_ROOT:?Run: source scripts/setup/env.sh}"
L=$TUT_ROOT/work/low_power; T=$TUT_ROOT/scripts
wns() { zcat "$1" 2>/dev/null | awk -F'|' '/WNS/ { gsub(/ /, "", $3); print $3; exit }'; }
one() {
  local d=$L/$1 g=() r=(); mkdir -p "$d/syn" "$d/pnr"
  case $1 in
    regs) g=(-e 's/^elaborate/set_db lp_insert_clock_gating true\nelaborate/') ;;
    ram)  r=(-e 's#uart_sram.v}#../low_power/uart_sram.v}#') ;;
    both) g=(-e 's/^elaborate/set_db lp_insert_clock_gating true\nelaborate/'); r=(-e 's#uart_sram.v}#../low_power/uart_sram.v}#') ;;
    *) echo "Unknown version $1. There are regs, ram and both"; return 1 ;;
  esac
  cd "$d/syn" || return 1
  sed "${g[@]}" "${r[@]}" -e 's#^write_hdl#report_clock_gating > rpt/clock_gating.rpt\nwrite_hdl#' "$T/genus/synth.tcl" > synth.tcl
  genus -batch -files synth.tcl -log genus > run.out 2>&1 < /dev/null
  grep -q "^SYNTHESIS_DONE" run.out || { echo "$1: Genus failed. See $d/syn/run.out"; return 1; }
  cd "$d/pnr" || return 1
  sed "s#work/syn/out/#work/low_power/$1/syn/out/#" "$T/innovus/view.tcl" > view.tcl
  sed -e "s#work/syn/out/#work/low_power/$1/syn/out/#" -e 's#$env(TUT_ROOT)/scripts/innovus/view.tcl#view.tcl#' "$T/innovus/pnr.tcl" > pnr.tcl
  innovus -nowin -batch -files pnr.tcl -log innovus > run.out 2>&1 < /dev/null
  grep -q "^PNR_DONE" run.out || { echo "$1: Innovus failed. See $d/pnr/run.out"; return 1; }
  export DIR=$d/pnr/out
  echo "$1: $(SIM=$d/sim "$T/sim/run_gate.sh" saif)"
  OUT=$d/power SAIF=$d/sim/uart_sram.saif "$T/primetime/run_power.sh" > /dev/null
}
row() { # name, place and route folder, power report. Power in microwatts, by group.
  awk -v n="$1" -v s="$(wns "$2"/rpt/final_setup.summary.gz)" -v h="$(wns "$2"/rpt/final_hold_hold.summary.gz)" '
    /^(clock_network|register|sequential|combinational|memory) / { p[$1] = $5 * 1e6 }
    /^Total Power/ { t = $4 * 1e6 }
    END { printf "%-8s %8s %7s %8.1f %8.1f %10.1f %8.1f %8.1f\n", n, s, h, p["clock_network"], p["register"] + p["sequential"], p["combinational"], p["memory"], t }' "$3"
}
table() {
  echo "                              power in uW"
  printf "%-8s %8s %7s %8s %8s %10s %8s %8s\n" version "setup ns" "hold ns" clock register logic RAM total
  [ -f "$TUT_ROOT/work/power/rpt/power.rpt" ] && row normal "$TUT_ROOT/work/pnr" "$TUT_ROOT/work/power/rpt/power.rpt"
  for v in regs ram both; do [ -f "$L/$v/power/rpt/power.rpt" ] && row $v "$L/$v/pnr" "$L/$v/power/rpt/power.rpt"; done
}
[ $# = 0 ] && { sed -n '2,8s/^# //p' "$0"; exit; }
if [ "$1" = wave ]; then
  export DIR=$L/${2:-both}/pnr/out SIM=$L/${2:-both}/sim_gui WAVE=wave_low_power.do
  exec "$T/sim/run_gate.sh" gui
fi
[ "$1" = table ] || { "$T/primetime/make_db.sh" || exit 1; for v in "$@"; do one "$v" & done; wait; }
table
