#!/bin/bash
# RTL simulation in batch mode. Add "gui" to open ModelSim instead.
# +tbit=8500 changes the bit time of the PC in ns (default 8680).
set -e
: "${TUT_ROOT:?Run: source scripts/setup/env.sh}"
ARGS=; for a in "$@"; do case $a in +*) ARGS="$ARGS $a";; gui) GUI=1;; esac; done
mkdir -p "$TUT_ROOT/work/sim_rtl"; cd "$TUT_ROOT/work/sim_rtl"
[ -d work ] || vlib work
vlog -quiet -timescale 1ns/1ps "$TUT_ROOT"/design/rtl/*.v "$SRAM/verilog/$RAM_NAME.v" "$TUT_ROOT/design/tb/tb_uart_sram.v"
if [ -n "$GUI" ]; then
  vsim -onfinish stop -voptargs=+acc -gui work.tb_uart_sram $ARGS -do "$TUT_ROOT/scripts/sim/wave.do"
else
  vsim -c -quiet work.tb_uart_sram $ARGS -do "run -all; quit -f" | tee sim.log
  grep -q "RESULT: PASS" sim.log
fi
