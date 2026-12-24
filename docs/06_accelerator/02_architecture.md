# Session 25: the architecture

After this session you can turn a list of operations and a time limit into a plan with blocks, and you've built the first block.

> **Before you start:** open a terminal and type `cd ~/WORKSPACE/rtl_design`, then `source scripts/setup/env.sh`. Type all commands of this session there. The files are in `labs/25_architecture/`. Open them in an editor next to this text.

The model from session 24 is ready, and every bit of it is fixed. Before we write any code, we have to decide how many multipliers the chip gets, and which one works at what time.

## The task

A customer finds postcodes on moving parcels. The camera software isn't sure where the digits are, so it cuts out many small pictures and sends them all: 50000 per second. The clock has 100 MHz, that's our usual 10 ns.

So we have 2000 cycles for each picture. The smallest design that can do this wins.

One picture needs 6624 multiplications. With 2000 cycles, that's 3.3 per cycle, so we need at least 4 multipliers. One is not enough, and 100 would be a waste. Do this little division at the beginning of every project. It tells you within a minute what kind of machine you're going to build.

## Three plans

![Three ways to use the time](images/options.svg)

*Fig. 1. When the two layers work.*

**Plan A** has one multiplier that does everything, like a small processor. It needs 6624 cycles, and that's too slow. If the customer had only 10000 pictures per second, it would be the right one.

**Plan B** has nine multipliers. They work on the convolution first, 576 windows and kernels, one per cycle. Then one of them continues with the dense layer. That's 2016 cycles, just a bit too much. And the results of the first layer need a memory in the meantime.

**Plan C** gives each layer its own hardware, and both work at the same time. As soon as the convolution has a value, the next block takes it. No layer waits until the previous one has finished the picture, so nothing has to be stored except a few lines. This is called a streaming architecture.

We take plan C. You know this idea from session 18: it's a pipeline. Only the stages are larger, and each one needs many cycles.

![The blocks](images/blocks.svg)

*Fig. 2. The chip. The numbers on the arrows are the values for one picture.*

How long does a picture take? Each block can be the slow one, so calculate it for each of them:

| block | work for one picture | cycles |
|---|---|---|
| `conv_layer` | 144 windows with 4 cycles, and 52 pixels that don't complete a window | 628 |
| `pool4` | 576 values | 576 |
| `dense` | 144 values with 10 cycles | 1440 |

The slowest one decides, as in every pipeline: at least 1440 cycles, plus the times when the dense layer has nothing to do. We expect something between 1440 and 2000. You'll measure it in session 26. And yes, the nine multipliers will have a lot of free time. Remember this for session 27.

## Blocks that wait for each other

`dense` takes a new value only every ten cycles. If `pool4` has one earlier, it has to wait, then `conv_layer` has to wait, and in the end the camera has to wait too. Every arrow in Fig. 2 is therefore a handshake with `valid` and `ready` from session 12. No block has to know how fast the others are. You can replace one of them later without touching the rest.

This works without a central controller. It's worth a lot: a state machine that knows everything about four blocks is the kind of thing that nobody dares to change after a year.

## The first block

Open `labs/25_architecture/conv_layer.sv`. It's `conv3` from session 23 with two changes: four kernels take turns, and the pipeline can stop.

![Four kernels for each window](images/conv_schedule.svg)

*Fig. 3. a, b and c are pixels, a0 to a3 the four results for the window that a completes.*

The window stays the same for four cycles. The counter `k` selects the kernel:

```systemverilog
assign have     = fresh || waiting;
assign in_ready = !have || (step && k == 3);   // the next pixel would move the window
```

`fresh` comes from `window3` and is 1 in the first cycle of a new window. `waiting` remembers it until all four kernels are done. If there's no complete window, which happens in the first two lines and in the first two columns of the picture, the next pixel can come at once.

And now the stop. If the last register is full and the next block doesn't take the value, nothing may move:

```systemverilog
assign step = !out_valid || out_ready;
```

![All stages stand still](images/stall.svg)

