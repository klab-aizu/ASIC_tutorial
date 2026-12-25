# Session 19: one filter in four ways

After this session you can turn one formula into very different circuits, and defend your choice with measured numbers.

> **Before you start:** open a terminal and type `cd ~/WORKSPACE/rtl_design`, then `source scripts/setup/env.sh`. Type all commands of this session there. The files are in `labs/19_filter/`. Open them in an editor next to this text.

This session has nothing new in it. It uses everything you know on one real task, the way it happens in a company: somebody gives you a formula and a few requirements, and you have to come back with a proposal.

## The task

A filter takes samples of a sound, one after the other, and gives out a smoother sound. Each output is a weighted sum of the last eight samples:

y[n] = c0·x[n] + c1·x[n-1] + c2·x[n-2] + c3·x[n-3] + c3·x[n-4] + c2·x[n-5] + c1·x[n-6] + c0·x[n-7]

x[n] is the newest sample, x[n-7] is seven samples older. The weights c0 to c3 are called coefficients. They are the same from left to right and from right to left, which is common for filters of this kind (FIR filters). Samples and coefficients are signed numbers with 8 bits.

How many bits does the output need? The largest product is (-128) · (-128) = 2<sup>14</sup>, and there are eight of them: 2<sup>17</sup>. A signed number with 18 bits ends at 2<sup>17</sup> - 1, so it's just too small. We take 19.

All four designs have the same inputs and outputs, with `in_valid`, `in_ready` and `out_valid`. They give exactly the same results.

## Way 1: write down the formula

![Eight registers, eight multipliers](images/fir_direct.svg)

*Fig. 1. `fir_direct`. A shift register keeps the last eight samples. Everything else happens in one cycle.*

This is the version that follows the formula word by word. It's easy to write and easy to check, so start with it. Later you can compare all other versions with it.

## Way 2: use the symmetry

c0 is used for the newest and for the oldest sample. c0·x[n] + c0·x[n-7] is the same as c0·(x[n] + x[n-7]), and an adder is much cheaper than a multiplier. So add first, then multiply:

![The shift register is folded](images/fir_folded.svg)

*Fig. 2. `fir_folded`. The row of samples is folded in the middle, so that samples with the same coefficient are neighbours. Registers after each step make a pipeline with three stages.*

## Way 3: turn it around

You can also ask the question the other way: a new sample arrives, so which outputs does it belong to? It's part of this output and of the next seven. Multiply it by all coefficients right now, and add each product to a sum that is still waiting for its other parts:

![The transposed form](images/fir_transposed.svg)

*Fig. 3. `fir_transposed`. The registers contain unfinished sums that move to the right. Each coefficient appears twice with the same sample, so four multipliers are enough.*

The path between two registers is only one multiplication and one addition long, no matter how many coefficients the filter has. A filter with 100 coefficients would have the same clock.

It's worth checking this on paper, because it looks like magic at first. Follow one sample x[0] through Fig. 3 and write down which coefficient it gets in which output.

## Way 4: one multiplier

![One multiplier for all eight products](images/fir_serial.svg)

*Fig. 4. `fir_serial`. A counter selects one sample and its coefficient in each cycle. It needs eight cycles for one output.*

This is the datapath with a controller from session 11.

## First the function

Run the testbench. All four filters get the same 1000 samples as fast as they can take them:

```bash
scripts/sim.sh labs/19_filter/tb_fir.sv
```

```
                first result    1000 samples
fir_direct        2 cycles       1001 cycles
fir_folded        4 cycles       1003 cycles
fir_transposed    2 cycles       1001 cycles
fir_serial        9 cycles       8001 cycles
RESULT: PASS
```

## Then the price

Write down your guess for the order of the four areas. Then synthesize them:

```bash
scripts/synth.sh labs/19_filter/fir_direct.sv labs/19_filter/fir_folded.sv labs/19_filter/fir_transposed.sv labs/19_filter/fir_serial.sv 10
```

```
design             param    limit ns   area um2   delay ns   cells    FFs
fir_direct         -              10      16521      10.00    1497     85
fir_folded         -              10      13821       8.89    1432    191
fir_transposed     -              10      14682       9.96    1826    156
fir_serial         -              10       6026       9.99     703     88
```

Two things may surprise you.

`fir_serial` has an eighth of the multipliers, but it isn't an eighth of the size. More than a third of the area is left. All versions need the registers for the samples, and the serial one also needs large multiplexers to select from them.

`fir_folded` has half the multipliers of `fir_direct` and is only 16% smaller. It has 191 flip-flops instead of 85, for the pipeline. What do you get for them? Speed. Synthesize them again for a clock of 6 ns:

