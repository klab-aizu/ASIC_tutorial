#!/bin/bash
# Change a few cells in the finished layout: eco.sh FILE
# FILE contains Innovus commands such as: ecoChangeCell -inst NAME -cell CELL
: "${TUT_ROOT:?Run: source scripts/setup/env.sh}"
[ -f "$1" ] || { echo "Usage: eco.sh FILE"; exit 1; }
export ECO_FILE=$(cd "$(dirname "$1")" && pwd)/$(basename "$1")
rm -rf "$TUT_ROOT/work/eco/out"; mkdir -p "$TUT_ROOT/work/eco"; cd "$TUT_ROOT/work/eco" || exit 1
innovus -nowin -batch -files "$TUT_ROOT/scripts/innovus/eco.tcl" -log innovus > run.out 2>&1 < /dev/null
grep -q "^ECO_DONE" run.out || { echo "Innovus failed. See work/eco/run.out"; grep -m5 "ERROR" run.out; exit 1; }
grep -h "No DRC\|Total Violations" rpt/drc.rpt
echo "New netlist and wires: work/eco/out"
