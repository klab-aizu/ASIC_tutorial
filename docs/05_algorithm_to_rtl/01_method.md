# Session 20: from algorithm to RTL

After this session you have a method for turning a formula or a program into a circuit, and you know what to decide in each step.

> **Before you start:** open a terminal and type `cd ~/WORKSPACE/rtl_design`, then `source scripts/setup/env.sh`. Type all commands of this session there. The files are in `labs/20_method/`. Open them in an editor next to this text.

Until now, somebody else chose the algorithm for you, and it was already in a shape that fits hardware. In a job you get something different: a paper, a formula, or a Python script that a colleague wrote. It works on a computer with real numbers and gigabytes of memory. You have to make a chip out of it.

This part of the course is about the way between the two. You do it in seven steps.

![Seven steps from the model to the comparison](images/method.svg)

*Fig. 1. The method. Nobody gets through it in one go. After step 7 you know more than before, and you go back.*

Our example for all seven steps: a microphone chip wants to know if somebody is speaking. In silence the samples hardly change, and with a voice they change a lot. The usual number for "how much do they change" is the variance. For 16 samples x[0] to x[15] with 8 bits each, the textbook says:

- mean = (x[0] + x[1] + ... + x[15]) / 16
- variance = ((x[0] - mean)² + (x[1] - mean)² + ... + (x[15] - mean)²) / 16

## Step 1: write a model

Write the algorithm in the easiest language you know, and don't think about hardware. The model has two jobs. It tells you what the right answer is, and it lets you try ideas in minutes that would take days in RTL.

Open `labs/20_method/model.py`. The function `exact` is the textbook formula, word by word.

Now look for trouble before you draw anything. This formula needs the mean before it can start with the variance, but the mean is known only after the last sample. So the circuit would have to keep all 16 samples and go through them a second time. It would also need numbers with fractions, because the mean of 16 whole numbers isn't always whole.

This is the moment to change the algorithm. If you multiply the squares out, you get the same value in another form:

variance = (16 · s2 - s1²) / 256, with s1 = the sum of all x and s2 = the sum of all x²

Now each sample is needed once and can be forgotten. Both sums are whole numbers, and the only divisions are by 16 and 256, which are shifts.

A change like this saves more than all the optimizing that comes later. So look for it first: can I go through the data only once? Can I avoid a division? Is something calculated twice?

## Step 2: decide the bits

Python has numbers of any size. In hardware each bit costs area, so ask two questions for each variable.

**How large can it get?** Take the worst case. s1 is at most 16 · 255 = 4080, which needs 12 bits. s2 is at most 16 · 255² = 1040400, which needs 20 bits. If you work with random numbers only, you won't see the worst case, so calculate it.

**How exact must it be?** Here you try things in the model. It has three versions besides the exact one:

| function | idea |
|---|---|
| `rounded_mean` | the textbook formula, but the mean is rounded to a whole number |
| `two_sums` | s1 and s2, all bits, rounded at the very end |
| `short_squares` | the same, but the lowest 4 bits of each square are thrown away to save flip-flops |

Guess which one is the worst. Then run the model (on some systems the command is called `python3`):

```bash
python labs/20_method/model.py
```

```
largest error in 20000 blocks
  rounded_mean     0.93
  two_sums         0.50
  short_squares    7.25
largest s1: 4080, largest s2: 1040400
```

(The blocks are random, and other versions of Python draw other numbers. With Python 2 we got 7.56 in the third line.)

`two_sums` is only wrong by the rounding at the end, and 0.5 is the best that a whole number can do. `short_squares` looks harmless, since 4 bits of 16 aren't much. But the errors of 16 squares add up, and then a large number is subtracted from another large number. The difference is small, and the error is still there in full size. Keep this rule: **round late, and never before a subtraction of two similar numbers.**

We take `two_sums`.

## Step 3: count

Draw what depends on what. Forget cycles and registers for now.

![The operations and their order](images/stats_graph.svg)

*Fig. 2. The dataflow graph. An arrow means: this result is needed there.*

