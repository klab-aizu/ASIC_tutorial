#!/bin/bash
# Take spacer cells out of the pad ring of the finished chip and run LVS:
#   ring_lab.sh one     one spacer missing, 1 um wide
#   ring_lab.sh two     two spacers missing, on opposite sides of the chip
: "${TUT_ROOT:?Run: source scripts/setup/env.sh}"
case $1 in one) SPOTS="286.5,880" ;; two) SPOTS="286.5,880 104,214" ;; *) sed -n '2,4s/^# //p' "$0"; exit 1 ;; esac
export SPOTS GDS=$TUT_ROOT/work/chip_pnr/out/uart_sram_chip.gds OUTGDS=$TUT_ROOT/work/labs/ring_$1.gds
mkdir -p "$TUT_ROOT/work/labs"
QT_QPA_PLATFORM=offscreen klayout -b -r "$TUT_ROOT/scripts/chip/ring_lab.py" || exit 1
GDS=$OUTGDS W=$TUT_ROOT/work/labs/ring_$1 "$TUT_ROOT/scripts/chip/run_verify.sh" lvs
echo "Report: work/labs/ring_$1/lvs.rpt"
