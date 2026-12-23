#!/bin/bash
: "${TUT_ROOT:?Run: source scripts/setup/env.sh}"
export GDS=${GDS:-$TUT_ROOT/work/pnr/out/uart_sram.gds}
mkdir -p "$TUT_ROOT/work/drc"; cd "$TUT_ROOT/work/drc"
QT_QPA_PLATFORM=offscreen klayout -b -r "$TUT_ROOT/scripts/verify/strip_ram.py" > strip.log 2>&1 || { cat strip.log; exit 1; }
export GDS=noram.gds
magic -dnull -noconsole -rcfile "$PDK/libs.tech/magic/sky130A.magicrc" "$TUT_ROOT/scripts/verify/drc.tcl" > magic.log 2>&1 < /dev/null
grep DRC_TOTAL magic.log || { echo "Magic failed. See work/drc/magic.log"; exit 1; }
# the same list for the marker browser in KLayout
QT_QPA_PLATFORM=offscreen klayout -b -r "$TUT_ROOT/scripts/verify/markers.py" > markers.log 2>&1
