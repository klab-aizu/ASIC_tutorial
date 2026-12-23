#!/bin/bash
: "${TUT_ROOT:?Run: source scripts/setup/env.sh}"
export GDS=${GDS:-$TUT_ROOT/work/pnr/out/uart_sram.gds}
mkdir -p "$TUT_ROOT/work/lvs"; cd "$TUT_ROOT/work/lvs"
magic -dnull -noconsole -rcfile "$PDK/libs.tech/magic/sky130A.magicrc" "$TUT_ROOT/scripts/verify/extract.tcl" > magic.log 2>&1 < /dev/null
grep -q EXTRACT_DONE magic.log || { echo "Magic failed. See work/lvs/magic.log"; exit 1; }
cat > netgen.tcl <<T
set c1 [readnet spice uart_sram.spice]
set c2 [readnet spice $SC/spice/sky130_fd_sc_hd.spice]
readnet verilog $TUT_ROOT/work/pnr/out/uart_sram_pg.v \$c2
lvs "\$c1 uart_sram" "\$c2 uart_sram" $PDK/libs.tech/netgen/sky130A_setup.tcl lvs.rpt
T
netgen -batch source netgen.tcl > netgen.log 2>&1 < /dev/null
tail -3 lvs.rpt
