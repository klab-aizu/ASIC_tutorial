# Session 5: what arithmetic costs

After this session you know the price of every operator, and you can estimate the area and speed of a formula before you build it.

A good designer looks at `a * b + c` and thinks "one large thing and one small thing". For that you need a feeling for prices. We get it by building an adder by hand, and then measuring everything else.

## A full adder

Add two binary numbers on paper and look at one column. There are three bits to add: one of `a`, one of `b`, and the carry from the right. The result is between 0 and 3, which takes two bits: the sum bit `s` stays in the column, and the carry `cout` goes to the left.

```systemverilog
assign s    = a ^ b ^ cin;
assign cout = (a & b) | (a & cin) | (b & cin);
```

![A full adder made of gates](images/full_adder_gates.svg)

*Fig. 1. The full adder. `s` is 1 if one or three of the inputs are 1, and `cout` is 1 if at least two are. The lower part is the majority circuit from session 2.*

SKY130 has this as a single cell, `fa_1`, with 20 square microns.

## The ripple-carry adder

For more bits, put full adders in a row:

```systemverilog
module ripple #(parameter W = 16) (
  input  logic [W-1:0] a, b,
  output logic [W:0]   s
);
  logic [W:0] c;
  assign c[0] = 0;
  for (genvar i = 0; i < W; i++) begin : bits
    full_adder fa (.a(a[i]), .b(b[i]), .cin(c[i]), .s(s[i]), .cout(c[i+1]));
  end
  assign s[W] = c[W];
endmodule
```

Two new things here. `W` is a parameter: a number you can choose for each use of the module. And the `for` with `genvar` doesn't loop in time, it places `W` copies of the full adder side by side.

![The carry runs through all bits](images/ripple.svg)

*Fig. 2. The carry has to pass through every full adder before the highest bit is right.*

Synthesize it for four widths, next to a module that just says `a + b`. The limit of 200 ns is far away, so Genus only tries to save area:

```bash
scripts/synth.sh labs/05_arithmetic/ripple.sv labs/05_arithmetic/add.sv W=8 W=16 W=32 W=64 200
```

```
design             param    limit ns   area um2   delay ns   cells    FFs
ripple             W=8           200        153       6.78       8      0
ripple             W=16          200        313      13.77      16      0
ripple             W=32          200        633      27.73      32      0
ripple             W=64          200       1274      55.65      64      0
add                W=8           200        153       6.78       8      0
add                W=16          200        313      13.77      16      0
add                W=32          200        633      27.73      32      0
add                W=64          200       1274      55.65      64      0
```

Without a time limit, `+` is a ripple-carry adder. Twice the bits means twice the area and twice the delay.

## Faster adders

27.7 ns for 32 bits is slow. But the carry doesn't have to walk. You can work out for a group of bits whether it will produce a carry or pass one on, before the carry arrives, and do that for all groups in parallel. There are many ways to arrange this, and you don't need to know them by name. You write `+`, and the time limit chooses:

```bash
scripts/synth.sh labs/05_arithmetic/add.sv W=32 30 15 8 5 4 3 2.5 2
```

![Area against delay of a 32-bit adder](images/adder_tradeoff.svg)

*Fig. 3. Eight versions of the same line of code. From right to left the adder gets 14 times as fast and 2.8 times as large.*

Look at the shape of the curve. Between 30 and 2.5 ns, a factor of eleven in speed costs about twice the area. The last half nanosecond costs another 35%. Almost every circuit behaves like this: the first improvements are cheap, and near the limit you pay a lot for very little. (The points don't lie on a smooth line. Synthesis searches, and it doesn't always find the best answer.)

## Multipliers

On paper, you multiply one digit at a time and add up the rows. In binary each row is either `a` or 0:

![Multiplying 13 by 11](images/multiply_by_hand.svg)

*Fig. 4. Four bits times four bits: 16 AND gates make the grey digits, then three additions make the result.*

For W bits there are W rows with W bits each, so the area grows with the square of the width:

```bash
scripts/synth.sh labs/05_arithmetic/mul.sv W=8 W=16 W=32 200
```

```
design             param    limit ns   area um2   delay ns   cells    FFs
mul                W=8           200       1380      11.94     145      0
mul                W=16          200       4911      30.12     489      0
mul                W=32          200      17317      58.48    1659      0
```

