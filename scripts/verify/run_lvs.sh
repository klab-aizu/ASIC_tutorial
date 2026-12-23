#!/bin/bash
: "${TUT_ROOT:?Run: source scripts/setup/env.sh}"
export GDS=${GDS:-$TUT_ROOT/work/pnr/out/uart_sram.gds}
NETLIST=${NETLIST:-$TUT_ROOT/work/pnr/out/uart_sram_pg.v}
DIR=${DIR:-$TUT_ROOT/work/lvs}; mkdir -p "$DIR"; cd "$DIR"
magic -dnull -noconsole -rcfile "$PDK/libs.tech/magic/sky130A.magicrc" "$TUT_ROOT/scripts/verify/extract.tcl" > magic.log 2>&1 < /dev/null
grep -q EXTRACT_DONE magic.log || { echo "Magic failed. See $DIR/magic.log"; exit 1; }
cat > netgen.tcl <<T
set c1 [readnet spice uart_sram.spice]
set c2 [readnet spice $SC/spice/sky130_fd_sc_hd.spice]
readnet verilog $NETLIST \$c2
lvs "\$c1 uart_sram" "\$c2 uart_sram" $PDK/libs.tech/netgen/sky130A_setup.tcl lvs.rpt
T
netgen -batch source netgen.tcl > netgen.log 2>&1 < /dev/null
tail -3 lvs.rpt
