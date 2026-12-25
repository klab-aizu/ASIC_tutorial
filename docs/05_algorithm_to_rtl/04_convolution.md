# Session 23: image convolution

After this session you can process a picture while it streams through your chip, without ever storing all of it.

> **Before you start:** open a terminal and type `cd ~/WORKSPACE/rtl_design`, then `source scripts/setup/env.sh`. Type all commands of this session there. The files are in `labs/23_convolution/`. Open them in an editor next to this text.

A camera sends its picture pixel by pixel: the first line from left to right, then the second one, and so on. Many useful things can be done by looking at one small window at a time. You can blur a picture, sharpen it, or find edges. The first layers of a neural network for images do exactly this, thousands of times.

## A small window

Take a window of 3 × 3 pixels. Multiply each pixel by a weight, and add the nine products. That's one pixel of the new picture. Then move the window by one pixel and do it again. The nine weights are called the kernel, and the operation is called convolution.

Two kernels, and what they do:

| blur, divided by 16 | edges |
|---|---|
| 1 2 1 | -1 -1 -1 |
| 2 4 2 | -1 8 -1 |
| 1 2 1 | -1 -1 -1 |

The left one calculates an average in which the middle counts most. The right one compares the pixel in the middle with its eight neighbours. If all of them are equal, the result is 0. Results below 0 become 0, and results above 255 become 255.

![Original, blurred, and edges](images/conv_pictures.png)

*Fig. 1. The test picture, and what our design makes of it. The two results have 62 × 46 pixels, because the window has to stay inside the picture of 64 × 48.*

## The naive way

In a program you would load the picture into memory and use two loops for the position and two for the window. Count the accesses: nine reads for each pixel of the result. The memory gives one number per cycle, so you need nine cycles for each pixel, while the camera sends one in each cycle. And you need a memory for the whole picture. For a film in full HD (1920 × 1080), that's 2 million bytes, only to look at nine of them.

You know from the last session what to ask: is something read more than once? Yes, each pixel is read nine times, because it's in nine windows.

## Only two lines

When a new pixel arrives, which of the old ones do we still need?

![Which pixels are still needed](images/window_slide.svg)

*Fig. 2. The new pixel completes the window. The next windows need the grey ones. Everything above them can be forgotten.*

Two lines and a few pixels, no matter how high the picture is. For full HD that's 2 · 1920 bytes in place of 2 million.

The circuit for it is one of the most beautiful ones in this course:

![Two line buffers and nine registers](images/line_buffers.svg)

*Fig. 3. `window3.sv`. Each line buffer gives out the pixel from the same column, one line higher.*

Follow one pixel. It comes in at the bottom, moves through the three registers to the left, and is also stored in `line1` at the place of its column. One line later, this place is needed for a new pixel. At this moment the old one is read, goes into the middle line of the window, and moves on to `line2`. One more line later it appears in the top line. So each pixel is read from a memory only twice, and nine values are ready in every cycle.

Open `window3.sv`. This is its heart:

```systemverilog
line1[x] <= pixel;       // each column moves one line up
line2[x] <= above1;
```

`above1` is `line1[x]`, the old value. Both lines use the same address `x`, and it's simply a counter for the column.

The output `out_valid` is 1 only when the window is completely inside the picture: from the third line and the third column on.

## The rest is a pipeline

![The pipeline behind the window](images/conv_pipe.svg)

*Fig. 4. `conv3.sv`. Nine multipliers, then two stages of additions.*

You can read `conv3.sv` without help by now. Check the widths before you go on. A pixel has 8 bits and no sign, and the kernel has 8 bits with a sign. How many bits does the product need, and how many do nine of them need?

The product is between 255 · (-128) = -32640 and 255 · 127 = 32385, so it fits into 16 signed bits. But a pixel must first get a 0 in front to become a signed number, and 9 × 8 bits give 17. We keep these 17 bits. The tool finds out by itself that the highest two are always equal. Nine products are at most 9 · 32640 = 293760, and that needs 20 bits. The 21 bits in the code are on the safe side.

## See the picture

Here the model makes the test picture itself, and the right answers for both kernels: `gen_conv3.py`. Run the testbench:

```bash
scripts/sim.sh labs/23_convolution/tb_conv3.sv
```

```
blur  2852 pixels came, the first one after 134 cycles, the last one before cycle 3080
edges 2852 pixels came, the first one after 185 cycles, the last one before cycle 4119
RESULT: PASS
```

The first result comes after two lines and a few pixels: 2 · 64 + 3 pixels, and 3 more cycles for the pipeline. That's the latency. After that there is one result for each pixel. In the second run the testbench makes pauses, so it takes longer.

The testbench also writes the results as pictures. Open them with an image viewer:

```bash
eog work/sim/conv3/edges.pgm
```

(`eog` is the viewer of the GNOME desktop. Every other program that can open PGM files will do.) Press `+` a few times to make it larger. You should see the right picture of Fig. 1. `input.pgm` and `blur.pgm` are in the same folder.

For image processing, look at the picture even when the test passes. A wrong line or a shifted column is something you see at once.

