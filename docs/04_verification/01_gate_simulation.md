# Simulate the finished netlist

The RTL simulation tested the Verilog you wrote. This one tests the gates that came out of Innovus, with the delays of the routed wires. The testbench is the same.

```bash
source scripts/setup/env.sh
scripts/sim/run_gate.sh
```

```
# RESULT: PASS (173 reply bytes checked)
```

It takes about ten seconds.

## What is different

`vlog` compiles `work/pnr/out/uart_sram.v` instead of the files in `design/rtl`, plus the Verilog models of the standard cells from the PDK. `vsim` then loads the delays:

```
-sdfmax /tb_uart_sram/dut=work/pnr/out/uart_sram.sdf
```

The SDF file comes from the slow corner and has a delay for every cell and wire. The cell models also check setup and hold times. If one is violated, the flip-flop goes to X, and the X usually spreads until the test fails.

## Messages you can ignore

`sim.log` has 182 warnings like this one:

```
Failed to find matching specify timing constraint for SETUPHOLD.
```

All of them are about the RAM. The SDF file has delays for it, but its Verilog model has nowhere to put them, so the RAM keeps the fixed 3 ns delay we saw in the waveforms. The option `-sdfnoerror` lets the simulation start anyway. If the warnings name a line that belongs to another cell, look into it.

The script also skips the model of `sky130_fd_sc_hd__lpflow_bleeder_1`. It doesn't compile in this version of the PDK, and our design doesn't use it.

## What it can't tell you

A simulation only covers the paths your testbench uses. The timing reports cover all of them, so a pass here does not replace them. It is good at finding mistakes in the constraints, such as a false path that was a real one.

Next: [DRC](02_drc.md)
