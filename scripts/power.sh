#!/bin/bash
# Measure the power of designs while they work:   scripts/power.sh a.sv b.sv [+name=value] [gating]
#   1. Genus synthesizes the design for a clock with 10 ns.
#   2. ModelSim runs the testbench with the gates of the netlist and records every change of every wire.
#   3. PrimeTime calculates the power from the gates and the changes.
# The line "// power: tb_x/dut" in the design names the testbench and the instance to look at.
# "gating" allows Genus to switch off the clock of registers that keep their value.
# The files and reports of all three tools go to work/power/<design>.
: "${TUT_ROOT:?Run: source scripts/setup/env.sh}"
FILES=; ARGS=; export SYN_GATING=0 SYN_GUI=0
for a in "$@"; do case $a in gating) SYN_GATING=1;; +*) ARGS="$ARGS $a";; *.sv) FILES="$FILES $a";; *) echo "What is $a? See the first lines of scripts/power.sh"; exit 2;; esac; done
[ -n "$FILES" ] || { sed -n '2,9s/^# \?//p' "$0"; exit 2; }
. "$TUT_ROOT/scripts/lib/pt_db.sh"; export PT_PERIOD=10; P=$TUT_ROOT/work/power; mkdir -p "$P"
command -v vsim > /dev/null || { echo "vsim not found. This script needs ModelSim."; exit 2; }
# Once: the Verilog models of the cells. ModelSim wants types that this file doesn't declare (message 2892).
[ -d "$CELLS/sky130" ] || ( cd "$CELLS" && vlib sky130 > /dev/null && vlog -quiet -suppress 2892 -work sky130 -timescale 1ns/1ps +define+FUNCTIONAL +define+UNIT_DELAY='#0.1' "$SC/verilog/primitives.v" "$SC/verilog/sky130_fd_sc_hd.v" > vlog.log 2>&1 ) ||
  { rm -rf "$CELLS/sky130"; echo "The cell models don't compile, see work/cells/vlog.log"; exit 1; }
needs() { local n; for n in $(cat "$@" | sed -n 's#^// needs:##p' | tr -d '\r'); do echo "$(dirname "$1")/$n"; done; }
one() { # design file
  local F D N I T W TB f OWN REST
  D=$(cd "$(dirname "$1")" && pwd); N=$(basename "$1" .sv); F=$D/$N.sv
  I=$(sed -n 's#^// power: *\([^ ]*\).*#\1#p' "$F" | tr -d '\r'); T=${I%%/*}; TB=$D/$T.sv
  [ -n "$I" ] && [ -f "$TB" ] || { echo "$N has no line // power: testbench/instance"; return 1; }
  W=$P/$N; mkdir -p "$W"; cd "$W" || return 1; rm -f row_0.txt activity.vcd power.rpt line.txt
  OWN="$F $(needs "$F")"
  SYN_RUNS="0|$N|$PT_PERIOD|-|$OWN;" genus -batch -files "$TUT_ROOT/scripts/lib/genus.tcl" -log genus > genus.out 2>&1 < /dev/null
  [ -f row_0.txt ] || { echo "Genus failed, see work/power/$N/genus.out"; return 1; }
  cp "${N}_$PT_PERIOD/netlist.v" .
  REST=; for f in $(needs "$TB"); do case " $(echo $OWN) " in *" $f "*) ;; *) REST="$REST $f";; esac; done     # other modules of the testbench
  [ -d work ] || vlib work > /dev/null
  vlog -quiet -sv -timescale 1ns/1ps netlist.v $REST "$TB" > sim.log 2>&1 || { cat sim.log; return 1; }
  vsim -c -quiet -voptargs=+acc -L "$CELLS/sky130" "work.$T" $ARGS -do "vcd file activity.vcd; vcd add -r /$I/*; run -all; quit -f" > sim.log 2>&1
  grep -q "RESULT: PASS" sim.log || { echo "The gates of $N don't pass the test, see work/power/$N/sim.log"; return 1; }
  PT_NETLIST=netlist.v PT_VCD=activity.vcd PT_TOP=$N PT_SCOPE=$I pt_shell -file "$TUT_ROOT/scripts/lib/pt.tcl" > pt.log 2>&1 < /dev/null
  grep -q "^Total Power" power.rpt 2> /dev/null || { echo "PrimeTime failed, see work/power/$N/pt.log"; return 1; }
  awk -v n="$N" -v ps="$(grep '^#[0-9]' activity.vcd | tail -n 1 | tr -d '#')" -v area="$(awk '{print $4}' row_0.txt)" '
    $1 == "clock_network" { c = $5 } $1 == "register" { r = $5 } $1 == "combinational" { l = $5 } /^Total Power/ { t = $4 }
    END { printf "%-18s %8s %8.0f %10.0f %8.0f %8.0f %9.1f %10.2f\n", n, area, c * 1e6, r * 1e6, l * 1e6, t * 1e6, ps / 1e6, t * ps / 1e3 }' power.rpt > line.txt
}
HERE=$PWD; i=0; for f in $FILES; do one "$f" & i=$((i + 1)); [ $((i % 3)) = 0 ] && wait; done; wait
cd "$HERE" || exit 1
printf "%-18s %8s %8s %10s %8s %8s %9s %10s\n" design "area um2" "clock uW" "registers" logic "all uW" "time us" "energy nJ"
B=0; for f in $FILES; do L=$P/$(basename "$f" .sv)/line.txt; cat "$L" 2> /dev/null || { B=1; continue; }
  U=$(sed -n 's#^// power budget: *\([0-9.]*\) uW.*#\1#p' "$f"); [ -n "$U" ] || continue
  awk -v u="$U" '{ ok = ($6 <= u); printf "POWER BUDGET: %s   %s of %s uW\n", ok ? "PASS" : "FAIL", $6, u; exit !ok }' "$L" || B=1; done
exit $B
