#!/bin/bash
# Run the test and measure which parts of the design it used. Add "gui" to look at the result in ModelSim.
: "${TUT_ROOT:?Run: source scripts/setup/env.sh}"
mkdir -p "$TUT_ROOT/work/sim_cov"; cd "$TUT_ROOT/work/sim_cov" || exit 1
[ -d work ] || vlib work > /dev/null
# Collect coverage for our own files only
vlog -quiet -timescale 1ns/1ps +cover=bcesft "$TUT_ROOT"/design/rtl/*.v || exit 1
vlog -quiet -timescale 1ns/1ps "$SRAM/verilog/$RAM_NAME.v" "$TUT_ROOT/design/tb/tb_uart_sram.v" || exit 1
vsim -c -quiet -coverage work.tb_uart_sram -do "coverage save -onexit cov.ucdb; run -all; quit -f" > sim.log < /dev/null
grep "RESULT" sim.log
vcover report cov.ucdb > summary.txt
vcover report -details -zeros cov.ucdb > missed.txt
[ "$1" = gui ] && vsim -gui -viewcov cov.ucdb
echo "Reports are in work/sim_cov: summary.txt and missed.txt"
