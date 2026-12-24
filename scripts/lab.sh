#!/bin/bash
# Make a copy of a finished layout with errors in it:
#   lab.sh drc1 | drc2 | lvs1 | lvs2 | lvs3 | lvs4 | lvs5  [RUN]     RUN is first if you don't say anything else
#   lab.sh answer LAB                                               where the errors are
: "${TUT_ROOT:?Run: source scripts/setup/env.sh}"
D=$TUT_ROOT/work/labs; mkdir -p "$D"
[ "$1" = answer ] && { cat "$D/$2.answer"; exit; }
case $1 in drc[12]|lvs[1-5]) ;; *) sed -n '2,4s/^# \{0,1\}//p' "$0"; exit 1 ;; esac
R=$TUT_ROOT/work/pnr/${2:-first}/out; export LAB=$1 GDS=$(ls "$R"/*.gds 2>/dev/null)
[ -n "$GDS" ] || { echo "There is no layout for ${2:-first}. Finish step 7 first"; exit 1; }
export TOP=$(basename "$GDS" .gds) OUT=$D/$1.gds NETLIST=$D/$1.v ANSWER=$D/$1.answer; rm -f "$ANSWER"
cp "$R/${TOP}_pg.v" "$NETLIST"; cd "$D" || exit 1
QT_QPA_PLATFORM=offscreen klayout -b -r "$TUT_ROOT/scripts/verify/lab.py" > "$1.log" 2>&1
grep -q LAB_DONE "$1.log" || { cat "$1.log"; exit 1; }
echo "Layout:  work/labs/$1.gds"
case $1 in
  drc*) echo "Check it: drc.sh work/labs/$1.gds $TOP" ;;
  lvs*) echo "Netlist: work/labs/$1.v"; echo "Check it: lvs.sh work/labs/$1.gds work/labs/$1.v $TOP" ;;
esac
