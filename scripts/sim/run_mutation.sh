#!/bin/bash
# Break the design on purpose and check that the testbench notices. Every line must say FAIL.
: "${TUT_ROOT:?Run: source scripts/setup/env.sh}"
M=$(mktemp -d); trap 'rm -rf "$M"' EXIT
mut() { # name file sed-expression
  local d=$M/$1; mkdir -p "$d"; cp "$TUT_ROOT"/design/rtl/*.v "$d"; sed -i "$3" "$d/$2"
  cmp -s "$d/$2" "$TUT_ROOT/design/rtl/$2" && { echo "$1: the edit did not apply"; return; }
  cd "$d"; vlib work > /dev/null
  vlog -quiet -timescale 1ns/1ps ./*.v "$SRAM/verilog/$RAM_NAME.v" "$TUT_ROOT/design/tb/tb_uart_sram.v" > /dev/null
  echo "$1: $(timeout 100 vsim -c -quiet work.tb_uart_sram -do 'run -all; quit -f' < /dev/null | grep -oE 'RESULT: .*')"
}
mut byte_order   mem_ctrl.v  's/{rx_data, ram_din\[31:8\]}/{ram_din[23:0], rx_data}/' &
mut address_bit  uart_sram.v "s/\.addr0(ram_addr)/.addr0({1'b0,ram_addr[6:0]})/" &
mut never_writes mem_ctrl.v  's/ram_web <= !is_write/ram_web <= 1/' &
mut no_stop_check uart_rx.v  "s/else rx_err <= 1'b1;/else rx_err <= 1'b0;/" &
wait
