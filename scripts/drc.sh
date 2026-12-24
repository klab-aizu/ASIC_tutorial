#!/bin/bash
# Check the design rules with Magic: drc.sh NAME, or drc.sh FILE.gds TOPCELL
: "${TUT_ROOT:?Run: source scripts/setup/env.sh}"
V=$TUT_ROOT/scripts/verify
if [ -f "$1" ]; then GDS=$(readlink -f "$1"); TOP=$2; D=$TUT_ROOT/work/drc/$(basename "$1" .gds)
else GDS=$(ls "$TUT_ROOT/work/pnr/$1/out/"*.gds 2>/dev/null); [ -n "$GDS" ] || { echo "There is no layout for $1. Finish step 7 first"; exit 1; }
  TOP=$(basename "$GDS" .gds); D=$TUT_ROOT/work/drc/$1; fi
[ -n "$TOP" ] || { sed -n '2s/^# //p' "$0"; exit 1; }
mkdir -p "$D"; cd "$D" || exit 1; export GDS TOP HAS_RAM=0
QT_QPA_PLATFORM=offscreen klayout -b -r "$V/strip_ram.py" > strip.log 2>&1 || { cat strip.log; exit 1; }
export GDS=noram.gds
magic -dnull -noconsole -rcfile "$PDK/libs.tech/magic/sky130A.magicrc" "$V/drc.tcl" > magic.log 2>&1 < /dev/null
grep -q DRC_TOTAL magic.log || { echo "Magic failed. See $D/magic.log"; exit 1; }
QT_QPA_PLATFORM=offscreen klayout -b -r "$V/markers.py" > markers.log 2>&1
grep -v TOTAL drc.rpt | cut -f1,2 | sort -rn
grep DRC_TOTAL magic.log
