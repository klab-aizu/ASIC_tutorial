#!/bin/bash
# Run the normal test on a design with a bug in the receiver. Add "gui" to open ModelSim.
# +tbit=8800 changes the bit time of the PC in ns (default 8680).
: "${TUT_ROOT:?Run: source scripts/setup/env.sh}"
ARGS=; for a in "$@"; do case $a in +*) ARGS="$ARGS $a";; gui) GUI=1;; esac; done
D=$TUT_ROOT/design; mkdir -p "$TUT_ROOT/work/sim_debug"; cd "$TUT_ROOT/work/sim_debug" || exit 1
[ -d work ] || vlib work > /dev/null
vlog -quiet -timescale 1ns/1ps "$D"/rtl/{uart_tx,mem_ctrl,uart_sram}.v "$D/labs/uart_rx_bug.v" \
     "$SRAM/verilog/$RAM_NAME.v" "$D/tb/tb_uart_sram.v" || exit 1
if [ -n "$GUI" ]; then
  vsim -onfinish stop -voptargs=+acc -gui work.tb_uart_sram $ARGS
else
  vsim -c -quiet work.tb_uart_sram $ARGS -do "run -all; quit -f" > sim.log < /dev/null
  grep -m6 -E "ERROR|got" sim.log; grep "RESULT" sim.log
fi
