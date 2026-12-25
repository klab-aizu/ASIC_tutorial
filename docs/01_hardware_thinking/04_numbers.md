# Session 4: numbers

After this session you can choose the width of every signal, work with negative numbers and fractions, and recognize the bugs that come from getting this wrong.

> **Before you start:** open a terminal and type `cd ~/WORKSPACE/rtl_design`, then `source scripts/setup/env.sh`. Type all commands of this session there. The files are in `labs/04_numbers/`. Open them in an editor next to this text.

In C you write `int` and forget about it. In hardware every bit is a wire, a flip-flop and a piece of an adder, so you use as few as possible. That makes it your job to know how large each number can become.

## How results grow

| Operation | Bits of the result | Example with 8-bit inputs |
|---|---|---|
| `a + b` | one more than the wider input | 255 + 255 = 510, 9 bits |
| sum of N numbers | log<sub>2</sub> N more, rounded up | four numbers: 10 bits |
| `a * b` | the widths added together | 255 × 255 = 65025, 16 bits |
| `a - b` | one more, and it can be negative | -255 to 255, 9 bits signed |

If you are not sure, compute the largest and the smallest possible value. This takes a minute and saves a day.

## The carry that disappears

What is the average of 200 and 100? `labs/04_numbers/average.sv` computes it in four ways:

```systemverilog
assign y1  = (a + b) >> 1;           // a, b and y1 have 8 bits
assign y2  = (a + b) / 2;
assign sum = a + b;                  // sum has 9 bits
assign y3  = sum >> 1;
assign y4  = (9'(a) + b) >> 1;
```

In the last line, `9'(a)` makes `a` 9 bits wide before the addition.

Run it and compare each `y` with the last column:

```bash
scripts/sim.sh labs/04_numbers/average.sv
```

```
 10 and  20: y1 =  15   y2 =  15   y3 =  15   y4 =  15   expected  15
100 and 150: y1 = 125   y2 = 125   y3 = 125   y4 = 125   expected 125
200 and 100: y1 =  22   y2 = 150   y3 = 150   y4 = 150   expected 150
255 and 255: y1 = 127   y2 = 255   y3 = 255   y4 = 255   expected 255
```

`y1` is right until the sum passes 255. Then it's badly wrong, and no tool has complained.

![The ninth bit is lost](images/lost_carry.svg)

*Fig. 1. 200 + 100 needs nine bits. With eight, 44 is left, and half of that is 22.*

SystemVerilog calculates an expression with the width of the widest signal in it, including the one on the left of the `=`. In the first line everything has eight bits, so the addition has eight bits too, and the carry is gone before the shift. The second line works by luck: a plain `2` counts as a 32-bit number, which makes the whole expression 32 bits wide. (The `1` in the first line has 32 bits too, but it doesn't help. The number behind a shift only says how far to shift, and it doesn't count for the width.)

Don't rely on luck. Give the sum a signal of its own with the right width, as in `y3`, or widen one input with a cast, as in `y4`.

## Negative numbers

Take four bits. The highest bit normally counts 8. For signed numbers we let it count -8, and all others stay as they are. So `1011` is -8 + 2 + 1 = -5. This is two's complement.

![Four-bit numbers on a circle](images/number_circle.svg)

*Fig. 2. The 16 patterns of four bits. Outside in grey: read as unsigned numbers. Next to the circle: read as signed numbers. Adding 1 moves one step clockwise in both cases.*

The good thing about the circle is that the adder doesn't have to know. It moves around the circle, and whether you call a position 11 or -5 is up to you. One adder does signed and unsigned numbers, and subtraction as well: to get `-b`, invert all bits and add 1. That's the trick from the last exercise.

What does differ is comparing, multiplying, making a number wider, and shifting right. For those, tell the tool that a signal is signed:

```systemverilog
input logic signed [7:0] a       // -128 to 127
```

| | Unsigned | Signed |
|---|---|---|
| Make it wider | fill with 0 | repeat the highest bit |
| Divide by 4 with a shift | `>> 2` | `>>> 2`, repeats the highest bit |

## The rule that bites

If one number in an expression is unsigned, SystemVerilog treats all of them as unsigned. `signs.sv` adds a signed `a` and an unsigned `u`:

```systemverilog
assign good  = a + b;                      // both signed
assign bad   = a + u;                      // u is unsigned
assign fixed = a + $signed({1'b0, u});     // a 0 in front, then call it signed
```

Run it and look at the second line, where `a` is negative:

```bash
scripts/sim.sh labs/04_numbers/signs.sv
```