## Where the area goes

Nine multipliers, or two short lines of pixels: what is larger? Write down your guess. Then synthesize the design for three widths of the picture:

```bash
scripts/synth.sh labs/23_convolution/conv3.sv W=16 W=32 W=64 10
```

```
design             param    limit ns   area um2   delay ns   cells    FFs
conv3              W=16           10      32265       8.37    3282    544
conv3              W=32           10      41258       8.56    3968    801
conv3              W=64           10      58885       8.79    5433   1314
```

Each additional column costs about 550 square microns, for two pixels. That's 34 for each bit. Everything else, with the nine multipliers, needs about 23500. So with a width of 43 pixels both are equal, and with 64 pixels the line buffers are 60% of the design.

For full HD, the two lines would need more than a million square microns, about 45 times as much as all the calculating. Nobody makes them from flip-flops. In session 14 you saw the SRAM macro for 1024 words of 8 bits. Four of them are enough here, with 812000 square microns, and a denser memory from a commercial factory would shrink this a lot more.

This is the usual picture in a real accelerator. You think about the multipliers, and most of the area is memory.

## What about the border?

Our result is smaller than the picture. If you need the same size, you pretend that there is a border of zeros around it. This is called padding. In hardware it means two things: the window needs multiplexers that put in zeros at the edges, and after the last pixel the design has to go on for one more line to push out the rest. It isn't difficult, but the counters need care. Many neural networks don't use padding for this reason, and ours in part F won't either.

## Exercises

### Exercise 1: how much memory? (on paper)

1. A camera sends 1920 × 1080 pixels with 8 bits each. How many bits do the line buffers need for a window of 3 × 3? And for 5 × 5?
2. The camera sends 60 pictures per second. What clock does the design need at least, with one pixel in each cycle?
3. How many multiplications per second does the 3 × 3 convolution do?
4. The camera is turned by 90 degrees and sends 1080 × 1920. What changes?
5. Your design has nine multipliers, but it gets only one pixel in every 9 cycles. What would you change?

<details>
<summary>Solution</summary>

1. 2 · 1920 · 8 = 30720 bits, and 4 · 1920 · 8 = 61440 bits. A window with n lines needs n - 1 line buffers.
2. 1920 · 1080 · 60 = 124.4 million pixels per second, so at least 124.4 MHz. (Real cameras also have pauses between the lines, so the pixel clock is higher, 148.5 MHz for this format.)
3. Nine times as many: 1.12 billion. That's why this is done in hardware.
4. The lines are shorter, so the line buffers need only 1080 pixels each. The clock stays the same.
5. One multiplier is enough. A counter goes through the nine fields of the window, as in `fir_serial`. The line buffers stay as they are.

</details>

### Exercise 2: make it smaller

**What to build.** Neural networks often make a picture half as wide and half as high, and keep only the largest value of each 2 × 2 pixels. This is called max pooling.

| line | pixels in | pixels out |
|---|---|---|
| 0 | 3 7 1 0 | |
| 1 | 5 2 4 9 | 7 9 |
| 2 | 8 8 6 5 | |
| 3 | 1 0 7 2 | 8 7 |

**Rules.**

- The pixels come line by line. The width `W` is even. After the last line, the next picture follows directly.
- There can be pauses between the pixels.
- `out_valid` is 1 for one cycle for each result. It may come any number of cycles after the last pixel it needs.
- At most 3800 square microns and 10 ns, for `W` = 16.

**Before you write**, ask the question from Fig. 2: when the second line comes, what do you still have to know about the first one? A complete line is more than you need, and it won't fit into the budget.

**File:** `labs/23_convolution/ex/maxpool.sv`

**Run:** first the function, then the area and the delay:

```bash
scripts/sim.sh labs/23_convolution/ex/maxpool.sv
scripts/synth.sh labs/23_convolution/ex/maxpool.sv 10
```

**Done when** the first command ends with `RESULT: PASS` and the second one with `BUDGET: PASS`.

<details>
<summary>Hint 1</summary>

From the upper line you need only the larger one of each pair. That's `W/2` numbers.

</details>

<details>
<summary>Hint 2</summary>

There are four kinds of pixels: left or right, upper or lower line. Write down for each kind what happens. Only one of the four makes a result.

</details>

<details>
<summary>Solution</summary>

```systemverilog
// labs/23_convolution/ex/maxpool.sv
module maxpool #(parameter W = 16) (
  input  logic       clk, rst_n,
  input  logic       in_valid,
  input  logic [7:0] pixel,
  output logic       out_valid,
  output logic [7:0] out
);
  logic [7:0] best [0:W/2-1];            // the larger one of each pair in the upper line
  logic [7:0] left, pair, above;
  logic [$clog2(W)-1:0] x;
  logic       lower;                     // 1 in every second line

  assign pair  = (left > pixel) ? left : pixel;
  assign above = best[x / 2];

  always_ff @(posedge clk)
    if (in_valid) begin
      if (!x[0])       left <= pixel;
      else if (!lower) best[x / 2] <= pair;
      else             out <= (above > pair) ? above : pair;
    end

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      x         <= 0;
      lower     <= 0;
      out_valid <= 0;
    end else begin
      out_valid <= in_valid && lower && x[0];
      if (in_valid) begin
        x <= (x == W - 1) ? 0 : x + 1;
        if (x == W - 1) lower <= !lower;
      end
    end
endmodule
```

