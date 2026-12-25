#!/bin/bash
# Place and route, step by step.
#   pnr.sh run NAME [to=STEP] [from=OTHER:STEP] [design=reader] [netlist=F.v] [sdc=F.sdc] [SETTING=value ...]
#   pnr.sh open NAME [STEP]     open a saved step in the Innovus window
#   pnr.sh table NAME ...       compare the results of several runs
#   pnr.sh path NAME [STEP] [hold] [N]   the slowest path (hold: the fastest), or the first N, one gate per line
# Steps: 1 import, 2 floorplan, 3 power, 4 place, 5 clock, 6 route, 7 finish
: "${TUT_ROOT:?Run: source scripts/setup/env.sh}"
export FLOW=$TUT_ROOT/scripts/flow; W=$TUT_ROOT/work/pnr
usage() { sed -n '2,7s/^# \{0,1\}//p' "$0"; exit 1; }
STEPS=(x import floorplan power place clock route finish)
stepfile() { ls -d "$W/$1/db/"[1-7]_*.enc.dat 2>/dev/null | sed 's#.*/##; s/\.enc\.dat//'; }
# worst slack and number of bad paths in a summary: slack FILE
slack() { zcat -f "$1" 2>/dev/null | awk -F'|' '/WNS/{gsub(/ /,"",$3); w=$3} /Violating Paths/{gsub(/ /,"",$3); v=$3; exit} END{print (w==""?"-":w), (v==""?"-":v)}'; }

