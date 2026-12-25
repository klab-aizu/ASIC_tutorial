# Session 21: square roots and angles

After this session you can calculate functions that aren't made of additions and multiplications, and you know how to choose between small and fast versions of a loop.

> **Before you start:** open a terminal and type `cd ~/WORKSPACE/rtl_design`, then `source scripts/setup/env.sh`. Type all commands of this session there. The files are in `labs/21_roots_and_angles/`. Open them in an editor next to this text.

There is no gate for a square root, and none for a sine. On a computer you call `sqrt(x)` and don't think about it. Here you'll build both, and in the end they need nothing but shifts, additions and comparisons.

The trick is always the same: don't calculate the result, **find** it, one bit after the other.

## Guess and check

The root of a 16-bit number has 8 bits. Start with the highest one. Could it be 1? Then the root would be at least 128, so x would have to be at least 128². If it is, keep the 1. Go on with the next bit, 64, and so on. After 8 questions you have the result.

For x = 20000, the first questions are:

| bit | guess | guess² | small enough? | root so far |
|---|---|---|---|---|
| 128 | 128 | 16384 | yes | 128 |
| 64 | 192 | 36864 | no | 128 |
| 32 | 160 | 25600 | no | 128 |
| 16 | 144 | 20736 | no | 128 |
| 8 | 136 | 18496 | yes | 136 |

Do the last three lines yourself. (The result is 141.)

This is `sqrt_try.sv`: one question in each cycle. Open the file and find the guess, the multiplication, and the register with the single 1 that moves to the right.

## Get rid of the multiplier

A multiplier only to check a guess? Let's go back to step 1 of the method and look at the algorithm.

When we try a new bit b, the root so far is r, and we want to know if (r + b)² ≤ x. Multiply it out: r² + 2·r·b + b² ≤ x. We already know r² from the last round. So keep the rest, x - r², in a register, and ask only: is 2·r·b + b² ≤ rest?

b is a power of two, so 2·r·b is a shift, and b² is a single 1. No multiplication is left.

You can write this down like a long division at school. Take two bits of x in each round, because a square has twice as many digits as its root:

![The root of 105, digit by digit](images/sqrt_digits.svg)

*Fig. 1. The root of 105 is 10 (1010 in binary), and 5 is left. In each round the question is: is the rest at least "root so far, followed by 01"?*

Try it on paper with x = 150 before you go on. The root is 12, and 6 is left.

In hardware, each round needs one subtraction and a multiplexer:

![One round of the square root](images/sqrt_datapath.svg)

*Fig. 2. If the difference isn't negative, it's the new rest, and the new bit of the root is 1. Otherwise the rest stays, and the bit is 0.*

This is `sqrt.sv`. Run the testbench for both versions. It compares them for 6000 numbers:

```bash
scripts/sim.sh labs/21_roots_and_angles/tb_sqrt.sv
```

```
sqrt_try:    result after 9 cycles
sqrt, K = 1: result after 9 cycles
sqrt, K = 2: result after 5 cycles
sqrt, K = 4: result after 3 cycles
sqrt, K = 8: result after 2 cycles
RESULT: PASS
```

## Unroll the loop

What is K? The loop has 8 rounds. With K = 1, there is hardware for one round, and it's used 8 times. But nobody forces you to put a register after each round. With K = 2, two rounds are connected one behind the other and work in the same cycle. With K = 8, all rounds exist in hardware, and the loop is gone. This is called unrolling. In the code it's a `for` loop in `always_comb`, and the tool makes a copy of the hardware for each round.

What do you expect for the area and the delay? Is K = 8 eight times as large as K = 1? Synthesize all of them:

```bash
scripts/synth.sh labs/21_roots_and_angles/sqrt_try.sv 10
scripts/synth.sh labs/21_roots_and_angles/sqrt.sv K=1 K=2 K=4 K=8 10
```

```
design             param    limit ns   area um2   delay ns   cells    FFs
sqrt_try           -              10       1926       6.79     210     34
sqrt               K=1            10       1619       7.17     183     38
sqrt               K=2            10       1877       9.27     232     37
sqrt               K=4            10       2419       9.99     338     36
sqrt               K=8            10       5796      10.00     999     35
```