Then make a list of the expensive operations and how often they happen:

| operation | how often in 16 samples | size |
|---|---|---|
| x · x | 16 | 8 × 8 bits |
| s1 · s1 | 1 | 12 × 12 bits |
| additions for s1 and s2 | 16 each | 12 and 20 bits |
| the last subtraction | 1 | 24 bits |

Next, how many cycles do you have? The microphone gives 48000 samples per second. With a clock of 100 MHz that's more than 2000 cycles for each sample, so one multiplier is more than enough. To make it interesting, let's say that the same block should also work for a radio, with nearly one sample in every cycle. That's 17 multiplications in 16 cycles.

The number of units you need is the number of operations divided by the number of cycles, rounded up:

17 / 16 → 2 multipliers. If the sender can wait for one cycle in 17, one is enough.

## Step 4: make a schedule

A schedule is a table. Each line is a unit, each column a cycle, and in each field you write what the unit does. Here it is for one multiplier:

![Which unit works in which cycle](images/stats_schedule.svg)

*Fig. 3. The schedule for one multiplier. In cycle 16 it's needed for s1², and the next sample has to wait.*

Check each column: is every number that's needed there already calculated? And check each number: from the cycle in which it's made to the cycle in which it's used for the last time, it needs a register. s1 and s2 live from one cycle to the next. The squares are used at once, so they don't need a register.

Most mistakes in RTL are mistakes in this table. It's cheap to correct them here.

## Step 5: draw the datapath

Now the drawing is easy, because the table contains everything:

- each line of the table becomes a unit
- each number that lives longer than its cycle becomes a register
- when a unit gets its input from different places in different cycles, there is a multiplexer

![The datapath with one multiplier](images/stats_datapath.svg)

*Fig. 4. The datapath of `stats.sv`. The multiplier takes `x` in 16 cycles and `s1` in one.*

## Step 6: write the controller

The controller says which column of the table comes now. When the table always runs in the same order, a counter is enough. Here, `n` counts the samples, and one more flip-flop, `sums_ready`, is 1 in cycle 16.

Open `stats.sv` and compare it with Fig. 3 and Fig. 4. You'll find the two halves from session 11.

## Step 7: compare with the model

The model already knows the right answers, so let it write them into a file. `gen_stats.py` prints 200 blocks, each with 16 samples and the correct mean and variance. It begins with the blocks that are most likely to break something: all 0, all 255, and 0 and 255 in turns. `sim.sh` runs this script by itself before each simulation, and the testbench reads the file.

There are three designs in the folder. `stats_two.sv` has two multipliers, `stats.sv` has one, and we'll come to `stats_slow.sv` in a moment. Run the comparison:

```bash
scripts/sim.sh labs/20_method/tb_stats.sv
```

```
stats_two:  100 blocks in 1603 cycles
stats:      100 blocks in 1702 cycles
stats_slow: 100 blocks in 1615 cycles
RESULT: PASS
```

(The cycles are for the first 100 blocks, which come at full speed. Later there are random pauses.)

The results have to be equal in each bit. "Nearly the same" isn't good enough, because then you'd have to decide for each difference if it's a rounding or a bug. This is why the model should round in exactly the same way as the hardware.

If you want to see the file, print its first three lines:

```bash
head -3 work/sim/stats/vectors.txt
```

## And go back

Write down your guess: how much smaller is the design with one multiplier? Then synthesize both:

```bash
scripts/synth.sh labs/20_method/stats_two.sv labs/20_method/stats.sv 10
```

```
design             param    limit ns   area um2   delay ns   cells    FFs
stats_two          -              10       5320       9.98     594     58
stats              -              10       5289       9.99     632     58
```

We expected more than half a percent! The list from step 3 explains it. The large multiplication is 12 × 12, and it's still there. We only saved the small one, and a square of 8 bits is cheap. The multiplexer that we needed for the sharing costs about the same. So `stats_two` is the better design of the two: same size, and it never makes the sender wait.

