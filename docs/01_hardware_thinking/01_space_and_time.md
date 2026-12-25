# Session 1: space and time

After this session you can say what your code will become before you write it, and you know the first trade-off of every design: do it all at once, or do it step by step.

> **Before you start:** open a terminal and type `cd ~/WORKSPACE/rtl_design`, then `source scripts/setup/env.sh`. Type all commands of this session there. The files are in `labs/01_space_and_time/`. Open them in an editor next to this text.

You need the [Basics](../00_basics/01_first_circuit.md) for this: you should know what a `module`, `assign` and `always_ff` are, and have run ModelSim and Genus once. Here we look less at the language and more at the shape of the circuit.

## Four numbers

In C you add four numbers like this:

```c
sum = a + b + c + d;
```

A processor has an adder, and it uses it three times. Between the additions it fetches instructions and moves data around. The adder is there anyway, so nobody asks what it costs.

When you design a chip, nothing is there. You decide how many adders to build, you pay for each one with area, and all of them work all the time, whether you need the result or not.

![A processor adds step by step, a circuit adds in parallel](images/software_hardware.svg)

*Fig. 1. Adding four numbers. (a) A processor uses one adder three times. (b) A circuit can have three adders. The first two work at the same time.*

## Version 1: use space

`labs/01_space_and_time/sum4_space.sv` builds Fig. 1 (b):

```systemverilog
module sum4_space (
  input  logic [7:0] a, b, c, d,
  output logic [9:0] sum
);
  logic [8:0] left, right;

  assign left  = a + b;
  assign right = c + d;
  assign sum   = left + right;
endmodule
```

It looks like a small program, but it's a list of parts. Each `+` is an adder on the chip. `left` and `right` are bundles of nine wires. `assign` connects the output of an adder to a bundle, and the connection stays there forever.

A list of parts has no order. You can put the line with `sum` first, and the circuit is the same. In C you would have used `left` before it had a value. You can try this below.

## Version 2: use time

If the numbers arrive one after another, one adder is enough:

```systemverilog
module sum4_time (
  input  logic       clk,
  input  logic       start,   // 1 together with the first number
  input  logic [7:0] x,
  output logic [9:0] sum
);
  always_ff @(posedge clk)
    if (start) sum <= x;
    else       sum <= sum + x;
endmodule
```

Now something has to remember the sum so far. That is the job of a register: a row of flip-flops, one for each bit. A register copies its input to its output at the rising edge of the clock `clk`, and holds it until the next edge.

![Three adders, or one adder and a register](images/space_time.svg)

*Fig. 2. (a) The version in space has three adders and no memory. (b) The version in time has one adder, a register that keeps the sum, and a multiplexer that starts a new sum.*

Follow the loop in Fig. 2 (b). The register gives `sum` to the adder, the adder adds `x`, and the result waits at the input of the register. At the next clock edge it gets in, and the loop starts again.

![The sum grows at every clock edge](images/clock_steps.svg)

*Fig. 3. `x` changes between the edges. At each edge the register takes the output of the adder.*

## Watch both

This command simulates the two circuits with the same four numbers, 10, 20, 30 and 40. Run it:

```bash
scripts/sim.sh labs/01_space_and_time/tb_sum4.sv
```

```
time     x  start | sum_time   sum_space
20 ns   10    1   |    10        100
30 ns   20    0   |    30        100
40 ns   30    0   |    60        100
50 ns   40    0   |   100        100
RESULT: PASS
```

`sum_space` is 100 from the start. `sum_time` gets there after four clock edges.

Now look at the same thing as waves. Run the command with `gui` at the end:

```bash
scripts/sim.sh labs/01_space_and_time/tb_sum4.sv gui
```

The signals are already in the window. Click on the tab `Wave`, press `f`, and find the four rising edges of `clk`:

![Waveform of both circuits](images/two_sums.png)

*Fig. 4. ModelSim shows the two circuits. `sum_time` has no value before the first edge, because nobody knows what is in a register until something is written to it.*

**Try it.** Close ModelSim. Open `labs/01_space_and_time/sum4_space.sv`, move the line `assign sum = left + right;` above the other two `assign` lines, save, and run the first command again. The table is the same. The order doesn't matter.

## What do they cost

You would expect the second version to be much smaller. It has a third of the adders. Write down a guess, then synthesize both:

```bash
scripts/synth.sh labs/01_space_and_time/sum4_space.sv labs/01_space_and_time/sum4_time.sv
```

```
design             param    limit ns   area um2   delay ns   cells    FFs
sum4_space         -              10        465       9.04      24      0
sum4_time          -              10        463       7.32      39     10
```

They are the same size. The register takes 200 of the 463 square microns. In this library, a flip-flop for one bit is exactly as large as an adder for one bit, 20 square microns each. (The one in Basics 4 had 28.8, because it has a reset as well.) The multiplexer costs something as well. Reusing the adder saved two adders and spent the same area on the machinery for reusing it.

So was it pointless? For four numbers, yes. For a hundred numbers, the first version needs 99 adders, while the second one stays as it is, with a few more bits in the sum. Reuse pays when the thing you reuse is large, or when you reuse it many times. A multiplier is worth sharing early, an adder late.

| | Space | Time |
|---|---|---|
| Adders for N numbers | N - 1 | 1 |
| Clock cycles for one sum | 1 | N |
| New sum can start | every cycle | every N cycles |
| Numbers arrive | all together | one per cycle |

