# Simulate the finished netlist

After this guide you can see real gate delays in a waveform, and you know how a setup violation looks in a simulation.

The RTL simulation tested the Verilog you wrote. This one tests the gates that came out of Innovus, with the delays of the routed wires. The testbench is the same.

```bash
cd ~/WORKSPACE/ASIC_tutorial          # or wherever your copy is
source scripts/setup/env.sh
scripts/sim/run_gate.sh
```

```
# RESULT: PASS (173 reply bytes checked)
```

## What is different

| | RTL simulation | Gate-level simulation |
|---|---|---|
| design | `design/rtl/*.v` | `work/pnr/out/uart_sram.v` |
| cells | none | Verilog models of the standard cells |
| delays | none | `uart_sram.sdf`, one for every cell and wire |
| setup and hold | not checked | checked at every flip-flop |

Look at an entry in the SDF file:

```bash
grep -m1 -A12 "dfrtp_1" work/pnr/out/uart_sram.sdf
```

`IOPATH` lines give the delay from one pin of the cell to another. There are separate values for a rising and a falling output.

![The delays between the clock pin and the output of s1](images/gate_delays.svg)

*Fig. 1. The way from the clock pin to the output of `s1`, and its delays.*

## See the delays

```bash
scripts/sim/run_gate.sh gui
```

The script adds the interesting signals and runs for 1160 µs. Zoom in on the start of the first byte, by typing in the transcript:

```
wave zoom range 202ns 236ns
```

![The clock and the two flip-flops that catch rxd](images/clk_to_q.png)

`s1` and `s2` are the two flip-flops that catch `rxd`. Follow the clock edge at 210 ns:

| Event | Time (ns) | Delay (ns) |
|---|---|---|
| `clk` rises at the pin | 210.000 | |
| `s1_CLK` rises | 210.275 | 0.275, the clock tree |
| `s1_Q` falls | 211.122 | 0.847, the flip-flop |

In the RTL simulation all of this happened at 210 ns. The 0.275 ns lies inside the range you read in the [skew report](../03_place_and_route/05_clock_tree.md), 0.254 to 0.292 ns.

Now look at the first read from the RAM:

```
wave zoom range 777145ns 777195ns
```

![A read from the RAM](images/ram_read.png)

The RAM takes the address at a rising edge and starts to read at the falling edge that follows, at 777180.281 ns. The data arrives 3 ns later. The flip-flops in the controller must store it at the next rising edge, before the RAM model takes it away again.

## Run the clock too fast

The testbench accepts another clock period. The bit time of the UART changes with it, so only the speed of the logic matters.

```bash
scripts/sim/run_gate.sh +tck=10
scripts/sim/run_gate.sh +tck=9
```

With 10 ns it passes. With 9 ns it fails, and that run takes several minutes because the testbench waits a long time for replies that never come. Press Ctrl+C when you have seen enough, and look at the first error:

```bash
grep -m1 -A1 "setup" work/sim_gate/sim.log
```

```
** Error: $setup( negedge D &&& cond0:349735554 ps, posedge CLK &&& cond0:349735766 ps, 276 ps );
   Time: 349735766 ps  Iteration: 2  Process: /tb_uart_sram/dut/u_ctrl/\out_reg[4] ...
```

Read it from left to right. `D` changed at 349735.554 ns. The clock came at 349735.766 ns, only 212 ps later. The flip-flop needs 276 ps.

![The setup window of the flip-flop, and the moment D changed](images/setup_window.svg)

*Fig. 2. The setup violation. `D` changes 212 ps before the clock edge, inside the setup time of 276 ps (hatched). The model sets `Q` to X.*

![D changes too late, and Q becomes unknown](images/setup_violation.png)

In the waveform, `D` settles just before the yellow cursor, and after the clock edge `Q` turns red. The model gives up and outputs X, because a real flip-flop could store either value here. Shortly afterwards the testbench reports:

```
ERROR: wrong reply
   got Xf, expected ef
```

You can follow the X from the violated flip-flop to the wrong byte. This is how you read most failures in a gate-level simulation: find the first violation, and ignore everything after it.

## Messages you can ignore

`sim.log` has 182 warnings like this one:

```
Failed to find matching specify timing constraint for SETUPHOLD.
```

All of them are about the RAM. The SDF file has delays for it, but its Verilog model has nowhere to put them, so the RAM keeps its fixed 3 ns delay. If the warnings name a line that belongs to another cell, look into it.

## What it can't tell you

A simulation only covers the paths your testbench uses, and only one corner. The timing reports cover all paths. A gate-level simulation is good at finding mistakes in the constraints, such as a false path that was a real one, and flip-flops without a reset.

## Exercises

1. The timing report said that this path has 7.800 ns of slack with a period of 20 ns. The path only has half a period, from the falling edge to the next rising edge. Down to which clock period should this path work?
2. The simulation already fails at 9 ns. Why so much earlier? Compare the delay of the RAM in the [timing report](../02_synthesis/04_read_timing.md) with the one in the waveform.
3. Try to find the exact limit in the simulation. Is it where you expect it?

<details>
<summary>Answers</summary>

1. Half a period can shrink from 10 ns to 10 - 7.8 = 2.2 ns, so for this path the period could go down to 4.4 ns. Other paths give up earlier, at about 6.5 ns. The [timing chapter](../05_timing_power/04_fix_a_violation.md) finds them.
2. The timing library gives the RAM about 0.37 ns, and its Verilog model has a fixed 3 ns. The difference is 2.63 ns. The model is a simple one and doesn't know the real speed.
3. In 2.2 ns there are 0.25 ns of clock uncertainty, which the simulation doesn't have. So half a period needs 2.2 - 0.25 + 2.63 = 4.58 ns, and the limit should be about 9.16 ns. We get violations at 9.1 ns and none at 9.2 ns.

</details>

Next: [look inside the GDS file](02_inside_the_gds.md)
