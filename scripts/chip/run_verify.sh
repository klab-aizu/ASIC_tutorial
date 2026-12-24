#!/bin/bash
# DRC and LVS of the chip with pads. "lvs" runs only LVS. GDS=file checks another layout and W=folder
# puts the results somewhere else.
: "${TUT_ROOT:?Run: source scripts/setup/env.sh}"
S=$TUT_ROOT/scripts/chip; OUT=$TUT_ROOT/work/chip_pnr/out
export GDS=${GDS:-$OUT/uart_sram_chip.gds}
W=${W:-$TUT_ROOT/work/chip_verify}; mkdir -p "$W"; cd "$W" || exit 1
QT_QPA_PLATFORM=offscreen klayout -b -r "$S/strip_blocks.py" > strip.log 2>&1 || { cat strip.log; exit 1; }
M="magic -dnull -noconsole -rcfile $PDK/libs.tech/magic/sky130A.magicrc"
[ "$1" = lvs ] || $M "$S/drc.tcl" > drc.log 2>&1 < /dev/null &
$M "$S/extract.tcl" > extract.log 2>&1 < /dev/null &
wait
[ "$1" = lvs ] || grep DRC_TOTAL drc.log || echo "DRC failed. See $W/drc.log"
grep -q EXTRACT_DONE extract.log || { echo "Extraction failed. See $W/extract.log"; exit 1; }
NETLIST=${NETLIST:-$OUT/uart_sram_chip_pg.v}
python3 "$S/join_buses.py" "$NETLIST" reference.v || exit 1
cat > netgen.tcl <<T
set c1 [readnet spice uart_sram_chip.spice]
set c2 [readnet spice $SC/spice/sky130_fd_sc_hd.spice]
readnet verilog reference.v \$c2
lvs "\$c1 uart_sram_chip" "\$c2 uart_sram_chip" $PDK/libs.tech/netgen/sky130A_setup.tcl lvs.rpt
T
netgen -batch source netgen.tcl > netgen.log 2>&1 < /dev/null
grep "Final result" lvs.rpt | tail -1