*Fig. 4. `out_ready` is 0 for three cycles. All stages keep their values.*

`step` is the enable of all registers in the pipeline. This is the simplest way to stop one. Everything stops together, so nothing gets lost and nothing is counted twice. It has a price: one signal goes to all registers, and in a large design it becomes the slowest path. For our chip it's fine.

There is one more difference to session 23. `window3` now counts the lines to the end and starts again, because the next picture follows directly.

Run the test. It sends three digits and compares every value with the Python model. The third picture comes with pauses, and the results have to wait at random times:

```bash
scripts/sim.sh labs/25_architecture/tb_conv_layer.sv
```

```
first picture finished after 633 cycles, the second one 628 cycles later
RESULT: PASS
```

628 cycles, as in the table.

## Weights without a memory

Where are the weights? They never change, so they don't need a memory that you can write. The script `make_rom.py` has written them into two SystemVerilog files, as a `case` with constants. Open `weight_rom.sv`:

```systemverilog
case (n)
  8'd0: w = 40'h...;
  8'd1: w = 40'h...;
```

It's a truth table with 8 inputs and 40 outputs, one line for each of the 144 values, with the ten weights in it. The synthesis tool turns it into gates like any other logic. This is a ROM, a memory that can only be read.

These are 5760 bits. In flip-flops they would need about 35 square microns each, or 200000 in total. What's your guess for the ROM? Synthesize it, together with the first layer and the window alone (this takes a few minutes, the nine multipliers are the reason):

```bash
scripts/synth.sh labs/25_architecture/weight_rom.sv labs/25_architecture/window3.sv labs/25_architecture/conv_layer.sv 10
```

```
design             param    limit ns   area um2   delay ns   cells    FFs
weight_rom         -              10       5057       4.97     914      0
window3            -              10      10290       6.12     846    305
conv_layer         -              10      30548      10.00    3230    528
```

Less than one square micron per bit, 40 times less than a flip-flop. A constant isn't stored anywhere. It only decides which gates are there. The tool also finds common parts, and a random table can still be made smaller in this way.

The price: these weights are in the chip forever. If the customer wants to read letters next year, you need new masks. Products usually keep the weights in an SRAM for this reason. For us the ROM is right, because it lets us see the arithmetic.

The last line of the table is interesting, too. A third of the first layer is the window with its two lines, although our pictures are only 14 pixels wide. The rest is mostly the nine multipliers. And the delay is exactly 10.00 ns. The tool has made the gates as small as the limit allows, and there is nothing left. The slowest path in the whole chip is going to be here.

## Exercises

In exercises 2 and 3 you build the next two blocks. You'll find them again in session 26, where the whole chip is put together. (The folder `labs/26_digit_reader` has our versions of them. Try your own first.)

### Exercise 1: other customers (on paper)

1. A customer has only 8000 pictures per second, at 100 MHz. Which plan do you take, and how many cycles does it have for a picture?
2. Another one has 1 million pictures per second. How many multipliers do you need at least?
3. For the second customer you build plan C, and each layer should need at most 100 cycles. How many multipliers does each layer get? (The convolution has 5184 multiplications, the dense layer 1440.) There are only 196 pixels. What else has to change?
4. In plan B, how many bits do you have to store between the two layers? And in plan C, how much does `pool4` have to remember?

<details>
<summary>Solution</summary>

1. 12500 cycles. Plan A with one multiplier needs a bit more than 6624. It's the smallest one.
2. 100 cycles, so 66.2 multiplications per cycle, at least 67.
3. 52 and 15 (5184 / 100 and 1440 / 100, rounded up). In practice you'd take a number that fits the loops, for example 54, six windows with one kernel. The pixels have to come faster than one per cycle, at least two at the same time. The data gets in the way before the arithmetic does.
4. If you do the max pooling at once, plan B stores 144 values with 8 bits, 1152 bits. In plan C, `pool4` remembers one maximum for each pair in a line, 6 · 4 = 24 values, and 4 for the left neighbour: 224 bits. And this only works because the dense layer takes the values in the same order in which they come.