Twice the width costs about 3.5 times the area. This is why the number of bits from session 4 matters so much. Going from 16 to 8 bits makes an adder half as large and a multiplier less than a third as large. Accelerators for neural networks use 8-bit numbers mainly for this reason.

## Multiply by a constant

If one factor is known, most rows are zero or can be combined. `10 * a` is `8a + 2a`, two shifts and one adder, and the shifts are only wires:

```bash
scripts/synth.sh labs/05_arithmetic/times.sv K=10 K=100 K=255 K=256 200
```

```
design             param    limit ns   area um2   delay ns   cells    FFs
times              K=10          200        297      12.55      19      0
times              K=100         200        603      15.03      32      0
times              K=255         200        358      10.63      46      0
times              K=256         200          0       0.07       0      0
```

255 has eight ones, so you might expect seven additions. But 255 is 256 - 1, and one subtraction does it. 256 is free. Write `a * 100` and let the tool find the additions. Your part is to choose friendly constants when you have a choice: divide by 256 and not by 250, make a buffer 1024 long and not 1000.

## The price list

All operators with 16 bits, without a time limit:

![Bars with the area of each operator](images/prices.svg)

*Fig. 5. Area of the operators for 16 bits. The register is there for comparison.*

| Operator | Area, um<sup>2</sup> | Delay, ns | How the area grows with the width W |
|---|---|---|---|
| shift by a constant | 0 | 0 | |
| multiplexer, two inputs | 144 | 1.0 | W |
| `a == b` | 171 | 1.4 | W |
| `a < b` | 259 | 2.7 | W |
| `a + b`, `a - b` | 313 | 13.8 | W |
| register | 320 | | W |
| `a << n`, `a >> n` | 405 | 1.8 | W × log W |
| `a / b` | 3477 | 113 | W<sup>2</sup> |
| `a * b` | 4911 | 30 | W<sup>2</sup> |

You don't have to remember square microns. Remember the ratios:

- Adder and register cost the same.
- A multiplier for 16 bits costs as much as 16 adders.
- Constants are nearly free, constant shifts are free.

The division is a surprise. It's smaller than the multiplier, but look at its delay. It's a chain of 16 subtractions, and each one has to wait for the sign of the one before. No time limit makes this fast. That's why nobody writes `/` for two signals in a real design. You compute it over several cycles, as we'll do in part E, or change the algorithm so that you divide by a constant.

## Estimate first

A small example, the way you'd do it before a meeting. Somebody wants the distance of two points without the square root, `(x1 - x2)² + (y1 - y2)²`, with 16-bit coordinates.

- Two subtractions: 2 × 313, about 600.
- Two multiplications with 17 bits: a bit more than 2 × 4911, about 11000.
- One addition with 34 bits: about 670.

So roughly 12000 square microns, and 90% of it are the multipliers. If this is too large, there's no point in thinking about the adders. You can share one multiplier over two cycles, use fewer bits, or ask whether `|x1 - x2| + |y1 - y2|` would do as well, which has no multiplier at all. All three are normal questions to ask, and the last one often gets a yes.

## Exercises

1. Without tools: estimate the area of `y = 3 * a + b * c` with 8-bit inputs and without a time limit. Then write it and check.
2. `ex/times100.sv`: compute `100 * a` without `*`, within 850 square microns at 10 ns. How few additions can you do it with?
3. `ex/select_adder.sv`: build a faster 32-bit adder yourself. Cut it into four blocks of 8 bits. The upper blocks don't know their carry yet, so compute both cases, with carry 0 and with carry 1, and choose when the carry arrives:

![A carry-select adder](images/carry_select.svg)

*Fig. 6. Three of the four blocks. All ripple adders work at the same time, and then the carry only has to pass through the multiplexers.*

The limit is 200 ns, so that Genus keeps your structure. You have to be faster than 18 ns with at most 1200 square microns:

```bash
scripts/sim.sh labs/05_arithmetic/ex/select_adder.sv
scripts/synth.sh labs/05_arithmetic/ex/select_adder.sv 200
```

<details>
<summary>Solutions</summary>