```
a =   20, b = u =   5:  good =   25  bad =   25  fixed =   25  sra =    5  srl =    5
a =  -20, b = u =   5:  good =  -15  bad =  241  fixed =  -15  sra =   -5  srl =   59
a = -128, b = u = 100:  good =  -28  bad =  228  fixed =  -28  sra =  -32  srl =   32
```

With positive numbers everything works, so a lazy test finds nothing. With `a = -20` the sum is 241. `a` was made wider with zeros, as an unsigned number, and became 236. The last two columns show the shift: `>>>` gives -5, and `>>` gives 59.

So keep signed and unsigned apart. If you have to mix them, put a 0 in front of the unsigned one, so that it can't look negative, and convert it with `$signed`.

## Too large: wrap or saturate

Sometimes you can't afford the extra bit. An audio sample has 16 bits, and the sum of two has to fit into 16 bits again. You have two choices:

![Wrapping and saturating](images/wrap_saturate.svg)

*Fig. 3. An 8-bit signed result for sums that are too large. (a) Just dropping the bits: 128 becomes -128. (b) Saturation stays at the largest number.*

Wrapping is free, and it's right for counters and addresses. For signals such as sound, images or the weights of a neural network, it turns a small overflow into the worst possible error. Saturation costs a few gates and limits the damage. You build it in exercise 2.

## Fractions

Say you need 0.7071 × `x`. A floating point unit would be larger than everything else in this tutorial. Instead, multiply by an integer and shift:

0.7071 × x ≈ (181 × x) / 256

181 is 0.7071 × 256, rounded. This is fixed point: you use integers, and you remember that the binary point is somewhere in the middle. The hardware doesn't know about the point.

![A fixed point number](images/fixed_point.svg)

*Fig. 4. Eight bits with the point in the middle. The bits after the point count 1/2, 1/4, 1/8 and 1/16.*

`scale.sv` has a parameter `F` for the number of bits after the point:

```systemverilog
localparam logic signed [F:0] K = $rtoi(0.70710678 * (1 << F) + 0.5);
assign p = x * K + (1 << (F - 1));    // add one half, so that the shift rounds
assign y = p >>> F;
```

The first line looks worse than it is. `localparam` gives a name to a constant, here `K`. `1 << F` is 2 to the power of `F`, and `$rtoi` cuts a number with a point down to an integer. So for `F` = 8, `K` is 181. The tool calculates this before the circuit exists, and it needs no gates.

Dropping bits with a shift always rounds down. Adding one half first makes it round to the nearest number. It costs one addition of a constant and halves the error.

How large does `F` have to be? Ask the simulator. Run this testbench. It tries `F` from 4 to 15 and prints the largest error for all 16-bit inputs:

```bash
scripts/sim.sh labs/04_numbers/scale.sv
```

```
F =  4   K =    11   largest error   642.58
F =  5   K =    23   largest error   381.94
F =  6   K =    45   largest error   130.78
F =  7   K =    91   largest error   125.94
F =  8   K =   181   largest error     2.94
F =  9   K =   362   largest error     2.94
F = 10   K =   724   largest error     2.94
...
F = 14   K = 11585   largest error     0.97
```

![Error against the number of fraction bits](images/fraction_error.svg)

*Fig. 5. The error falls in steps. From 8 to 12 bits nothing improves, because the constant only gets zeros at the end.*

You would expect each bit to halve the error. It doesn't, because 181/256 happens to be very close to 0.7071. If you measure, you pick 8 bits. If you take 12 to be safe, you get the same result, and you carry four more bits through the whole calculation. With a constant that comes from a register, the multiplier would also be half again as large.

You will do this for every algorithm from now on: write down the error you can accept, then search for the smallest number of bits.

## Exercises

### Exercise 1: how many bits

**What to do.** The file has five outputs, and each one gets the result of a formula. All of them are declared with one bit, `[0:0]`, which is far too few. Give each output the smallest width that can never overflow. For example, a number from 0 to 1000 needs 10 bits, so you write `[9:0]`.

| Output | Formula | Smallest value | Largest value | Bits |
|---|---|---|---|---|
| `sum4` | `a + b + c + d` | 0 | | |
| `prod` | `a * b` | 0 | | |
| `mac` | `a * b + c * d` | 0 | | |
| `diff` | `a - b` (signed) | | | |
| `sprod` | `s * t` (signed) | | | |

`a` to `d` go from 0 to 255, `s` and `t` from -128 to 127. Fill in the table on paper first.

**File:** `labs/04_numbers/ex/widths.sv`. Change only the first number in the brackets of the five outputs.

**Run:**

```bash
scripts/sim.sh labs/04_numbers/ex/widths.sv
```

The test says for each output whether it has too few bits or more than it needs.

**Done when** the last line is `RESULT: PASS`.

<details>
<summary>Hint</summary>