</details>

### Exercise 2: max pooling for four channels

**What to build.** `maxpool` from session 23, for the stream that comes out of `conv_layer`. The values of the four channels come one after the other: window 0 with channel 0, 1, 2, 3, then window 1 with channel 0, 1, 2, 3, and so on. There are 12 windows in a line and 12 lines.

| | window 0 | window 1 |
|---|---|---|
| line 0 | 5 100 3 8 | 7 102 1 9 |
| line 1 | 2 110 4 0 | 6 105 2 1 |
| out, after the last line | **7 110 4 9** | |

**Rules.**

- Both sides have a handshake. A value counts only in a cycle with `valid` = 1 and `ready` = 1.
- As long as `out_valid` is 1 and `out_ready` is 0, `out` must not change.
- If nobody waits, the block takes one value in each cycle.
- After 12 lines the next picture follows directly.
- At most 9500 square microns and 10 ns.

**Before you write**, answer: how many maxima do you have to store for one line? And how many left neighbours, now that the four channels come in turn?

**File:** `labs/25_architecture/ex/pool4.sv`

**Run:** first the function, then the area and the delay:

```bash
scripts/sim.sh labs/25_architecture/ex/pool4.sv
scripts/synth.sh labs/25_architecture/ex/pool4.sv 10
```

**Done when** the first command ends with `RESULT: PASS` and the second one with `BUDGET: PASS`.

<details>
<summary>Hint 1</summary>

Begin with your `maxpool`. Add a counter for the channel in front of the counter for the column. The storage for the left neighbour becomes an array with 4 places, the one for the maxima gets 6 · 4.

</details>

<details>
<summary>Hint 2</summary>

The handshake is the one of a single pipeline stage: `in_ready = !out_valid || out_ready`. Define `take = in_valid && in_ready`, and let nothing change without it, neither the counters nor the storage.

</details>

<details>
<summary>Solution</summary>

```systemverilog
// labs/25_architecture/ex/pool4.sv
module pool4 (
  input  logic       clk, rst_n,
  input  logic       in_valid,
  output logic       in_ready,
  input  logic [7:0] value,
  output logic       out_valid,
  input  logic       out_ready,
  output logic [7:0] out
);
  logic [7:0] best [0:23];               // 6 pairs with 4 channels: the larger one of each pair in the upper line
  logic [7:0] left [0:3];
  logic [7:0] pair, above;
  logic [1:0] c;                         // channel
  logic [3:0] x;                         // column, 0 to 11
  logic       lower, take, last;
  logic [4:0] place;

  assign in_ready = !out_valid || out_ready;
  assign take     = in_valid && in_ready;
  assign place    = {x[3:1], c};
  assign pair     = (left[c] > value) ? left[c] : value;
  assign above    = best[place];
  assign last     = (c == 3) && (x == 11);

  always_ff @(posedge clk)
    if (take) begin
      if (!x[0])       left[c] <= value;
      else if (!lower) best[place] <= pair;
      else             out <= (above > pair) ? above : pair;
    end

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      {x, c}    <= 0;
      lower     <= 0;
      out_valid <= 0;
    end else begin
      if (in_ready) out_valid <= in_valid && lower && x[0];
      if (take) begin
        {x, c} <= last ? 0 : {x, c} + 1;
        if (last) lower <= !lower;
      end
    end
endmodule
```

We got 8750 square microns. `{x, c}` is one counter with 6 bits. It counts the channels and carries over into the column by itself.

</details>

### Exercise 3: the dense layer

**What to build.** The second layer with one multiplier: 144 values come in, ten scores go out. Each value is needed ten times, once for each digit. It's `matvec` from session 22 with ten sums, a bias and weights from a ROM.

For each value x number n: score[d] = score[d] + x · w[n][d], for d = 0 to 9. At the beginning of a picture, score[d] is the bias of digit d.

