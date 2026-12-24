#!/bin/bash
# Open the chip in the Innovus window:
#   open.sh empty        netlist and die only, no pads placed
#   open.sh ring         with the pad ring from padring.tcl
#   open.sh 1_power | 2_place | 3_cts | 4_route    a saved step of run_pnr.sh
: "${TUT_ROOT:?Run: source scripts/setup/env.sh}"
S=$TUT_ROOT/scripts/chip; step=${1:-4_route}
case $step in
  empty|ring)
    [ -f "$TUT_ROOT/work/chip_syn/out/uart_sram_chip.v" ] || { echo "Run scripts/chip/run_synth.sh first"; exit 1; }
    mkdir -p "$TUT_ROOT/work/chip_manual"; cd "$TUT_ROOT/work/chip_manual" || exit 1
    F="$S/init.tcl"; [ $step = ring ] && F="$F $S/padring.tcl"
    echo fit > fit.tcl; innovus -win -files "$F fit.tcl" -log open ;;
  *)
    cd "$TUT_ROOT/work/chip_pnr" || exit 1
    [ -d "db/$step.enc.dat" ] || { echo "No saved step $step. Available:"; ls db | grep 'enc$'; exit 1; }
    echo "restoreDesign db/$step.enc.dat uart_sram_chip; fit" > open.tcl
    innovus -win -files open.tcl -log open ;;
esac