```bash
scripts/synth.sh labs/19_filter/fir_direct.sv labs/19_filter/fir_folded.sv labs/19_filter/fir_transposed.sv labs/19_filter/fir_serial.sv 6
```

```
design             param    limit ns   area um2   delay ns   cells    FFs
fir_direct         -               6      32098       6.37    6641     85
fir_folded         -               6      15072       5.99    1649    191
fir_transposed     -               6      17966       6.00    2207    156
fir_serial         -               6      11071       6.00    1797     88
```

(`fir_direct` can keep Genus busy for ten minutes or more, because it tries everything. You can leave it out and use our numbers.)

`fir_direct` doubles its area and still doesn't reach 6 ns. `fir_folded` gets there with 9% more. The registers that looked expensive at 10 ns pay off as soon as the clock is fast.

## And the energy

For the comparison all filters must do the same work. The slowest one needs 8 cycles for a sample, so all of them get one sample in 8 cycles. Run it with PrimeTime:

```bash
scripts/power.sh labs/19_filter/fir_direct.sv labs/19_filter/fir_folded.sv labs/19_filter/fir_transposed.sv labs/19_filter/fir_serial.sv +gap=8
```

```
design             area um2 clock uW  registers    logic   all uW   time us  energy nJ
fir_direct            16521      280         43      162      485      80.0      38.82
fir_folded            13821      630         60      112      801      80.0      64.12
fir_transposed        14682      518         35      163      716      80.0      57.28
fir_serial             6026      292         50      296      638      80.0      51.08
```

The largest design needs the least power! And `fir_serial`, the smallest one, needs the most in the column `logic`. Its multiplier gets another sample and another coefficient in each cycle, so all its wires change eight times for each output. In `fir_direct` they change once.

The column `clock` depends on the number of flip-flops, whether they do something or not. From session 17 you know what to do about it. Run it again with `gating`:

```bash
scripts/power.sh labs/19_filter/fir_direct.sv labs/19_filter/fir_folded.sv labs/19_filter/fir_transposed.sv labs/19_filter/fir_serial.sv +gap=8 gating
```

```
design             area um2 clock uW  registers    logic   all uW   time us  energy nJ
fir_direct            16835       51         25      102      178      80.0      14.27
fir_folded            12157      112         37       70      219      80.0      17.53
fir_transposed        14251       85         32      107      224      80.0      17.90
fir_serial             5411      126         46      277      450      80.0      36.01
```

All of them need much less, and `fir_serial` is now clearly the worst: it's busy in every cycle, so there is little to switch off. Look at the column `logic` too. `fir_folded` has the lowest value, because it has only four multipliers and each of them works once. Its larger clock power eats this advantage up again.

## The proposal

Now put everything into one table. This is what you bring to the meeting:

| | `fir_direct` | `fir_folded` | `fir_transposed` | `fir_serial` |
|---|---|---|---|---|
| area at 10 ns | 16521 | 13821 | 14682 | 6026 |
| million samples per second at 10 ns | 100 | 100 | 100 | 12.5 |
| shortest clock period we got | 6.37 ns | 5.99 ns | 6.00 ns | 6.00 ns |
| area at this period | 32098 | 15072 | 17966 | 11071 |
| energy per sample, one sample in 8 cycles, with gating | 14 pJ | 18 pJ | 18 pJ | 36 pJ |

There is no best row in this table, but for each customer there is one. Before you read on, choose a filter for each of these three:

1. A hearing aid with 16000 samples per second. It has to be small and run for a week.
2. A radio receiver with 150 million samples per second.
3. A chip that already has a clock of 100 MHz and gets 100 million samples per second.

<details>
<summary>What we would choose</summary>

1. `fir_serial`. With 16000 samples per second, 36 pJ for each are 0.6 µW. The leakage of a design of this size is several times higher, and it grows with the area. So the smallest one also needs the least energy here. A clock of 128 kHz is enough.
2. 150 million samples per second need a clock period of 6.67 ns. `fir_folded` reaches 5.99 ns and is the smallest one that is fast enough. `fir_direct` would make it too, with twice the area.
3. All except `fir_serial` can do it. `fir_folded` is the smallest one, `fir_direct` needs the least energy. We measured them again with `+gap=1`, one sample in every cycle, and the energy per sample is nearly the same as before: 14 pJ for `fir_direct` and 17 pJ for `fir_folded`. So it's 20% less energy against almost 40% more area (with `gating`, 16835 against 12157), and the customer has to say which one hurts more.

</details>

## Exercises

### Exercise 1: read the table like a designer (on paper)

