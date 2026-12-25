# How a simulator works

After this guide you know what ModelSim does between two clock edges, and why `=` and `<=` give different results.

## Compile, load, run

ModelSim works in three steps:

| Command | What it does |
|---|---|
| `vlib work` | creates a folder, the library, for compiled modules |
| `vlog file.v` | checks the syntax and compiles the modules into the library |
| `vsim tb` | connects the modules, starting from `tb`, and loads them for simulation |

![Compile, load, run](images/sim_steps.svg)

*Fig. 1. The three steps of ModelSim, and the errors that each step finds.*

A typing error shows up in `vlog`. A missing module or a wrong port name shows up in `vsim`, because that is when the modules are connected. If the RAM model isn't compiled, for example, `vlog` is happy and `vsim` stops with `Module 'sky130_sram_1kbyte_1rw1r_32x256_8' is not defined`.

After the design is loaded, `run 100 us` moves time forward.

## Events

A simulator doesn't calculate every signal at every moment. It keeps a list of events, such as "`clk` changes at 20 ns". When a signal changes, it runs the blocks that depend on that signal. These may change other signals, which starts more blocks, all at the same point in time. When nothing is left to do, it jumps to the next event.

![How the simulator goes from event to event](images/events.svg)

*Fig. 2. The loop inside a simulator. The inner loop takes no simulated time.*

This raises a question. On a clock edge all flip-flops change at once, but the simulator has to run them one after another. Does the order matter?

## An experiment with two shift registers

`design/labs/race.v` has two shift registers with three stages. They are identical except for the assignment:

```verilog
always @(posedge clk) begin a1 = d;  a2 = a1;  a3 = a2;  end    // blocking
always @(posedge clk) begin b1 <= d; b2 <= b1; b3 <= b2; end    // nonblocking
```

`d` goes to 1 at 12 ns, and the clock rises at 15, 25 and 35 ns. Write down what you expect for `a3` and `b3`, then run it:

```bash
cd ~/WORKSPACE/ASIC_tutorial          # or wherever your copy is
source scripts/setup/env.sh
mkdir -p work/sim_race && cd work/sim_race
vlib work
vlog $TUT_ROOT/design/labs/race.v
vsim -c race -do "run -all; quit -f"
```

```
time  d | a1 a2 a3 | b1 b2 b3
   0  0 |  0  0  0 |  0  0  0
  12  1 |  0  0  0 |  0  0  0
  15  1 |  1  1  1 |  1  0  0
  25  1 |  1  1  1 |  1  1  0
  35  1 |  1  1  1 |  1  1  1
```

The `a` version passes `d` through all three stages on one clock edge. That isn't a shift register.

`=` takes effect at once, so `a2 = a1` already sees the new `a1`. `<=` works in two parts: all right-hand sides are read first, and all left-hand sides are updated afterwards. That is how real flip-flops behave, because each one samples the value from before the edge.

![Blocking and nonblocking assignments on the same clock edge](images/race.svg)

*Fig. 3. The registers just after the first clock edge, with `d` = 1. (a) Blocking assignments: the 1 passes all three stages at once. (b) Nonblocking assignments: it moves by one stage per edge.*

Two rules follow from this:

- In a clocked block, use `<=`.
- In a combinational block (`always @*`), use `=`.

## X and Z

A signal can have four values. `0` and `1` are clear. `z` means nobody drives the wire. `x` means the simulator can't know the value: a register before reset, a RAM word nobody has written, or a wire with two drivers that disagree.

An `x` spreads, since `x + 1` is `x`. Don't try to make it disappear. Find the first signal that became `x`, because the cause is there.

Compare with `===` in a testbench. With `==`, comparing anything with `x` gives `x`, which counts as false, so `if (txd == 1'b0)` skips the error you were looking for. `===` treats `x` as a value of its own.

## What this simulation leaves out

RTL simulation has no gate delays. Every flip-flop switches exactly on the edge, and logic takes no time. It tells you whether the function is right, and says nothing about whether the circuit is fast enough. Timing comes in the [synthesis chapter](../02_synthesis/04_read_timing.md).

## Exercises

1. In the `a` block, reverse the order: `a3 = a2; a2 = a1; a1 = d;`. Does it work now? Is it a good solution?
2. Put the three blocking assignments into three separate `always` blocks. What can you say about the result?
3. `timescale 1ns/1ps` is at the top of the file. What do the two numbers mean?

<details>
<summary>Answers</summary>

1. It works, because every stage is read before it is overwritten. It is fragile, since the function now depends on the order of the lines.
2. Nothing for certain. Verilog doesn't define which block runs first, so another simulator can give another result. This is called a race.
3. `#1` means 1 ns, and times are rounded to 1 ps.

</details>

Next: [a first run in ModelSim](03_first_run.md)
