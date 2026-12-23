#!/bin/bash
# Open a saved step in the Innovus window: open.sh 1_power | 2_place | 3_cts | 4_route
: "${TUT_ROOT:?Run: source scripts/setup/env.sh}"
cd "$TUT_ROOT/work/pnr" || exit 1
step=${1:-4_route}
[ -d "db/$step.enc.dat" ] || { echo "No saved step $step. Available:"; ls db | grep 'enc$'; exit 1; }
echo "restoreDesign db/$step.enc.dat uart_sram; fit" > open.tcl
innovus -win -files open.tcl -log open
