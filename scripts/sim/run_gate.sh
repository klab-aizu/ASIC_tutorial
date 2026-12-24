#!/bin/bash
# Simulate the routed netlist with the delays from Innovus. Add "saif" to record the
# switching activity for PrimeTime, "gui" to open ModelSim, or +tck=N for another clock period in ns.
# DIR=folder simulates another netlist, SIM=folder puts the results somewhere else.
: "${TUT_ROOT:?Run: source scripts/setup/env.sh}"
OUT=${DIR:-$TUT_ROOT/work/pnr/out}; W=${SIM:-$TUT_ROOT/work/sim_gate}
ARGS=; for a in "$@"; do case $a in +*) ARGS="$ARGS $a";; gui) GUI=1;; saif) SAIF=1;; esac; done
[ -f "$OUT/uart_sram.sdf" ] || { echo "No routed netlist. Run scripts/innovus/run.sh first"; exit 1; }
mkdir -p "$W"; cd "$W" || exit 1; rm -rf work sim.log uart_sram.saif
vlib work > /dev/null
# The define skips one cell model that does not compile (we do not use that cell)
vlog -quiet -suppress 2892 +define+SKY130_FD_SC_HD__LPFLOW_BLEEDER_1_V -timescale 1ns/1ps \
     "$SC/verilog/primitives.v" "$SC/verilog/sky130_fd_sc_hd.v" "$SRAM/verilog/$RAM_NAME.v" \
     "$OUT/uart_sram.v" "$TUT_ROOT/design/tb/tb_uart_sram.v" > compile.log 2>&1 || { grep -m5 Error compile.log; exit 1; }
RUN="run -all; quit -f"
[ -n "$SAIF" ] && RUN="power add -r /tb_uart_sram/dut/*; onfinish stop; run -all; power report -all -bsaif uart_sram.saif; quit -f"
OPT="-t 1ps -voptargs=+acc -sdfmax /tb_uart_sram/dut=$OUT/uart_sram.sdf -sdfnoerror tb_uart_sram $ARGS"
[ -n "$GUI" ] && { vsim -gui -onfinish stop $OPT -do "$TUT_ROOT/scripts/sim/${WAVE:-wave_gate.do}"; exit; }
vsim -c $OPT -do "$RUN" > sim.log 2>&1 < /dev/null
grep "RESULT" sim.log || { tail -5 sim.log; exit 1; }
