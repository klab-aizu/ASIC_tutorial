#!/bin/bash
# Simulate one pad in all its drive modes. "gui" opens the waveform.
: "${TUT_ROOT:?Run: source scripts/setup/env.sh}"
rm -rf "$TUT_ROOT/work/lab_pad"; mkdir -p "$TUT_ROOT/work/lab_pad"; cd "$TUT_ROOT/work/lab_pad" || exit 1
vlib work > /dev/null
vlog -quiet -suppress 2892 +define+USE_POWER_PINS -timescale 1ns/1ps "$IO/verilog/sky130_fd_io.v" "$IO/verilog/sky130_ef_io.v" \
  "$TUT_ROOT/design/labs/tb_pad.v" > compile.log 2>&1 || { grep -m5 Error compile.log; exit 1; }
if [ "$1" = gui ]; then
  vsim -gui -onfinish stop -voptargs=+acc tb_pad -do "add wave dm oe_n inp_dis out board_drives board pad in; run -all; wave zoom full; view wave"
else
  vsim -c -voptargs=+acc tb_pad -do "run -all; quit -f" 2> /dev/null < /dev/null | tee sim.log | grep -E "^# .*(OE_N|OUT|DM|PAD|  [01]{3} )" | sed 's/^# //'
fi