We got 3264 square microns. With a complete line in the buffer it would need 64 more flip-flops.

</details>

### Exercise 3: edges with a direction

**What to build.** The Sobel filter finds edges with two kernels, one for each direction. The input is a complete window, as it comes out of `window3`:

| w0 | w1 | w2 |
|---|---|---|
| **w3** | **w4** | **w5** |
| **w6** | **w7** | **w8** |

- gx = (w2 + 2·w5 + w8) - (w0 + 2·w3 + w6), the right side minus the left side
- gy = (w6 + 2·w7 + w8) - (w0 + 2·w1 + w2), the bottom minus the top
- out = |gx| + |gy|, but at most 255

**Rules.**

- A new window can come in every cycle.
- You may use as many stages as you want. `out_valid` must be 1 together with the right `out`.
- No `*` in your code.
- At most 5000 square microns and **5 ns**.

**Before you write**, find the bits: how large can the sum of one side get? How large can |gx| + |gy| get? And think about the sign. Is there a way to get |gx| without a negative number anywhere?

**File:** `labs/23_convolution/ex/sobel.sv`

**Run:** first the function, then the area and the delay, this time with a limit of 5 ns:

```bash
scripts/sim.sh labs/23_convolution/ex/sobel.sv
scripts/synth.sh labs/23_convolution/ex/sobel.sv 5
```

**Done when** the first command ends with `RESULT: PASS` and the second one with `BUDGET: PASS`.

<details>
<summary>Hint 1</summary>

A side is at most 4 · 255 = 1020, so 10 bits. Calculate the four sides in the first stage. In the second stage, compare the right side with the left one, and subtract the smaller one from the larger one.

</details>

<details>
<summary>Hint 2</summary>

`w[0] + w[3] * 2 + w[6]` is a sum of numbers with 8 bits. If you assign it to a signal with 10 bits, it's calculated with 10 bits. If you use it directly inside a comparison, it isn't always. Give each sum its own signal.

</details>

<details>
<summary>Solution</summary>

```systemverilog
// labs/23_convolution/ex/sobel.sv
module sobel (
  input  logic        clk, rst_n,
  input  logic        in_valid,
  input  logic [71:0] win,
  output logic        out_valid,
  output logic [7:0]  out
);
  logic [7:0]  w [0:8];
  logic [9:0]  right1, left1, low1, top1;       // up to 4 * 255
  logic [9:0]  ax2, ay2;
  logic [10:0] sum;
  logic        v1, v2;

  always_comb
    for (int i = 0; i < 9; i++) w[i] = win[8*i +: 8];
  assign sum = ax2 + ay2;

  always_ff @(posedge clk) begin
    right1 <= w[2] + {w[5], 1'b0} + w[8];       // stage 1: four sums
    left1  <= w[0] + {w[3], 1'b0} + w[6];
    low1   <= w[6] + {w[7], 1'b0} + w[8];
    top1   <= w[0] + {w[1], 1'b0} + w[2];
    ax2    <= (right1 > left1) ? right1 - left1 : left1 - right1;   // stage 2: the differences without sign
    ay2    <= (low1 > top1)    ? low1 - top1    : top1 - low1;
    out    <= (sum > 255) ? 255 : sum;          // stage 3
  end
  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) {out_valid, v2, v1} <= 0;
    else        {out_valid, v2, v1} <= {v2, v1, in_valid};
endmodule
```

We got 4219 square microns and 4.93 ns. If you like, connect it to `window3` and run it on the test picture.

</details>

## Design review: part E

1. A colleague gives you a Python script and asks for the chip. What do you do in the first hour? (20)
2. Your results differ from the model in the last bit, in one of 1000 cases. Is this good enough? (20)
3. You need a function that you've never seen in hardware, for example a logarithm. How do you start? (21)
4. "Our new accelerator has 1024 multipliers." What do you ask? (22)
5. A block has to work on a stream, but it needs data from the past. How do you find out how much memory it needs? (23)

<details>
<summary>What we would answer</summary>

1. Run it and understand it. Count its operations, ask how many results per second are needed, and look for a version that goes through the data only once. No RTL yet.
2. Find out where it comes from. If it's a different rounding, change one of the two so that they are equal. If you accept small differences, you'll also accept the next real bug.
3. Look for a way to find the result bit by bit with additions and shifts, or to calculate it from a small table. Then write it in Python and measure the error before you draw anything.
4. How wide is the memory, and how many of the multipliers have work to do on average? With too little data they mostly wait.
5. Take the newest input and ask which of the old ones will still be needed by any later result. This is the minimum. Then look for a smaller form of the same information, like the maxima in exercise 2.

</details>

Next: [session 24, a network that reads digits](../06_accelerator/01_network.md)