1. `b * c` is 1380. `3 * a` is `2a + a`, one adder with 8 or 9 bits, about 170. The final sum has 17 bits, about 330. Together about 1900. Genus gets 1767, because it adds all the rows of the multiplication and the other two numbers in one go instead of one after the other. An estimate that is this close is good enough to decide with.

2. Two additions. 100 is 96 + 4, and 96 is 3 × 32:

```systemverilog
// labs/05_arithmetic/ex/times100.sv
module times100 (
  input  logic [15:0] a,
  output logic [22:0] y
);
  logic [17:0] a3;                       // 3a
  assign a3 = a + (a << 1);
  assign y  = (a3 << 5) + (a << 2);      // 96a + 4a
endmodule
```

100 = 64 + 32 + 4 also needs two additions, `(a << 6) + (a << 5) + (a << 2)`. 25 × 4 with 25 = 5 × 5 is another way.

3. Each block has two adders and a multiplexer. In a loop, `a[8*i +: 8]` means eight bits starting at bit `8*i`:

```systemverilog
// labs/05_arithmetic/ex/select_adder.sv
module select_adder (
  input  logic [31:0] a, b,
  output logic [32:0] s
);
  logic [4:0] c;                         // c[i] is the carry into block i
  assign c[0] = 0;

  for (genvar i = 0; i < 4; i++) begin : block
    logic [7:0] s0, s1;
    logic       c0, c1;
    ripple_cin #(8) if0 (.a(a[8*i +: 8]), .b(b[8*i +: 8]), .cin(1'b0), .s(s0), .cout(c0));
    ripple_cin #(8) if1 (.a(a[8*i +: 8]), .b(b[8*i +: 8]), .cin(1'b1), .s(s1), .cout(c1));
    assign s[8*i +: 8] = c[i] ? s1 : s0;
    assign c[i+1]      = c[i] ? c1 : c0;
  end
  assign s[32] = c[4];
endmodule
// W full adders with a carry input. Ready to use.
module ripple_cin #(parameter W = 8) (
  input  logic [W-1:0] a, b,
  input  logic         cin,
  output logic [W-1:0] s,
  output logic         cout
);
  logic [W:0] c;
  assign c[0] = cin;
  for (genvar i = 0; i < W; i++) begin : bits
    assign s[i]   = a[i] ^ b[i] ^ c[i];
    assign c[i+1] = (a[i] & b[i]) | (a[i] & c[i]) | (b[i] & c[i]);
  end
  assign cout = c[W];
endmodule
```

It needs 1091 square microns and 16.3 ns, against 633 and 27.7 ns for the ripple-carry adder: 70% more area for 1.7 times the speed. The lowest block knows its carry, so its second adder is never used and Genus removes it. Now compare with Fig. 3. The adder that Genus builds for 15 ns has 901 square microns, less than yours. For an adder, `+` is hard to beat. The idea is still worth knowing, because you can use it in places where the tool can't: compute both possible answers early, and choose late.

</details>

## Design review: part A

Before you go on, answer these as if a colleague had asked. If you hesitate, go back to the session in brackets.

1. A circuit has to add 16 numbers. When would you use 15 adders, and when one? (1)
2. The synthesis table shows 8 flip-flops for a circuit that should have none. What do you look for? (2)
3. The delay is 6 ns and the limit is 5 ns. What can you change, and what has the tool already tried? (3)
4. A filter works with all test signals except the loudest ones. What do you suspect first? (4)
5. You can halve either the adders or the multipliers in a design. What do you need to know to decide? (5)

<details>
<summary>What we would answer</summary>

1. 15 adders if all numbers are there at once and a new sum is needed in every cycle. One adder if they arrive one per cycle, or if there are 16 cycles for each sum. In between, something like two or four adders.
2. An `if` without `else` or a `case` without `default` in an `always_comb`, which leaves an output without a value on some path. These are latches.
3. The tool has already tried larger cells and faster adders. You can reduce the number of bits, change the formula, or spread the work over two cycles.
4. An overflow. Some sum has too few bits, or it wraps where it should saturate.
5. How much of the total area they take, and their widths. A 16-bit multiplier is as large as 16 adders, so it's usually the multipliers.

</details>

Next: part B, starting with [session 6, flip-flops and the clock](../02_time_and_state/01_flip_flops.md)
