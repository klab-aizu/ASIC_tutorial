#!/bin/bash
# Place and route in batch mode
: "${TUT_ROOT:?Run: source scripts/setup/env.sh}"
mkdir -p "$TUT_ROOT/work/pnr"; cd "$TUT_ROOT/work/pnr"
innovus -nowin -batch -files "$TUT_ROOT/scripts/innovus/pnr.tcl" -log innovus > run.out 2>&1 < /dev/null
grep -q PNR_DONE run.out || { echo "Innovus failed. See work/pnr/run.out"; grep -m8 -E "ERROR" run.out; exit 1; }
for t in setup hold; do
  f=$(ls rpt/final_$t*.summary.gz | head -1)
  echo "$t slack (ns): $(zcat "$f" | awk -F'|' '/WNS/{gsub(/ /,"",$3); print $3}')"
done
grep -h "No DRC\|Violations Found\|Total Violations" rpt/drc.rpt rpt/antenna.rpt
echo "Layout: work/pnr/out/uart_sram.gds"
