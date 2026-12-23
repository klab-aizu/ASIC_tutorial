#!/bin/bash
# Make a layout or netlist with planted errors: lab.sh drc | lvs1 | lvs2 | lvs3 | lvs4
: "${TUT_ROOT:?Run: source scripts/setup/env.sh}"
P=$TUT_ROOT/work/pnr/out; D=$TUT_ROOT/work/labs; mkdir -p "$D"; cd "$D"
export LAB=$1 GDS=$P/uart_sram.gds OUT=$D/$1.gds
case $1 in
  drc|lvs1|lvs2)
    QT_QPA_PLATFORM=offscreen klayout -b -r "$TUT_ROOT/scripts/verify/lab.py" > lab.log 2>&1
    grep -q LAB_DONE lab.log || { cat lab.log; exit 1; }
    cp "$P/uart_sram_pg.v" "$1.v" ;;
  lvs3) cp "$GDS" "$OUT"; sed '0,/sky130_fd_sc_hd__nor2_1 /s//sky130_fd_sc_hd__nand2_1 /' "$P/uart_sram_pg.v" > "$1.v" ;;
  lvs4) cp "$GDS" "$OUT"; # swap two address wires at the RAM
        awk '/\.addr0\(\{/ { n = 1 } n { line[n++] = $0; if (/\}\)/) { t = line[3]; line[3] = line[6]; line[6] = t; for (i = 1; i < n; i++) print line[i]; n = 0 }; next } { print }' "$P/uart_sram_pg.v" > "$1.v" ;;
  *) echo "Usage: lab.sh drc | lvs1 | lvs2 | lvs3 | lvs4"; exit 1 ;;
esac
if [ "$1" = drc ]; then
  echo "Layout: work/labs/drc.gds"
else
  export NETLIST=$D/$1.v GDS=$OUT DIR=$D/$1
  "$TUT_ROOT/scripts/verify/run_lvs.sh"
  echo "Layout: work/labs/$1.gds   Netlist: work/labs/$1.v   Report: work/labs/$1/lvs.rpt"
fi