The version without a multiplier is 16% smaller. That's nice, but for only 8 bits the difference isn't dramatic.

The unrolling is more interesting. K = 4 has four times the hardware for a round, but it's only 1.5 times as large as K = 1. The registers and the controller are needed only once, and they are most of the small design. For this you get the result after 3 cycles in place of 9.

K = 8 is different. All eight subtractions have to fit into 10 ns, one after the other, and Genus must use large, fast gates. The area jumps, for only one cycle less. Compare the versions with area × cycles, the price for one result:

| | cycles | area | area × cycles |
|---|---|---|---|
| K = 1 | 9 | 1619 | 14600 |
| K = 2 | 5 | 1877 | 9400 |
| K = 4 | 3 | 2419 | 7300 |
| K = 8 | 2 | 5796 | 11600 |

There's often a best point in the middle like this one. It's where the logic just fills the clock cycle without effort. Of course, if you need a root only once in a while, K = 1 is still the right choice.

## Turn an arrow

The second function is the sine. The usual ideas are a table, which gets large quickly, or a polynomial, which needs multipliers. In the 1950s, Jack Volder needed it for the navigation computer of an airplane and found something better. It's called CORDIC, and pocket calculators have used it for decades.

Imagine an arrow with the length 1. If it points up by an angle, its tip is at x = cosine and y = sine. So if you can turn an arrow by a given angle, you have both.

Turning an arrow by some angle normally needs four multiplications. But for a few special angles it's cheap:

- new x = x - y / 2^i
- new y = y + x / 2^i

This turns the arrow by the angle whose tangent is 1 / 2^i: 45° for i = 0, 26.57° for i = 1, 14.04° for i = 2, and so on. Dividing by 2^i is a shift.

Now find the angle in the same way as the root. Turn by 45°. Too far? Then turn back by 26.57°. Not far enough? Turn forward by 14.04°. Each step is about half as large as the one before, so you get closer and closer:

![An arrow turns to 30 degrees](images/cordic_turn.svg)

*Fig. 3. The way to 30°. After three turns the arrow is at 32.47°.*

One detail is left. Each of these cheap turns also makes the arrow a little longer, as you see in Fig. 3. But it's always the same turns, only the directions change, so after all steps it's always longer by the factor 1.64676. Start with an arrow of the length 1 / 1.64676 = 0.60725, and it ends with the length 1. Correcting something in advance with a constant costs nothing.

![One round of CORDIC](images/cordic_datapath.svg)

*Fig. 4. Three registers, three adders, two shifters and a small table. `z` is the angle that is still missing.*

Open `cordic.sv` and find these parts. The numbers are fixed point: 16384 means 1.0, and an angle of 32768 would be 180°. Inside there are three more bits, for the reason you know from the last exercise of session 20.

Run the testbench. It compares 4682 angles with the sine and cosine of the simulator:

```bash
scripts/sim.sh labs/21_roots_and_angles/tb_cordic.sv
```

```
  0 degrees: cosine  16384, sine      1, after 16 cycles
 30 degrees: cosine  14190, sine   8191
-45 degrees: cosine  11585, sine -11585
 90 degrees: cosine      1, sine  16384
largest error: 1.91 of 16384
RESULT: PASS
```

Unlike before, we don't ask for equality with the exact value here. A sine almost never fits into 16 bits exactly, so the specification has to name an allowed error. The testbench allows 3 of 16384, less than 0.02%.

How large do you think it is, compared with the root? Synthesize it:

```bash
scripts/synth.sh labs/21_roots_and_angles/cordic.sv 10
```

```
design             param    limit ns   area um2   delay ns   cells    FFs
cordic             -              10       5962      10.00     803     63
```

It's 3.7 times as large as the root. The numbers are longer (19 bits), there are three adders in place of one, and `x >>> i` with a changing `i` is a real circuit: a multiplexer with 15 inputs for each bit. In the root, all shifts are by a fixed distance, and those are only wires.

Two properties make this kind of algorithm popular in chips. Each round gives about one more bit, so you decide how exact the result is by choosing the number of rounds. And the same circuit can do different things: if you turn the arrow until y is 0, you get its length and its angle. That's exercise 3.