The last row often decides. If the numbers come from a memory that gives you one per cycle, 99 adders would only wait for it.

## Everything happens at the same edge

One more experiment. In C, swapping two variables needs a third one:

```c
t = a;  a = b;  b = t;
```

In hardware, two registers can swap directly:

```systemverilog
a <= b;
b <= a;
```

![Two registers in a ring](images/swap_registers.svg)

*Fig. 5. Each register is connected to the input of the other. At the clock edge both take what they see.*

Both registers look at their inputs at the same moment, and at this moment both outputs still have the old values. Run it and look at the two values before and after the clock edge:

```bash
scripts/sim.sh labs/01_space_and_time/swap.sv
```

The arrow `<=` means "at the edge, take this". We come back to it in session 6.

## Three questions before you write code

From now on, ask these for every design:

1. **What do I have to compute?** Count the operations.
2. **When do the inputs arrive, and when is the result needed?** That gives you the number of cycles.
3. **What can I reuse?** Operations divided by cycles is the least number of units you need.

For `sum4`: three additions. If you have one cycle, you need three adders. If you have four cycles, one is enough.

## Exercises

If you haven't done one yet, [Basics 5](../00_basics/05_an_exercise.md) shows how an exercise works. All commands are typed in the folder `rtl_design`.

### Exercise 1: count the units (on paper)

A circuit computes `y = (a + b) * (c + d)`. The four inputs arrive together. Answer these three questions with a pencil, no tool is needed:

1. A new `y` has to come out in every clock cycle. How many adders and how many multipliers do you need?
2. You have two clock cycles for each `y`. How many do you need now, if you reuse as much as possible?
3. In the second case, which value has to be remembered from the first cycle to the second?

<details>
<summary>Solution</summary>

1. Two adders and one multiplier.
2. One adder, which does `a + b` in the first cycle and `c + d` in the second, and one multiplier. The multiplier is used only once in both cases, so there's nothing to share.
3. The sum `a + b`, in a register.

The version with one adder also needs two multiplexers that choose the inputs of the adder. Register and multiplexers together are as large as the adder you saved, so for 8-bit numbers you wouldn't do it.

</details>

### Exercise 2: add eight numbers at the same time

**What to build.** Eight inputs `a` to `h` with 8 bits each, and one output `sum` with 11 bits. The sum is always there, without a clock, like in `sum4_space`. For example, if all inputs are 10, `sum` is 80.

**Before you write**, draw the adders. Try to arrange them so that no number passes through more than three.

**File:** `labs/01_space_and_time/ex/sum8_space.sv`. Replace the line with `TODO`.

**Run:**

```bash
scripts/sim.sh labs/01_space_and_time/ex/sum8_space.sv
```

**Done when** the last line is `RESULT: PASS`. The test tries 1000 sums.

<details>
<summary>Hint</summary>

Do it like `sum4_space`, with one more level. First four sums of two numbers, then two sums of those, then one. Each level needs one bit more than the one before: 9, 10 and 11 bits.

</details>

<details>
<summary>Solution</summary>

```systemverilog
// labs/01_space_and_time/ex/sum8_space.sv
module sum8_space (
  input  logic [7:0]  a, b, c, d, e, f, g, h,
  output logic [10:0] sum
);
  logic [8:0] s1, s2, s3, s4;
  logic [9:0] t1, t2;

  assign s1  = a + b;
  assign s2  = c + d;
  assign s3  = e + f;
  assign s4  = g + h;
  assign t1  = s1 + s2;
  assign t2  = s3 + s4;
  assign sum = t1 + t2;
endmodule
```

Every number passes through three adders. In a chain (`a + b`, then `+ c`, and so on) the first two would pass through seven.

</details>

### Exercise 3: the largest number so far

**What to build.** A circuit with a clock. In every clock cycle a new number `x` arrives. The output `max` is the largest one that has arrived since `start` was 1. When `start` is 1, a new series begins, and `max` becomes `x`, whatever it was before.

| clock edge | `start` | `x` | `max` after the edge |
|---|---|---|---|
| 1 | 1 | 5 | 5 |
| 2 | 0 | 9 | 9 |
| 3 | 0 | 7 | 9 |
| 4 | 1 | 3 | 3 |

**File:** `labs/01_space_and_time/ex/running_max.sv`. Change the block under the `TODO`.

**Run:**

```bash
scripts/sim.sh labs/01_space_and_time/ex/running_max.sv
```

**Done when** the last line is `RESULT: PASS`. The test runs for 1000 cycles.

<details>
<summary>Hint</summary>

Start from `sum4_time`. There, the register gets a new value in every cycle. Here it should get `x` only in some cycles. In which ones? In `always_ff`, a register that isn't written keeps its value, so you don't need an `else`. `x > max` compares two numbers, and `||` means "or".

</details>

<details>
<summary>Solution</summary>

```systemverilog
// labs/01_space_and_time/ex/running_max.sv
module running_max (
  input  logic       clk,
  input  logic       start,
  input  logic [7:0] x,
  output logic [7:0] max
);
  always_ff @(posedge clk)
    if (start || x > max) max <= x;
endmodule
```

The circuit has three parts: a comparator, a register, and a multiplexer that keeps the old value or takes the new one.

</details>

Next: [session 2, combinational logic](02_combinational.md)
