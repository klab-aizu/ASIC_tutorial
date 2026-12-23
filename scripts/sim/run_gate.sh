#!/bin/bash
# Simulate the routed netlist with the delays from Innovus. Add "saif" to record the
# switching activity for PrimeTime, "gui" to open ModelSim, or +tck=N for another clock period in ns.
: "${TUT_ROOT:?Run: source scripts/setup/env.sh}"
OUT=$TUT_ROOT/work/pnr/out
ARGS=; for a in "$@"; do case $a in +*) ARGS="$ARGS $a";; gui) GUI=1;; saif) SAIF=1;; esac; done
[ -f "$OUT/uart_sram.sdf" ] || { echo "No routed netlist. Run scripts/innovus/run.sh first"; exit 1; }
rm -rf "$TUT_ROOT/work/sim_gate"; mkdir -p "$TUT_ROOT/work/sim_gate"; cd "$TUT_ROOT/work/sim_gate"
vlib work > /dev/null
# The define skips one cell model that does not compile (we do not use that cell)
vlog -quiet -suppress 2892 +define+SKY130_FD_SC_HD__LPFLOW_BLEEDER_1_V -timescale 1ns/1ps \
     "$SC/verilog/primitives.v" "$SC/verilog/sky130_fd_sc_hd.v" "$SRAM/verilog/$RAM_NAME.v" \
     "$OUT/uart_sram.v" "$TUT_ROOT/design/tb/tb_uart_sram.v" > compile.log 2>&1 || { grep -m5 Error compile.log; exit 1; }
RUN="run -all; quit -f"
[ -n "$SAIF" ] && RUN="power add -r /tb_uart_sram/dut/*; onfinish stop; run -all; power report -all -bsaif uart_sram.saif; quit -f"
OPT="-t 1ps -voptargs=+acc -sdfmax /tb_uart_sram/dut=$OUT/uart_sram.sdf -sdfnoerror tb_uart_sram $ARGS"
[ -n "$GUI" ] && { vsim -gui -onfinish stop $OPT -do "$TUT_ROOT/scripts/sim/wave_gate.do"; exit; }
vsim -c $OPT -do "$RUN" > sim.log 2>&1 < /dev/null
grep "RESULT" sim.log || { tail -5 sim.log; exit 1; }