Now look at the list once more. The 12 × 12 multiplication happens **once** in 16 cycles. A complete multiplier for it does nothing in 15 of them. We could do it slowly, the way you multiply by hand: one bit of s1 in each cycle, with only a subtractor. It takes 12 cycles, and we have 16. That's `stats_slow.sv`. Before you measure it, decide what you expect. Then run all three, this time with a relaxed limit too:

```bash
scripts/synth.sh labs/20_method/stats_two.sv labs/20_method/stats.sv labs/20_method/stats_slow.sv 10 20
```

```
design             param    limit ns   area um2   delay ns   cells    FFs
stats_two          -              10       5320       9.98     594     58
stats_two          -              20       5005      16.60     441     58
stats              -              10       5289       9.99     632     58
stats              -              20       4731      18.43     468     58
stats_slow         -              10       5784       9.92     638    104
stats_slow         -              20       5477      16.46     514    104
```

The clever version is the largest one! It has no large multiplier any more, but 46 more flip-flops, because it has to keep s1 and the unfinished difference while the next samples come in. Each flip-flop also needs a multiplexer or two in front of it. That costs more than the multiplier did.

So which one do you take? With 10 ns, `stats_two`: practically the smallest, and the sender never waits. With 20 ns, `stats` is 5% smaller, if the sender can wait for one cycle in 17. `stats_slow` loses in both cases. With numbers of 32 bits it could win, because a multiplier grows with the square of the width and registers don't.

We didn't know this before we measured. That isn't a failure of the method. A schedule tells you which designs are possible, and the synthesis tells you which one is good. Keep the simple design as long as nothing else is clearly better.

## Exercises

### Exercise 1: a schedule for complex numbers (on paper)

Radios calculate with complex numbers. The product of a + bi and c + di has two parts:

- re = a·c - b·d
- im = a·d + b·c

1. Count the multiplications and the additions (a subtraction counts as an addition).
2. A new pair comes in every 4 cycles. How many multipliers and how many adders do you need?
3. Make the schedule: one line for the multiplier, one for the adder, and four columns. A product can be used by the adder in the same cycle.
4. Which numbers need a register?
5. There is a trick: with k1 = c·(a + b), k2 = a·(d - c) and k3 = b·(c + d), you get re = k1 - k3 and im = k1 + k2. When is this better, and when isn't it?

<details>
<summary>Solution</summary>

1. 4 multiplications, 2 additions.
2. 4 / 4 = 1 multiplier, and 2 / 4 rounded up = 1 adder.
3. One possible schedule:

| | cycle 0 | cycle 1 | cycle 2 | cycle 3 |
|---|---|---|---|---|
| multiplier | a·c | b·d | a·d | b·c |
| adder | | a·c - b·d | | a·d + b·c |

4. a·c lives from cycle 0 to cycle 1, and a·d from 2 to 3. The two results need a register each, and the first product can wait in the register of the result. So two registers of 17 bits are enough.
5. It has 3 multiplications and 5 additions. If you build all of it at once, it saves one multiplier for three more adders, which is good for wide numbers. With 4 cycles for each pair you need one multiplier anyway, so the trick brings nothing and costs wider inputs.

</details>

### Exercise 2: build it

**What to build.** The complex multiplier from exercise 1, for signed numbers with 8 bits.

| a, b | c, d | re | im |
|---|---|---|---|
| 1, 2 | 3, 4 | 3 - 8 = -5 | 4 + 6 = 10 |
| -128, -128 | -128, 127 | 16384 + 16256 = 32640 | -16256 + 16384 = 128 |

**Rules.**

- Only one `*` in your code.
- The sender keeps `in_valid` and the four numbers until `in_ready` is 1. You don't have to store them.
- `out_valid` is 1 for one cycle for each result, together with `re` and `im`.
- At most 4 cycles for each result, when the sender always has something.
- At most 4700 square microns and 10 ns.

**Before you write**, draw the datapath from your schedule. Where do you need multiplexers? In which column is `in_ready` 1?

**File:** `labs/20_method/ex/cmul.sv`

**Run:** first the function, then the area and the delay:

```bash
scripts/sim.sh labs/20_method/ex/cmul.sv
scripts/synth.sh labs/20_method/ex/cmul.sv 10
```

**Done when** the first command ends with `RESULT: PASS` and the second one with `BUDGET: PASS`.

<details>
<summary>Hint 1</summary>

The controller is a counter `step` with two bits. Write a table with four lines, one for each step: first input of the multiplier, second input, and what happens to `re` and `im`.

</details>

<details>
<summary>Hint 2</summary>

If only a few results are wrong, look at the widths. (-128) · (-128) = 16384 fits into 16 signed bits, but the sum of two of them doesn't. And the multiplexers in front of the multiplier must be `signed`.

</details>

<details>
<summary>Solution</summary>

```systemverilog
// labs/20_method/ex/cmul.sv
module cmul (
  input  logic               clk, rst_n,
  input  logic               in_valid,
  output logic               in_ready,
  input  logic signed [7:0]  a, b, c, d,
  output logic               out_valid,
  output logic signed [16:0] re, im
);
  logic        [1:0]  step;               // 0: a*c   1: b*d   2: a*d   3: b*c
  logic signed [7:0]  m1, m2;
  logic signed [15:0] p;
  logic signed [16:0] old, sum;

  // controller
  assign in_ready = (step == 3);
  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      step      <= 0;
      out_valid <= 0;
    end else begin
      if (in_valid) step <= step + 1;
      out_valid <= in_valid && in_ready;
    end

  // datapath
  assign m1  = step[0] ? b : a;
  assign m2  = (step == 0 || step == 3) ? c : d;
  assign p   = m1 * m2;
  assign old = (step == 1) ? re : im;
  assign sum = (step == 1) ? old - p : old + p;
  always_ff @(posedge clk)
    if (in_valid)
      case (step)
        0: re <= p;
        1: re <= sum;
        2: im <= p;
        3: im <= sum;
      endcase
endmodule
```

We got 4083 square microns.

</details>

### Exercise 3: where did the last 7 go?

**What to build.** A display shows a temperature that must not jump around. So with each new sample x, the shown value y moves by an eighth of the difference:

y = y + (x - y) / 8

The file contains this formula, word by word. (`$signed({1'b0, y})` is only `y` as a signed number, because the difference can be negative.) Start by running it as it is, and look at the first lines:

```bash
scripts/sim.sh labs/20_method/ex/leaky.sv
```

The testbench sends x = 100 a hundred times. The value should reach 100, but it stops at 93. When it should come down to 0, it stops at 7.

Find out why, and repair it.

**Rules.**

- Keep three more bits for the fraction inside. `y` is the part before the point, without rounding.
- With s = the value inside, counted in eighths, each new sample does: s = s + x - y. This is the same formula multiplied by 8.
- After the reset, everything is 0.
- `y` changes only when `in_valid` is 1.

**Before you write**, calculate two samples by hand. Start with y = 93 and x = 100, first with the old formula and then with the new one.

**File:** `labs/20_method/ex/leaky.sv`

**Run:** the same command as above.

**Done when** the last line is `RESULT: PASS`.

<details>
<summary>Hint</summary>

How large can s get? y is at most 255, and there are three bits behind the point: 8 + 3 bits. `y` is then `s[10:3]`.

</details>

<details>
<summary>Solution</summary>

```systemverilog
// labs/20_method/ex/leaky.sv
module leaky (
  input  logic       clk, rst_n,
  input  logic       in_valid,
  input  logic [7:0] x,
  output logic [7:0] y
);
  logic [10:0] s;                      // 8 bits before the point, 3 bits after it
  assign y = s[10:3];
  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n)        s <= 0;
    else if (in_valid) s <= s + x - y;
endmodule
```

In the old version (100 - 93) / 8 is 0, because the division throws the fraction away. Every step smaller than 1 gets lost, and y stays where it is. With three more bits these small steps are collected until they make a whole one.

You'll meet this in every filter and in every neural network: the numbers inside need more bits than the numbers outside.

</details>

Next: [session 21, square roots and angles](02_roots_and_angles.md)