| part | what it does |
|---|---|
| `weight_rom` | you give it `n`, and in the same cycle you get all ten weights in `w`: digit d in `w[4*d +: 4]`. The biases are in `bias[8*d +: 8]`. All of them are signed |
| `x` | 8 bits **without** a sign |
| `score` | the finished scores, digit 0 first, with `out_valid` = 1 for each of them |

**Rules.**

- Only one multiplier. A value takes ten cycles, and in the last one `in_ready` is 1.
- The scores can come out one per cycle or with pauses. Nobody will stop them, so there's no `out_ready`.
- The next picture can follow directly. Five pictures may take at most 1440 cycles each.
- At most 14000 square microns and 10 ns.

**Before you write**, make a plan for two cycles: in the first one you select the weight and store it, in the second one you multiply and add. And think about the ten sums. If you write `y[d] <= y[d] + p`, you need a multiplexer with ten inputs in front of the adder. Is there a cheaper way to bring the right sum to it?

**File:** `labs/25_architecture/ex/dense.sv`

**Run:** first the function, then the area and the delay:

```bash
scripts/sim.sh labs/25_architecture/ex/dense.sv
scripts/synth.sh labs/25_architecture/ex/dense.sv 10
```

**Done when** the first command ends with `RESULT: PASS` and the second one with `BUDGET: PASS`.

<details>
<summary>Hint 1</summary>

The sums are always used in the same order: 0, 1, 2, ... 9, 0, 1. So they can go round in a circle. In each cycle all of them move by one place, and the adder sits at one fixed point.

![Ten sums in a circle](images/ring.svg)

*Fig. 5. The sum that is needed next is always in y0.*

</details>

<details>
<summary>Hint 2</summary>

For the last value of a picture, number 143, each new sum is a finished score. They come out in the right order, one per cycle. You don't need any additional state to send them.

</details>

<details>
<summary>Hint 3</summary>

`wr * x` is wrong if one side is signed and the other one isn't: then SystemVerilog calculates both without a sign. Write `$signed({1'b0, x})`.

</details>

<details>
<summary>Solution</summary>

```systemverilog
// labs/25_architecture/ex/dense.sv
module dense (
  input  logic               clk, rst_n,
  input  logic               in_valid,
  output logic               in_ready,
  input  logic        [7:0]  x,
  output logic               out_valid,
  output logic signed [16:0] score
);
  logic        [39:0] w;
  logic        [79:0] bias;
  logic        [7:0]  n;                 // number of the value, 0 to 143
  logic        [3:0]  d;                 // number of the digit, 0 to 9
  logic signed [16:0] y [0:9], next;     // the sum that is needed next is always y[0]
  logic signed [3:0]  wr;
  logic signed [7:0]  br;
  logic        [7:0]  xr;
  logic               valid, first, last;

  weight_rom rom (.n, .w, .bias);
  assign in_ready = (d == 9);

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      n         <= 0;
      d         <= 0;
      valid     <= 0;
      out_valid <= 0;
    end else begin
      valid     <= in_valid;
      out_valid <= valid && last;
      if (in_valid) begin
        d <= (d == 9) ? 0 : d + 1;
        if (d == 9) n <= (n == 143) ? 0 : n + 1;
      end
    end

  always_ff @(posedge clk) begin
    if (in_valid) begin                  // stage 1: fetch the weight
      wr    <= w[4*d +: 4];
      br    <= bias[8*d +: 8];
      xr    <= x;
      first <= (n == 0);
      last  <= (n == 143);
    end
    if (valid) begin                     // stage 2: multiply and add
      y[9] <= next;
      for (int i = 0; i < 9; i++) y[i] <= y[i+1];
    end
  end
  assign next  = (first ? br : y[0]) + wr * $signed({1'b0, xr});
  assign score = y[9];
endmodule
```

We got 12717 square microns, and 40% of it is the ROM. The circle isn't free. All ten sums move in every cycle, and that needs more power than changing only one of them. We chose the smaller area.

</details>

Next: [session 26, the complete chip](03_chip.md)