run() {
  local name=$1 SDC=; shift; [ -n "$name" ] || usage
  export DESIGN=dot4 FROM=1 TO=7 BASE=$W/$name
  for a in "$@"; do case $a in
    to=*) TO=${a#to=} ;;
    from=*) a=${a#from=}; BASE=$W/${a%:*}; FROM=$(( ${a#*:} + 1 )) ;;
    design=*) DESIGN=${a#design=} ;;
    netlist=*) NETLIST=$(readlink -f "${a#netlist=}") ;;
    sdc=*) SDC=$(readlink -f "${a#sdc=}") ;;
    [A-Z]*=*) k=${a%%=*}; grep -q "setting $k " "$FLOW/settings.tcl" || { echo "There is no setting $k. See scripts/flow/settings.tcl"; exit 1; }
              export "SET_$k=${a#*=}" ;;
    *) echo "What is $a?"; usage ;;
  esac; done
  export NETLIST=${NETLIST:-$TUT_ROOT/design/$DESIGN/$DESIGN.v}
  local D=$W/$name; mkdir -p "$D"; cd "$D" || exit 1
  if [ $FROM = 1 ]; then rm -rf rpt db out; elif [ ! -d "$BASE/db" ]; then echo "There is no run $BASE"; exit 1; fi
  if [ "$FROM" -gt 1 ] && [ "$BASE" != "$D" ]; then rm -rf rpt db out; cp -r "$BASE/rpt" .; cp "$BASE/design.sdc" .
    for k in $(seq $FROM 7); do rm -rf rpt/${k}_*; done; rm -f rpt/{summary,drc,antenna,connectivity,power}.rpt; fi      # these belong to the other run
  [ $FROM = 1 ] && cp "${SDC:-$TUT_ROOT/design/$DESIGN/$DESIGN.sdc}" design.sdc
  [ -n "$SET_PERIOD" ] && [ "$SET_PERIOD" != none ] && sed -i -E "s/-period [0-9.]+/-period $SET_PERIOD/" design.sdc
  rm -rf flow; cp -r "$FLOW" flow; export FLOW=$D/flow      # a copy, so that you can edit the scripts while this runs
  innovus -nowin -batch -files "$FLOW/run.tcl" -log innovus > run.out 2>&1 < /dev/null &
  local p=$! last=
  while kill -0 $p 2>/dev/null; do
    now=$(grep -a "^@@@" run.out | tail -1)
    [ "$now" != "$last" ] && { grep -a "^@@@ done" run.out | tail -1 | awk '{printf "  %-12s %4d s\n", $3, $4}'; last=$now; }
    sleep 1
  done
  if ! grep -qa "^@@@ FLOW_DONE" run.out; then echo "Innovus stopped. See work/pnr/$name/run.out"; grep -a -m5 "ERROR" run.out; exit 1; fi
  report "$name"
}
report() {
  local r=$W/$1/rpt s h; echo "$1:"
  for k in 1_import 4_place 5_clock 6_route_before 7_finish; do
    f=$(ls "$r"/$k.summary.gz "$r"/$k"_all.summary.gz" 2>/dev/null | head -1)
    [ -n "$f" ] || f=$(ls "$r"/$k*.summary.gz 2>/dev/null | grep -v hold | grep -v before_ | head -1)
    h=$(ls "$r"/${k}_hold.summary.gz 2>/dev/null)
    [ -n "$f" ] && printf "  %-15s setup slack %7s ns (%s paths too slow)   hold slack %7s ns (%s)\n" $k $(slack "$f") $([ -n "$h" ] && slack "$h" || echo - -)
  done
  [ -f "$r/drc.rpt" ] && echo "  DRC: $(grep -hE 'No DRC|Total Violations' "$r/drc.rpt" | head -1)   antenna: $(grep -hE 'No Violations|Total number|violation' "$r/antenna.rpt" | tail -1)"
}
table() {
  printf "%-16s %9s %9s %9s %11s %7s %6s\n" run "setup ns" "hold ns" "density %" "wire um" cells DRC
  for n in "$@"; do r=$W/$n/rpt; [ -f "$r/summary.rpt" ] || { echo "$n: not finished"; continue; }
    w=$(awk -F: '/Total wire length/ {gsub(/[^0-9.]/,"",$2); print $2; exit}' "$r/summary.rpt")
    d=$(awk -F: '/Core Density #2/ {gsub(/[^0-9.]/,"",$2); print $2; exit}' "$r/summary.rpt")
    c=$(awk '/Cell Type +Instance Count/ {f=1} f && /^ *sky130_fd_sc_hd__/ {if ($1 !~ /fill|decap|tapvpwr/) n+=$2} f && /^#|^ *$/ {if (n) exit} END {print n}' "$r/summary.rpt")
    v=$(awk '/Total Violations/ {print $4} /No DRC violations/ {print 0}' "$r/drc.rpt" | head -1)
    printf "%-16s %9s %9s %9s %11s %7s %6s\n" "$n" "$(slack "$r/7_finish.summary.gz" | cut -d' ' -f1)" "$(slack "$r/7_finish_hold.summary.gz" | cut -d' ' -f1)" "$d" "$w" "$c" "$v"
  done
}
path() {
  local n=$1 st=7_finish h= k=1; shift
  for a in "$@"; do case $a in hold) h=_hold ;; [1-7]_*) st=$a ;; [1-7]) st=$a$(cd "$W/$n/db" && ls -d ${a}_*.enc.dat | sed 's/^.//; s/\.enc\.dat//') ;; *) k=$a ;; esac; done
  [ "$st" = 6_route ] && st=6_route_before
  local f=$W/$n/rpt/${st}_all$h.tarpt.gz; [ -f "$f" ] || { echo "There is no report $f"; exit 1; }
  zcat "$f" | awk -v k="$k" -F'|' '/^Path [0-9]/{if (++c > k) exit; print ""; print} /^(Endpoint|Beginpoint|Analysis View|Other End|[-+=] [A-Z]| +(Arrival|Slack) Time)/ {print "  " $0}
    /Timing Path:/ {t = 1; printf "\n  %-14s %-46s %8s %8s\n", "cell", "output pin", "delay", "arrival"} /Other End Path:/ {t = 0; print "  The clock path to the end point:"; t = 2}
    t && NF > 7 { for (i = 2; i <= NF; i++) gsub(/^ +| +$/, "", $i); if ($2 ~ /^(Pin|)$/) next
      if ($7 != "" && ($5 == "" || $6 + 0 > 0.01 || $6 + 0 < -0.01)) {p = $2; if (length(p) > 46) p = ".." substr(p, length(p) - 43); g = $5; sub(/sky130_fd_sc_hd__/, "", g); sub(/sky130_sram.*/, "RAM", g); printf "  %-14s %-46s %8s %8s\n", g, p, $6, $7} }'
}
case $1 in
  path) shift; path "$@" ;;
  run) shift; run "$@" ;;
  report) report "$2" ;;
  table) shift; table "$@" ;;
  open) cd "$W/$2" 2>/dev/null || { echo "There is no run $2"; exit 1; }
        s=$(stepfile "$2" | grep "^${3:-.}" | tail -1); [ -n "$s" ] || { echo "Saved steps:"; stepfile "$2"; exit 1; }
        [ -f design.sdc ] || exit 1
        d=dot4; [ -d "db/$s.enc.dat" ] && d=$(ls db/$s.enc.dat | sed -n 's/\.v\.gz$//p' | head -1)
        echo "restoreDesign db/$s.enc.dat $d; fit" > open.tcl; innovus -win -files open.tcl -log open ;;
  *) usage ;;
esac