With N bits, an unsigned number goes up to 2<sup>N</sup> - 1, and a signed one from -2<sup>N-1</sup> to 2<sup>N-1</sup> - 1. The largest product of two signed numbers isn't 127 × 127.

</details>

<details>
<summary>Solution</summary>

4 × 255 = 1020 needs 10 bits. 255 × 255 needs 16, and the sum of two such products, 130050, needs 17. The difference goes from -255 to 255, so 9 bits signed. For the signed product, the largest value is (-128) × (-128) = 16384, which needs 16 bits. Without this single case, 15 would be enough.

```systemverilog
// labs/04_numbers/ex/widths.sv
module widths (
  input  logic        [7:0]  a, b, c, d,
  input  logic signed [7:0]  s, t,
  output logic        [9:0]  sum4,
  output logic        [15:0] prod,
  output logic        [16:0] mac,
  output logic signed [8:0]  diff,
  output logic signed [15:0] sprod
);
  assign sum4  = a + b + c + d;
  assign prod  = a * b;
  assign mac   = a * b + c * d;
  assign diff  = a - b;
  assign sprod = s * t;
endmodule
```

</details>

### Exercise 2: add and saturate

**What to build.** Two signed inputs `a` and `b` with 8 bits, and a signed output `y` with 8 bits. If the sum fits into 8 bits, `y` is the sum. If it's too large, `y` is 127. If it's too small, `y` is -128.

| `a` | `b` | exact sum | `y` |
|---|---|---|---|
| 50 | 20 | 70 | 70 |
| 100 | 100 | 200 | 127 |
| -100 | -100 | -200 | -128 |

**File:** `labs/04_numbers/ex/sat_add.sv`

**Run:**

```bash
scripts/sim.sh labs/04_numbers/ex/sat_add.sv
```

**Done when** the last line is `RESULT: PASS`. The test tries all 65536 pairs.

<details>
<summary>Hint</summary>

Compute the exact sum first, in a signal of your own that is large enough: `logic signed [8:0] sum;`. Then an `always_comb` with three cases: too large, too small, everything else.

</details>

<details>
<summary>Solution</summary>

```systemverilog
// labs/04_numbers/ex/sat_add.sv
module sat_add (
  input  logic signed [7:0] a, b,
  output logic signed [7:0] y
);
  logic signed [8:0] sum;
  assign sum = a + b;

  always_comb
    if      (sum > 127)  y = 127;
    else if (sum < -128) y = -128;
    else                 y = sum[7:0];
endmodule
```

`sum` has to be declared as `signed`. Otherwise the comparisons are unsigned, and -1 is larger than 127.

</details>

### Exercise 3: from colour to grey

**What to build.** A pixel has three numbers from 0 to 255, for red, green and blue. Its brightness is

`y = 0.299 r + 0.587 g + 0.114 b`

Build this without fractions, in the way of the section "Fractions": multiply by integers, add, and drop the lowest bits.

**Requirements:**

- The result may differ from the exact value by at most 1.
- White (255, 255, 255) has to give 255, and black has to give 0.
- At most 2000 square microns and 10 ns.

**Before you write**, do this on paper: take `F = 8` bits after the point and multiply the three factors by 2<sup>F</sup> = 256. Round them to integers. Do they add up to 256? If not, white doesn't stay white, and you have to round one of them the other way.

**File:** `labs/04_numbers/ex/gray.sv`

**Run:**

```bash
scripts/sim.sh labs/04_numbers/ex/gray.sv
scripts/synth.sh labs/04_numbers/ex/gray.sv
```

**Done when** the first command ends with `RESULT: PASS` and the second with `BUDGET: PASS`.

<details>
<summary>Hint</summary>

You need a signal for the sum. 256 × 255 needs 16 bits. Add 128 before you drop the lowest eight bits, so that the result is rounded. `sum[15:8]` takes the upper eight bits.

</details>

<details>
<summary>Solution</summary>

With 8 bits after the point the constants are 76.5, 150.3 and 29.2. Rounded to 77, 150 and 29 they add up to exactly 256, so white stays white:

```systemverilog
// labs/04_numbers/ex/gray.sv
module gray (
  input  logic [7:0] r, g, b,
  output logic [7:0] y
);
  logic [15:0] sum;
  assign sum = 77 * r + 150 * g + 29 * b + 128;   // 77 + 150 + 29 = 256
  assign y   = sum[15:8];
endmodule
```

It takes 1662 square microns. The same circuit with three real multipliers, whose factors come from outside, takes 4571. Multiplying by a constant is much cheaper than multiplying two signals, and the next session shows why.

</details>

Next: [session 5, what arithmetic costs](05_arithmetic.md)
