#!/bin/bash
# Compare a layout with its netlist: lvs.sh NAME, or lvs.sh FILE.gds NETLIST TOPCELL
#   lvs.sh show NAME [NUMBER]   the important part of the last report
#   lvs.sh count NAME           the types of cells that do not appear equally often on both sides
#   The netlist is Verilog (.v) or Spice (.spice, .cir).
: "${TUT_ROOT:?Run: source scripts/setup/env.sh}"
V=$TUT_ROOT/scripts/verify
if [ "$1" = count ]; then
  D=$TUT_ROOT/work/lvs/$(basename "$2" .gds); N=$(sed -n 's/^readnet verilog \([^ ]*\) .*/\1/p' "$D/netgen.tcl" 2>/dev/null); [ -f "$N" ] || { echo "This works after lvs.sh with a Verilog netlist"; exit 1; }
  awk -v OFS='\t' 'FNR == NR {if (/^\+/) l = l " " substr($0, 2); else {if (l ~ /^X/) {n = split(l, w, " "); a[w[n]]++}; l = $0} next}
    $1 ~ /^sky130_/ {b[$1]++} END {delete b["sky130_fd_sc_hd__tapvpwrvgnd_1"]; for (c in a) if (a[c] != b[c]) print c, "layout " a[c], "netlist " b[c] + 0; for (c in b) if (!(c in a)) print c, "layout 0", "netlist " b[c]}' \
    <(sed -n "/^.subckt $(basename "$(sed -n 's/^lvs "$layout \([^"]*\)".*/\1/p' "$D/netgen.tcl")") /,/^.ends/p" "$D/layout.spice") "$N"
  exit
fi
if [ "$1" = show ]; then
  R=$TUT_ROOT/work/lvs/$(basename "$2" .gds)/lvs.rpt; [ -f "$R" ] || { echo "There is no report for $2. Run lvs.sh first"; exit 1; }
  python3 "$V/show_lvs.py" "$R" $3; exit
fi
if [ -f "$1" ]; then GDS=$(readlink -f "$1"); NET=$(readlink -f "$2"); TOP=$3; D=$TUT_ROOT/work/lvs/$(basename "$1" .gds)
else GDS=$(ls "$TUT_ROOT/work/pnr/$1/out/"*.gds 2>/dev/null); [ -n "$GDS" ] || { echo "There is no layout for $1. Finish step 7 first"; exit 1; }
  TOP=$(basename "$GDS" .gds); NET=${GDS%.gds}_pg.v; D=$TUT_ROOT/work/lvs/$1; fi
[ -f "$NET" ] && [ -n "$TOP" ] || { sed -n '2,5s/^# //p' "$0"; exit 1; }
export GDS TOP HAS_RAM=$(grep -c "$RAM_NAME" "$NET")
mkdir -p "$D"; cd "$D" || exit 1; rm -f ./*.ext layout.spice lvs.rpt
magic -dnull -noconsole -rcfile "$PDK/libs.tech/magic/sky130A.magicrc" "$V/extract.tcl" > magic.log 2>&1 < /dev/null
grep -q EXTRACT_DONE magic.log || { echo "Magic failed. See $D/magic.log"; exit 1; }
# a hand-made circuit may have another name than the layout
STOP=$TOP; case $NET in *.v) ;; *) grep -qi "^.subckt $TOP " "$NET" || STOP=$(awk 'tolower($1) == ".subckt" {print $2; exit}' "$NET") ;; esac
{ echo "set layout [readnet spice layout.spice]"
  case $NET in
    *.v) echo "set schematic [readnet spice $SC/spice/sky130_fd_sc_hd.spice]"; echo "readnet verilog $NET \$schematic" ;;
    *)   echo "set schematic [readnet spice $NET]" ;;
  esac
  echo "lvs \"\$layout $TOP\" \"\$schematic $STOP\" $PDK/libs.tech/netgen/sky130A_setup.tcl lvs.rpt"; } > netgen.tcl
netgen -batch source netgen.tcl > netgen.log 2>&1 < /dev/null
tail -3 lvs.rpt
