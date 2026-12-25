#!/bin/bash
# Place and route with one thing changed, to compare with the normal result.
#   experiment.sh NAME [NAME ...]     run experiments (3 to 4 minutes each, at most 3 at a time)
#   experiment.sh own NAME            run your own script, work/pnr_exp/NAME/pnr.tcl
#   experiment.sh table               print the results so far, with the normal run from work/pnr
#   experiment.sh open NAME           open the result in Innovus
: "${TUT_ROOT:?Run: source scripts/setup/env.sh}"
D=$TUT_ROOT/work/pnr_exp; T=$TUT_ROOT/scripts/innovus
ALL="normal ram_bottom ram_flipped tight too_small hold_margin fast_clock"
list() { cat <<X
ram_bottom   RAM at the bottom edge, its pins face the edge
ram_flipped  RAM at the bottom edge, turned over so that its pins face the logic
tight        a smaller core: only 8 rows of cells below the RAM
too_small    an even smaller core: only 4 rows below the RAM
hold_margin  hold uncertainty 0.40 ns, was 0.10
fast_clock   a clock period of 4 ns, was 20
X
}
one() {
  local e=$1 s=(); mkdir -p "$D/$e"; cd "$D/$e" || return
  rm -rf rpt db; cp "$T/view.tcl" view.tcl; cp "$TUT_ROOT/work/syn/out/uart_sram.sdc" uart_sram.sdc
  case $e in
    ram_bottom)  s=(-e 's/placeInstance u_ram 80 95 R0/placeInstance u_ram 80 20 R0/') ;;
    ram_flipped) s=(-e 's/placeInstance u_ram 80 95 R0/placeInstance u_ram 80 20 MX/') ;;
    tight)       s=(-e 's/-s 560 480/-s 520 432/' -e 's/u_ram 80 95/u_ram 40 46/') ;;
    # The router can't finish this one, so it stops after 8 rounds and skips the repairs
    too_small)   s=(-e 's/-s 560 480/-s 500 421/' -e 's/u_ram 80 95/u_ram 26 35/'
                    -e 's/^routeDesign/setNanoRouteMode -drouteEndIteration 8\nrouteDesign/' -e '/^optDesign -postRoute/d' -e '/^ecoRoute/d') ;;
    hold_margin) sed -i -E 's/(set_clock_uncertainty -hold +)0\.1[0-9]*/\10.4/' uart_sram.sdc ;;
    fast_clock)  [ -f "$TUT_ROOT/work/syn_sweep/4/out/uart_sram.v" ] || "$TUT_ROOT/scripts/genus/sweep.sh" 4 > /dev/null
                 cp "$TUT_ROOT/work/syn_sweep/4/out/uart_sram.sdc" uart_sram.sdc
                 s=(-e 's#work/syn/out#work/syn_sweep/4/out#') ;;
    *) echo "Unknown experiment: $e. There are:"; list; return 1 ;;
  esac
  sed -i "s#\$env(TUT_ROOT)/work/syn/out/#$D/$e/#" view.tcl
  sed -e "s#\$env(TUT_ROOT)/scripts/innovus/view.tcl#$D/$e/view.tcl#" -e '/^# 8\. Output/,/^puts "PNR_DONE"/{/PNR_DONE/!d}' "${s[@]}" "$T/pnr.tcl" > pnr.tcl
  flow "$e"
}
flow() {        # run pnr.tcl in this folder
  innovus -nowin -batch -files pnr.tcl -log innovus > run.out 2>&1 < /dev/null
  grep -q "^PNR_DONE" run.out || echo "$1 did not finish. See work/pnr_exp/$1/run.out"
}
wns() { zcat "$1" 2>/dev/null | awk -F'|' '/WNS/ { gsub(/ /, "", $3); print $3; exit }'; }
table() {
  printf "%-12s %9s %9s %11s %7s %6s\n" experiment "setup ns" "hold ns" "wire um" cells DRC
  for e in $ALL $(ls "$D" 2>/dev/null | grep -vxE "${ALL// /|}"); do
    r=$D/$e/rpt; [ $e = normal ] && r=$TUT_ROOT/work/pnr/rpt
    [ -f "$r/summary.rpt" ] || { [ -d "$D/$e" ] && echo "$e  did not finish"; continue; }
    w=$(awk -F: '/Total wire length/ { gsub(/[^0-9.]/, "", $2); print $2; exit }' "$r/summary.rpt")
    # count the logic cells, without fillers, tap cells and end caps
    n=$(awk '/Cell Type +Instance Count/ { f = 1 } f && /^ *sky130_fd_sc_hd__/ { if ($1 !~ /fill|decap|tapvpwr/) n += $2 } f && /^#|^ *$/ { if (n) exit } END { print n }' "$r/summary.rpt")
    v=$(awk '/Total Violations/ { print $4 } /No DRC violations/ { print 0 }' "$r/drc.rpt" | head -1)
    printf "%-12s %9s %9s %11s %7s %6s\n" $e "$(wns "$r"/final_setup.summary.gz)" "$(wns "$r"/final_hold_hold.summary.gz)" "$w" "$n" "$v"
  done
}
case $1 in
  "") echo "Experiments:"; list ;;
  table) table ;;
  own) cd "$D/$2" && [ -f pnr.tcl ] || { echo "There is no work/pnr_exp/$2/pnr.tcl"; exit 1; }
       rm -rf rpt db; mkdir -p rpt db; flow "$2"; table ;;
  open) cd "$D/$2" || exit 1; echo "restoreDesign db/4_route.enc.dat uart_sram; fit" > open.tcl; innovus -win -files open.tcl -log open ;;
  *) i=0; for e in "$@"; do one "$e" & i=$((i+1)); [ $((i % 3)) = 0 ] && wait; done; wait; table ;;
esac