1. Your filter gets 25 million samples per second, and the clock has 100 MHz. How many cycles do you have for each sample? How many multipliers do you need for the eight products, and how many if you use the symmetry?
2. The number of coefficients grows from 8 to 64. Which of the four versions has a problem with its delay, and which with its throughput?
3. A colleague says that `fir_serial` saves power because it's small. What do you answer?

<details>
<summary>Solution</summary>

1. 4 cycles. Eight products in four cycles need 2 multipliers. With the symmetry there are only four products, so 1 is enough. You'll build this one in exercise 2.
2. `fir_direct` has a longer and longer chain of additions in one cycle. `fir_folded` too, in its last stage, but you can cut this stage again. `fir_serial` needs 64 cycles for each sample. `fir_transposed` keeps its delay and its throughput. Only the wire for the new sample gets long, because it goes to all multipliers.
3. Smaller doesn't mean less energy. For each output it does the same eight multiplications, and its wires change more often because the numbers in the multiplier change all the time. In our measurement its logic needs nearly twice the power of `fir_direct`.

</details>

### Exercise 2: the fifth way

**What to build.** The same filter with one multiplier and only four cycles for each sample. Start from the idea of `fir_folded`: first add the two samples that have the same coefficient.

| step | sum of samples | coefficient |
|---|---|---|
| 0 | x[n] + x[n-7] | c0 |
| 1 | x[n-1] + x[n-6] | c1 |
| 2 | x[n-2] + x[n-5] | c2 |
| 3 | x[n-3] + x[n-4] | c3 |

**Rules.**

- Inputs and outputs work as in `fir_serial.sv`. If the sender always has something, there is one output in 4 cycles.
- Only one `*` in your code.
- At most 7000 square microns and 10 ns.

**Before you write**, take the drawing of Fig. 4 and change it. How many bits does the sum of two samples have? How many bits does the product have?

**File:** `labs/19_filter/ex/fir_four.sv`. You may copy parts of `fir_serial.sv`.

**Run:** first the function, then the area and the delay:

```bash
scripts/sim.sh labs/19_filter/ex/fir_four.sv
scripts/synth.sh labs/19_filter/ex/fir_four.sv 10
```

**Done when** the first command ends with `RESULT: PASS` and the second one with `BUDGET: PASS`.

<details>
<summary>Hint 1</summary>

The counter `k` now has 2 bits. In the `case` where `fir_serial` selects the coefficient, select the sum of the two samples too.

</details>

<details>
<summary>Hint 2</summary>

If the results are wrong only for large samples, look at the widths. -128 + -128 is -256, and that needs 9 bits. All signals must be `signed`, otherwise the multiplier takes negative numbers for large positive ones.

</details>

<details>
<summary>Solution</summary>

```systemverilog
// labs/19_filter/ex/fir_four.sv
module fir_four (
  input  logic               clk, rst_n,
  input  logic               in_valid,
  output logic               in_ready,
  input  logic signed [7:0]  x,
  input  logic signed [7:0]  c0, c1, c2, c3,
  output logic               out_valid,
  output logic signed [18:0] y
);
  logic signed [7:0]  d [0:7];
  logic        [1:0]  k;
  logic               run, last;
  logic signed [7:0]  c;
  logic signed [8:0]  s;                          // the sum of two samples
  logic signed [16:0] p;
  assign last     = run && (k == 3);
  assign in_ready = !run || last;

  always_comb
    case (k)
      0:       begin s = d[0] + d[7];  c = c0; end
      1:       begin s = d[1] + d[6];  c = c1; end
      2:       begin s = d[2] + d[5];  c = c2; end
      default: begin s = d[3] + d[4];  c = c3; end
    endcase
  assign p = s * c;

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      run       <= 0;
      k         <= 0;
      out_valid <= 0;
      for (int i = 0; i < 8; i++) d[i] <= 0;
    end else begin
      out_valid <= last;
      if (run) k <= k + 1;
      if (in_ready) run <= in_valid;
      if (in_valid && in_ready) begin
        d[0] <= x;
        for (int i = 1; i < 8; i++) d[i] <= d[i-1];
      end
    end

  always_ff @(posedge clk)
    if (run) y <= (k == 0) ? p : y + p;
endmodule
```

We got 6296 square microns, 4% more than `fir_serial`, for twice the throughput. Of all five versions it's the most interesting one for slow clocks, and nobody sees it in the first formula. A look at the mathematics before you draw is often worth more than hours of optimizing later.

</details>

### Exercise 3: a filter without a multiplier

**What to build.** A camera filter that smooths a line of pixels. Its coefficients never change, they are 1, 4, 6, 4 and 1:

y[n] = (x[n] + 4·x[n-1] + 6·x[n-2] + 4·x[n-3] + x[n-4] + 8) / 16

A line of pixels with the value 0 and a single bright one with 160 becomes:

