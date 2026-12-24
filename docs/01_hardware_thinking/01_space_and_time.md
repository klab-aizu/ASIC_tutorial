# Session 1: space and time

After this session you can say what your code will become before you write it, and you know the first trade-off of every design: do it all at once, or do it step by step.

You will read SystemVerilog here before you can write it. That's fine. Look at the shape of the circuit, and leave the syntax for session 2.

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

A list of parts has no order. Move the line with `sum` to the top and simulate again: the result is the same. In C you would have used `left` before it had a value.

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

`sum_space` is 100 from the start. `sum_time` gets there after four clock edges. Add `gui` to the command to see it as waves:

![Waveform of both circuits](images/two_sums.png)

*Fig. 4. ModelSim shows the two circuits. `sum_time` has no value before the first edge, because nobody knows what is in a register until something is written to it.*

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

They are the same size. The register takes 200 of the 463 square microns. In this library, a flip-flop for one bit is exactly as large as an adder for one bit, 20 square microns each. The multiplexer costs something as well. Reusing the adder saved two adders and spent the same area on the machinery for reusing it.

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

Both registers look at their inputs at the same moment, and at this moment both outputs still have the old values. You ran this in the setup guide: `scripts/sim.sh labs/01_space_and_time/swap.sv`. The arrow `<=` means "at the edge, take this". We come back to it in session 6.

## Three questions before you write code

From now on, ask these for every design:

1. **What do I have to compute?** Count the operations.
2. **When do the inputs arrive, and when is the result needed?** That gives you the number of cycles.
3. **What can I reuse?** Operations divided by cycles is the least number of units you need.

For `sum4`: three additions. If you have one cycle, you need three adders. If you have four cycles, one is enough.

## Exercises

1. On paper: a circuit computes `y = (a + b) * (c + d)`. How many adders and multipliers does it need if a new `y` has to come out in every cycle? And if you have two cycles for each `y`? What must be remembered in between?
2. `ex/sum8_space.sv`: add eight numbers at the same time. Draw it first. How many adders does a number pass through on its way to the output? Check with `scripts/sim.sh labs/01_space_and_time/ex/sum8_space.sv`.
3. `ex/running_max.sv`: one number arrives in each cycle. The output is the largest one since `start`. You can compare with `x > max`. Which parts does your circuit have?

<details>
<summary>Solutions</summary>

1. With one cycle you need two adders and one multiplier. With two cycles, one adder can do `a + b` first and `c + d` second. The first sum has to be stored in a register, and two multiplexers choose the inputs of the adder. For 8-bit numbers this is as large as a second adder, so you wouldn't do it. The multiplier is used only once in both cases, so there is nothing to share.

2. Arranged as a tree, every number passes through three adders. In a chain (`a + b`, then `+ c`, and so on) the first two numbers would pass through seven.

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

3. A comparator, a register, and a multiplexer that keeps the old value or takes the new one. If neither condition is true, nothing is written and the register holds its value.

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

</details>

Next: [session 2, combinational logic](02_combinational.md)
