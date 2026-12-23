#!/bin/bash
# Simulate the chip with pads: "rtl", or "gate" for the routed netlist with delays.
# "gate +no_vddio" leaves the 3.3 V supply off, and the test must fail.
: "${TUT_ROOT:?Run: source scripts/setup/env.sh}"
MODE=${1:-rtl}; OUT=$TUT_ROOT/work/chip_pnr/out; D=$TUT_ROOT/work/chip_sim_$MODE${2#+}
rm -rf "$D"; mkdir -p "$D"; cd "$D"
vlib work > /dev/null
V="vlog -quiet -suppress 2892 +define+USE_POWER_PINS +define+CHIP -timescale 1ns/1ps"
FILES="$IO/verilog/sky130_fd_io.v $IO/verilog/sky130_ef_io.v $SRAM/verilog/$RAM_NAME.v $TUT_ROOT/design/tb/tb_uart_sram.v"
if [ "$MODE" = gate ]; then
  [ -f "$OUT/uart_sram_chip.sdf" ] || { echo "No routed netlist. Run scripts/chip/run_pnr.sh first"; exit 1; }
  V="$V +define+CHIP_GATE +define+SKY130_FD_SC_HD__LPFLOW_BLEEDER_1_V"
  FILES="$SC/verilog/primitives.v $SC/verilog/sky130_fd_sc_hd.v $FILES $TUT_ROOT/design/tb/pad_slice_stub.v $OUT/uart_sram_chip_pg.v"
  ARGS="-t 1ps -sdfmax /tb_uart_sram/dut=$OUT/uart_sram_chip.sdf -sdfnoerror"
else
  FILES="$FILES $TUT_ROOT/design/rtl/*.v $TUT_ROOT/design/chip/*.v"
fi
$V $FILES > compile.log 2>&1 || { grep -m5 Error compile.log; exit 1; }
vsim -c -voptargs=+acc $ARGS tb_uart_sram $2 -do "run -all; quit -f" > sim.log 2>&1 < /dev/null
grep "RESULT" sim.log || { tail -5 sim.log; exit 1; }
grep -q "RESULT: PASS" sim.log
