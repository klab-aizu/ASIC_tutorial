#!/bin/bash
# Place and route of the chip with pads
: "${TUT_ROOT:?Run: source scripts/setup/env.sh}"
mkdir -p "$TUT_ROOT/work/chip_pnr"; cd "$TUT_ROOT/work/chip_pnr"
innovus -nowin -batch -files "$TUT_ROOT/scripts/chip/pnr.tcl" -log innovus > run.out 2>&1 < /dev/null
grep -q "^PNR_DONE" run.out || { echo "Innovus failed. See work/chip_pnr/run.out"; grep "ERROR" run.out | grep -v IMPLF-24 | head -8; exit 1; }
for t in setup hold; do
  f=$(ls rpt/final_$t*.summary.gz | head -1)
  echo "$t slack (ns): $(zcat "$f" | awk -F'|' '/WNS/{gsub(/ /,"",$3); print $3}')"
done
grep -h "No DRC\|Violations Found\|Total Violations" rpt/drc.rpt rpt/antenna.rpt
echo "Layout: work/chip_pnr/out/uart_sram_chip.gds"
