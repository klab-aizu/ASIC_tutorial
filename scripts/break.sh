#!/bin/bash
# Make faulty input files for session 3: break.sh 1 | 2 | 3 | 4. Then run what it prints.
# Try to find the mistakes with the reports before you read on.
: "${TUT_ROOT:?Run: source scripts/setup/env.sh}"
S=$TUT_ROOT/design/dot4; D=$TUT_ROOT/work/broken; mkdir -p "$D"; cd "$D" || exit 1
cp "$S/dot4.v" "in$1.v"; cp "$S/dot4.sdc" "in$1.sdc"
case $1 in
  1) sed -i '0,/sky130_fd_sc_hd__nand2_1 /s//sky130_fd_sc_hd__nand2_3 /' in1.v ;;
  2) awk '/u_ram_x ?\(/ { r = 1 } r && /\.csb0/ { sub(/\.csb0 *\([^)]*\), */, ""); r = 0 } { print }' "$S/dot4.v" > in2.v ;;
  3) sed -i 's/get_ports clk\]$/get_ports clock]/' in3.sdc ;;
  4) sed -i '/^set_input_delay/d; s/-period 10/-period 1/' in4.sdc ;;
  *) sed -n '2,3s/^# //p' "$0"; exit 1 ;;
esac
echo "Now run: pnr.sh run broken$1 to=1 netlist=work/broken/in$1.v sdc=work/broken/in$1.sdc"