## Exercises

### Exercise 1: rounds and cycles (on paper)

1. Find the root of 200 with the method of Fig. 1. What is left?
2. You need the root of a 32-bit number. How many bits does the result have, and how many rounds do you need?
3. A design needs one root in 4 cycles, and `sqrt.sv` with K = 2 needs 5 because it also stores the input. Name two ways to reach 4.
4. CORDIC with 15 rounds has an error below 2 of 16384. A game needs the sine with 8 bits only. How many rounds do you try first?

<details>
<summary>Solution</summary>

1. 200 is 11 00 10 00. Round 1: 3 ≥ 1, the digit is 1, and 2 is left. Round 2: 1000 = 8 ≥ 101 = 5, digit 1, 3 is left. Round 3: 1110 = 14 ≥ 1101 = 13, digit 1, 1 is left. Round 4: 100 = 4 ≥ 11101 = 29? No, digit 0, and 4 is left. The root is 1110 = 14, and 14² + 4 = 200.
2. 16 bits, 16 rounds.
3. K = 4 needs 3 cycles, if the clock allows it. Or keep K = 2 and take the next input in the last round of the root before. `fir_serial` in session 19 does this. Then there is one result in 4 cycles, although each of them takes 5. Two copies of the design with K = 1 that take turns are too slow: 9 cycles divided by 2.
4. One round gives about one bit, so 8 or 9. Then check it with the model.

</details>

### Exercise 2: divide

**What to build.** A divider that gives the result and the remainder, as you learned it at school: bring down the next digit, and see if b fits.

| a | b | q | r |
|---|---|---|---|
| 100 | 7 | 14 | 2 |
| 65535 | 255 | 257 | 0 |
| 5 | 9 | 0 | 5 |

In binary it's easier than at school, because b fits either once or not at all. Here is 13 / 3, or 1101 / 11:

| round | remainder with the next digit of a | does 3 fit? | digit of q | new remainder |
|---|---|---|---|---|
| 1 | 0, then 1: 1 | no | 0 | 1 |
| 2 | 1, then 1: 11 = 3 | yes | 1 | 0 |
| 3 | 0, then 0: 0 | no | 0 | 0 |
| 4 | 0, then 1: 1 | no | 0 | 1 |

q is 0100 = 4, and 1 is left.

**Rules.**

- `a` has 16 bits, `b` has 8 bits and is never 0.
- `in_ready`, `in_valid` and `out_valid` work as in `sqrt.sv`. After the start, `a` and `b` can change, so store what you need.
- The result comes after at most 18 cycles.
- No `/`, `%` or `*` in your code.
- At most 2000 square microns and 10 ns.

**Before you write**, draw one round as in Fig. 2. How many bits does the remainder have, and how many does it have together with the next digit?

**File:** `labs/21_roots_and_angles/ex/divide.sv`. You can start with a copy of the controller of `sqrt.sv`.

**Run:** first the function, then the area and the delay:

```bash
scripts/sim.sh labs/21_roots_and_angles/ex/divide.sv
scripts/synth.sh labs/21_roots_and_angles/ex/divide.sv 10
```

**Done when** the first command ends with `RESULT: PASS` and the second one with `BUDGET: PASS`.

<details>
<summary>Hint 1</summary>

The remainder is always smaller than b, so 8 bits are enough for the register. With the next digit behind it there are 9.

</details>

<details>
<summary>Hint 2</summary>

`a` loses a digit on the left in each round, and `q` gets one on the right. One shift register with 16 bits can do both.

</details>

<details>
<summary>Solution</summary>

```systemverilog
// labs/21_roots_and_angles/ex/divide.sv
module divide (
  input  logic        clk, rst_n,
  input  logic        in_valid,
  output logic        in_ready,
  input  logic [15:0] a,
  input  logic [7:0]  b,
  output logic        out_valid,
  output logic [15:0] q,
  output logic [7:0]  r
);
  logic [7:0] br;
  logic [8:0] part;                     // the remainder with the next digit behind it
  logic [3:0] n;
  logic       run, last, fits;

  assign last     = run && (n == 15);
  assign in_ready = !run;
  assign part     = {r, q[15]};         // q holds the unused digits of a on the left
  assign fits     = part >= br;

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      run       <= 0;
      out_valid <= 0;
    end else begin
      out_valid <= last;
      if (in_valid && in_ready) run <= 1;
      else if (last)            run <= 0;
    end

  always_ff @(posedge clk)
    if (in_valid && in_ready) begin
      q  <= a;
      br <= b;
      r  <= 0;
      n  <= 0;
    end else if (run) begin
      r <= fits ? part - br : part;
      q <= {q[14:0], fits};             // a digit of a goes out, a digit of the result comes in
      n <= n + 1;
    end
endmodule
```