| n | 0 | 1 | 2 | 3 | 4 | 5 |
|---|---|---|---|---|---|---|
| x | 160 | 0 | 0 | 0 | 0 | 0 |
| y | 10 | 40 | 60 | 40 | 10 | 0 |

**Rules.**

- Pixels have 8 bits and are unsigned. Before the first pixel, all old pixels are 0.
- A new pixel can come at every clock edge, and there can be pauses. A pause doesn't count as a pixel.
- You may use as many stages as you want. `out_valid` must be 1 together with the right `y`.
- No `*` in your code.
- At most 4000 square microns and 4 ns.

**Before you write**, decide which of the four ways is best here. How do you make 4 · x and 6 · x from shifts and additions? What is the largest sum, and how many bits does it need?

**File:** `labs/19_filter/ex/smooth.sv`

**Run:** first the function, then the area and the delay with a limit of 4 ns:

```bash
scripts/sim.sh labs/19_filter/ex/smooth.sv
scripts/synth.sh labs/19_filter/ex/smooth.sv 4
```

**Done when** the first command ends with `RESULT: PASS` and the second one with `BUDGET: PASS`.

<details>
<summary>Hint 1</summary>

The transposed form fits well: each new pixel is needed as x, 4x and 6x, and between two registers there is only one addition. 6x is 4x + 2x.

</details>

<details>
<summary>Hint 2</summary>

The pauses are the difficult part. The registers with the unfinished sums may only move when a new pixel is there. If you calculate 6x one stage earlier, the valid bit needs one more stage too.

</details>

<details>
<summary>Hint 3: only the first pixels are wrong, by 1</summary>

The 8 for rounding belongs to every result. If you add it at the start of the chain, the first results come from registers that never got one. What should these registers contain after the reset?

</details>

<details>
<summary>Solution</summary>

```systemverilog
// labs/19_filter/ex/smooth.sv
module smooth (
  input  logic       clk, rst_n,
  input  logic       in_valid,
  input  logic [7:0] x,
  output logic       out_valid,
  output logic [7:0] y
);
  logic [7:0]  xr;
  logic        v;
  logic [9:0]  x4;                        // 4 * x
  logic [10:0] x6;                        // 6 * x = 4 * x + 2 * x
  logic [7:0]  x1;
  logic        v1;
  logic [11:0] r1, r2, r3, r4, sum;       // the largest sum is 16 * 255 + 8 = 4088

  assign sum = r1 + x1;

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      {out_valid, v1, v} <= 0;
      {r1, r2, r3, r4}   <= {12'd8, 12'd8, 12'd8, 12'd8};    // the 8 for rounding is inside from the start
    end else begin
      {out_valid, v1, v} <= {v1, v, in_valid};
      if (v1) begin
        r4 <= x1 + 12'd8;
        r3 <= r4 + x4;
        r2 <= r3 + x6;
        r1 <= r2 + x4;
      end
    end

  always_ff @(posedge clk) begin
    xr <= x;
    x1 <= xr;
    x4 <= {xr, 2'b00};
    x6 <= {xr, 2'b00} + {xr, 1'b0};
    if (v1) y <= sum[11:4];
  end
endmodule
```

We got 3543 square microns and 3.99 ns. The 8 for the rounding costs nothing here: it is added at the beginning of the chain to a number with 8 bits, and the registers start with 8 after the reset, so that the first four outputs also contain it.

</details>

## Design review: part D

1. "We need the fastest version." What do you ask before you start? (17)
2. A block has a latency of 100 cycles. Is that bad? (17, 18)
3. Your design misses the clock by 0.3 ns. A colleague says: add a pipeline stage. What do you check first? (18)
4. Two versions have the same function. One is half as large as the other. Which one needs less energy? (17, 19)
5. The power is too high, and the report says that 60% of it is in the clock. What do you do? (17)

<details>
<summary>What we would answer</summary>

1. How many results per second are needed, how long one result may take, and which clock there is. If the slow version is fast enough, it's the better one.
2. It depends on who waits. For a stream of data, only the throughput matters, and 100 cycles are 1 µs at 100 MHz. If the next input depends on the result, 100 cycles are a disaster.
3. Which path it is, in PrimeTime or in the report of Genus. If it's part of a loop, a new register changes the function. If the neighbouring stage has time left, moving the register is enough. And everything else that belongs to the item needs the additional delay too.
4. You can't know without measuring. If both do the same operations, the energy can be nearly equal, or the smaller one can be worse.
5. Look for registers that load a new value although nobody needs it, and give them an enable. Then allow clock gating in the synthesis.

</details>

Next: [session 20, from algorithm to RTL](../05_algorithm_to_rtl/01_method.md), the first one of part E