We got 1624 square microns. That's about a third of a 16-bit multiplier, but it takes 17 cycles. That's why processors do additions in one cycle and make you wait for a division.

</details>

### Exercise 3: the length of an arrow

**What to build.** A joystick gives x and y, both from -511 to 511. You need the length sqrt(x² + y²). Use CORDIC the other way round: turn the arrow until y is nearly 0. Then x is the length, multiplied by the known factor.

| x | y | length |
|---|---|---|
| 300 | 400 | 500 |
| -5 | 0 | 5 |
| 511 | 511 | 722.7, so 722 or 723 |

**Rules.**

- The result may be wrong by at most 1.
- The result comes after at most 12 cycles. The handshake is the same as in `cordic.sv`.
- You may use one `*`, and only with a constant.
- At most 5000 square microns and 10 ns.

**Before you write**, answer these questions. You don't need `z` and the table, why? What tells you the direction of the next turn? What do you do with arrows that point to the left? How large can x get before you correct the factor?

**File:** `labs/21_roots_and_angles/ex/length.sv`

**Run:** first the function, then the area and the delay:

```bash
scripts/sim.sh labs/21_roots_and_angles/ex/length.sv
scripts/synth.sh labs/21_roots_and_angles/ex/length.sv 10
```

**Done when** the first command ends with `RESULT: PASS` and the second one with `BUDGET: PASS`.

<details>
<summary>Hint 1</summary>

If y is positive, turn down: x gets y / 2^i added, y gets x / 2^i subtracted. If y is negative, the other way. The arrow (-x, y) has the same length as (x, y), so take the absolute value of x at the start.

</details>

<details>
<summary>Hint 2</summary>

At the end, multiply by 0.60725. As a constant with 9 bits after the point this is 311 / 512. If a few results are wrong by a little more than 1, give x and y more bits after the point. We needed three.

</details>

<details>
<summary>Solution</summary>

```systemverilog
// labs/21_roots_and_angles/ex/length.sv
module length (
  input  logic              clk, rst_n,
  input  logic              in_valid,
  output logic              in_ready,
  input  logic signed [9:0] x, y,        // -511 to 511
  output logic              out_valid,
  output logic [9:0]        len
);
  logic signed [14:0] a, b, as, bs;      // the arrow: 11 bits before the point, 3 after it, and the sign
  logic        [2:0]  i;
  logic               run, last;
  logic        [23:0] scaled;

  assign last     = run && (i == 7);
  assign in_ready = !run;
  assign as       = a >>> i;
  assign bs       = b >>> i;

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      run       <= 0;
      out_valid <= 0;
    end else begin
      out_valid <= last;
      if (in_valid && in_ready) run <= 1;
      else if (last)            run <= 0;
    end

  always_ff @(posedge clk)
    if (in_valid && in_ready) begin
      a <= (x < 0) ? -(x <<< 3) : x <<< 3;       // turned to the right half, the length stays
      b <= y <<< 3;
      i <= 0;
    end else if (run) begin
      if (b >= 0) begin a <= a + bs;  b <= b - as; end    // turn towards b = 0
      else        begin a <= a - bs;  b <= b + as; end
      i <= i + 1;
    end

  assign scaled = $unsigned(a) * 311 + 2048;     // 311/512 = 0.6074, and 1/8 for the three extra bits
  assign len    = scaled[21:12];
endmodule
```

We got 4188 square microns, and the largest error was 0.82. With two bits after the point instead of three, a few results were wrong by more than 1. You can't guess this kind of thing, so try it in the simulation or in a model.

</details>

Next: [session 22, matrix multiplication](03_matrix.md)
