# Session 27: make it better

After this session you can look at a design that works, find out what holds it back, and change the right thing.

> **Before you start:** open a terminal and type `cd ~/WORKSPACE/rtl_design`, then `source scripts/setup/env.sh`. Type all commands of this session there. The files are in `labs/27_improve/`. Open them in an editor next to this text.

The digit reader from session 26 does its job: 1884 cycles for a picture, 2000 are allowed. You could stop here. But the customer builds a million of them, and every square micron costs money. Now you have something that you didn't have at the beginning: numbers from a real design. Use them.

The folder contains three versions of the chip. `digit_1.sv` is the one from session 26. We'll look at the other two step by step.

## Step 1: balance

Go back to Fig. 1 of session 26. In a lower line, the nine multipliers of the convolution work for 8 cycles and then wait for 36. They need the largest part of the area and do nothing most of the time. The dense layer has a single small multiplier and is always late.

So we take something away from the fast block and give it to the slow one:

| | version 1 | version 2 |
|---|---|---|
| multipliers in the convolution | 9 | 3 |
| cycles for a window | 4 | 12 |
| multipliers in the dense layer | 1 | 2 |
| cycles for a value | 10 | 5 |
| cycles for two windows: convolution | 8 | 24 |
| cycles for two windows: dense layer | 40 | 20 |

Version 2 has 5 multipliers where version 1 has 10. Guess: is it slower or faster? The convolution decides the speed now. 144 windows with 12 cycles and 52 other pixels, that's 1780. It should even be a bit faster.

Then we connected the new blocks like the old ones and ran the test. It needed 2054 cycles, more than the customer allows.

## Bursts

The calculation above isn't wrong. The averages are right, and on average the dense layer is fast enough. But the values don't come evenly. The pooling gives four values in 12 cycles, and then nothing for the next 12. The dense layer needs 5 cycles for each of them. When the second one arrives, the first one is still in work. The value waits, the pooling waits, the convolution has to stop, and nobody ever gives this time back.

You know the solution from session 13. A queue takes the burst and gives it out at a steady pace:

![Values come in bursts](images/queue.svg)

*Fig. 1. With a queue. The dense layer finishes the four values before the next group comes.*

How deep must it be? In Fig. 1, there are at most three values that wait or are in work. One of them has a place in the output register of the pooling. So a queue for **two** values is enough. Our `fifo.sv` from session 13 does it, with `DEPTH` = 2. Now run version 2:

```bash
scripts/sim.sh labs/27_improve/digit_2.sv
```

```
200 pictures, 198 read correctly, one result every 1780 cycles
RESULT: PASS
```

Exactly 1780. Two bytes of storage are worth 274 cycles for each picture.

Remember this pattern. When two blocks fit on average and the system is still too slow, look for bursts, and put a small queue between the two.

Look at `conv_three.sv` and `dense_two.sv` to see how a block changes when it gets fewer or more multipliers. In `conv_three`, a second counter goes through the lines of the window, and the three sums are added up in one register. In `dense_two`, the circle of sums moves by two places. At the end two scores are finished at the same time, but `argmax` takes only one. So the scores stay in the registers and go out one by one.

## Step 2: smaller numbers

Look at the storage now: the lines of the picture, the window, and the maxima all have 8 bits for each value. In session 24 we asked how many bits the weights need. We haven't asked this for the pixels.

| kernels | weights | pixels | values after layer 1 | 5000 pictures | test set |
|---|---|---|---|---|---|
| 8 | 4 | 8 | 8 | 97.44% | 97.07% |
| **5** | **4** | **4** | **4** | **96.92%** | **96.47%** |
| 5 | 4 | 2 | 4 | 96.40% | 95.86% |
| 5 | 4 | 1 | 4 | 91.72% | 91.44% |

With 4 bits for each pixel, 16 shades of grey, the network makes 60 more mistakes in 10000 pictures. All the storage gets half as large, and the multipliers shrink even more. Even with 2 bits, black, dark grey, light grey and white, it's surprisingly good.

Version 3 is version 2 with the bold line of the table. The scores need only 13 bits now. Run the model for this version:

```bash
python labs/24_network/model.py small
```

```
198 of 200 digits are right, wrong: number 149 number 167
a score is always between -3018 and 2176
```

(On our 200 pictures, both versions make the same two mistakes. You need the large test set to see a difference of 0.6%.) Run the circuit:

```bash
scripts/sim.sh labs/27_improve/digit_3.sv
```

## What did we get?

Write down your guesses for the area of all three. Then synthesize them (this takes about five minutes, version 1 is the slow one):

```bash
scripts/synth.sh labs/27_improve/digit_1.sv labs/27_improve/digit_2.sv labs/27_improve/digit_3.sv 10
```

```
design             param    limit ns   area um2   delay ns   cells    FFs
digit_1            -              10      53334      10.00    5697   1000
digit_2            -              10      45142       9.94    4942    900
digit_3            -              10      27879       8.65    3147    538
```

Were you surprised by version 2? It has half as many multipliers, but it's only 15% smaller. Synthesize the parts, and you see why:

| part | version 1 | version 2 | version 3 |
|---|---|---|---|
| convolution | 30548 | 19614 | 9524 |
| of this, the window and the two lines | 10290 | 10290 | about half |
| dense layer | 12717 | 14986 | 12240 |

A third of the convolution was storage, and it stays. The pooling stays the same as well, and the dense layer has grown. If you take something away from only one part of a design, you win only there. (For computers, this is known as Amdahl's law.)

Version 3 makes everything smaller at the same time, the storage, the multipliers, the adders and the sums. It's about half as large as version 1. And we got the largest step by changing the algorithm.

## And the energy?

Measure all three with the same work: a new picture every 2000 cycles, five pictures. PrimeTime calculates the power from the simulated gates. Run it (this takes about five minutes):

```bash
scripts/power.sh labs/27_improve/digit_1.sv labs/27_improve/digit_2.sv labs/27_improve/digit_3.sv +n=5 +every=2000
```

```
design             area um2 clock uW  registers    logic   all uW   time us  energy nJ
digit_1               53334     3280        242      532     4054      99.4     403.13
digit_2               45142     2953        198      684     3835      98.3     376.98
digit_3               27879     1768        138      254     2161      98.3     212.43
```

The nine or five multipliers aren't the largest item here. It's the clock, with about 80% of the power, as in session 17. Most registers in this chip keep their values most of the time, for example the lines of the picture. Nearly all of them have an enable, so Genus can stop their clock. Run the same measurement with `gating`:

```bash
scripts/power.sh labs/27_improve/digit_1.sv labs/27_improve/digit_2.sv labs/27_improve/digit_3.sv +n=5 +every=2000 gating
```

```
design             area um2 clock uW  registers    logic   all uW   time us  energy nJ
digit_1               45624     1020        210      330     1559      99.4     155.03
digit_2               39235      837        189      658     1683      98.3     165.44
digit_3               24795      618        124      208      950      98.3      93.39
```

One word on the command line saves more than half of the energy, and 11 to 15% of the area. Nearly every chip is built this way today.

Now look at version 2. With `gating`, it needs a bit more energy than version 1, although it's smaller. Both do the same 6624 multiplications for a picture. But the logic of version 2 needs twice as much power for them. One reason: in version 1, a pixel stays at its multiplier for four cycles and only the kernel changes. In version 2, both inputs change in every cycle. A smaller circuit doesn't automatically save energy. You've seen the same thing in session 17.

Version 3 wins in both columns: 19 nJ for each digit, 60% of version 1 with the same trick.

## Exercises

### Exercise 1: find the slow block (on paper)

1. Version 2 gets a dense layer with 5 multipliers, which needs 2 cycles for a value. How many cycles does a picture need now?
2. A colleague wants to make version 1 faster and doubles the multipliers of the convolution to 18. What do you say?
3. In version 2, a queue for 2 values was enough. The chip gets 8 kernels, still with 3 multipliers in the convolution and 5 cycles for a value in the dense layer. How many values come in a burst, and in which time? Is the dense layer still fast enough on average?
4. An idea to save area: the ten sums in the dense layer of version 2 get 15 bits instead of 17, because none of the 10000 test pictures needed more. Do you accept it?

<details>
<summary>Solution</summary>

1. 1780, the same as before. The convolution decides.
2. Nothing gets faster, because the convolution already waits most of the time. The dense layer needs more multipliers.
3. A window needs 24 cycles now. 8 values come within 24 cycles, and then nothing for 24 cycles. On average that's 40 cycles of work in 48 cycles, so it's fast enough. The queue has to be deeper: after 24 cycles the dense layer has finished fewer than 5 of the 8 values.
4. No. 15 bits are only safe for the pictures that we've tried. If a sum overflows, its sign changes, and the best digit suddenly has the worst score. The saving is small as well, 20 flip-flops and a few adder bits. If you really need it, let the sums stop at the largest number.

</details>

### Exercise 2: do nothing, quickly

**What to build.** ReLU turns every negative result into 0. In our test pictures, 39% of the values that arrive at the dense layer are 0. Such a value changes no sum, but the layer spends ten cycles on it, like on any other. Change the dense layer so that it takes a 0 in a single cycle.

| values that come in | cycles before | cycles after |
|---|---|---|
| 12, 7, 200 | 30 | 30 |
| 12, 0, 0, 200 | 40 | 22 |

**Rules.**

- The file contains the dense layer from session 26. The scores must stay the same, to the last bit.
- 25 pictures may take at most 960 cycles each, on average.
- At most 14000 square microns and 10 ns.

**Before you write**, look for values that have a second job. What else happens in the circuit when value number 0 comes? And with number 143? What if one of them is 0?

**File:** `labs/27_improve/ex/dense_skip.sv`

**Run:** first the function, then the area and the delay:

```bash
scripts/sim.sh labs/27_improve/ex/dense_skip.sv
scripts/synth.sh labs/27_improve/ex/dense_skip.sv 10
```

The test passes the values, but says `too slow` at the beginning.

**Done when** the first command ends with `RESULT: PASS` and the second one with `BUDGET: PASS`.

<details>
<summary>Hint 1</summary>

You need one new signal, `skip`. If it's 1, `in_ready` is 1 at once, the counter `n` goes on, and nothing goes into the pipeline.

</details>

<details>
<summary>Hint 2</summary>

Value number 0 loads the biases, and value number 143 sends the scores out. Treat these two in the normal way, even if they are 0.

</details>

<details>
<summary>Solution</summary>

```systemverilog
// labs/27_improve/ex/dense_skip.sv
module dense_skip (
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
  logic               valid, first, last, skip;

  weight_rom rom (.n, .w, .bias);
  assign skip     = (x == 0) && (n != 0) && (n != 143);   // the first and the last value have more to do
  assign in_ready = (d == 9) || skip;

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      n         <= 0;
      d         <= 0;
      valid     <= 0;
      out_valid <= 0;
    end else begin
      valid     <= in_valid && !skip;
      out_valid <= valid && last;
      if (in_valid) begin
        d <= in_ready ? 0 : d + 1;
        if (in_ready) n <= (n == 143) ? 0 : n + 1;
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

We got 12789 square microns, nearly the same as before, and 954 cycles instead of 1440.

But be careful with the promise to the customer. The time now depends on the picture. A picture without any 0 still needs 1440 cycles in this layer. If the customer needs a guaranteed time for each picture, you've gained nothing. If the average counts, or the energy, you've gained a third. Always ask which of the two it is.

</details>

### Exercise 3: twice as fast

This is the last exercise of the project, and there's no single right answer.

**What to build.** A new customer needs 100000 pictures per second. Change the chip so that it takes at most 1000 cycles for a picture, for every picture, with the full version of the network.

**Rules.**

- The file contains the wiring of version 1. You may use every block of this part: `conv_layer`, `conv_three`, `pool4`, `dense`, `dense_two`, `fifo`, `argmax`. You may also change them or write new ones, in the same file and with a new name.
- The results must be those of the model.
- At most 58500 square microns and 10 ns. That's 10% more than version 1, for twice the speed.

**Before you write**, make a table like the one in step 1, for at least three combinations: cycles for two windows in the convolution, and cycles for four values in the dense layer. Sort out those that can't reach 1000 cycles even on average. Then think about bursts.

**File:** `labs/27_improve/ex/fast.sv`

**Run:** first the function, then the area and the delay (the second command takes a few minutes):

```bash
scripts/sim.sh labs/27_improve/ex/fast.sv
scripts/synth.sh labs/27_improve/ex/fast.sv 10
```

**Done when** the first command ends with `RESULT: PASS` and the second one with `BUDGET: PASS`.

<details>
<summary>Hint 1</summary>

`conv_three` needs 1780 cycles, whatever comes behind it. So the convolution keeps its nine multipliers. The dense layer with one multiplier needs at least 1440. What about two? 144 · 5 = 720 cycles.

</details>

<details>
<summary>Hint 2</summary>

With `conv_layer` and `dense_two`, two windows need 8 cycles and their four values need 20. In a lower line the values come much too fast, and in an upper line none come at all. Store some of them, so that the dense layer has work during the upper line. Try different depths of the queue.

</details>

<details>
<summary>Solution</summary>

`conv_layer` with its nine multipliers, `dense_two`, and a queue between the pooling and the dense layer. There's no new block, only new wiring:

```systemverilog
// labs/27_improve/ex/fast.sv
module fast (
  input  logic       clk, rst_n,
  input  logic       in_valid,
  output logic       in_ready,
  input  logic [7:0] pixel,
  output logic       out_valid,
  output logic [3:0] result
);
  logic       c_valid, c_ready, p_valid, p_ready, q_valid, q_ready, s_valid;
  logic [7:0] c_data, p_data, q_data;
  logic signed [16:0] s_data;

  conv_layer conv (.clk, .rst_n, .in_valid, .in_ready, .pixel,
                   .out_valid(c_valid), .out_ready(c_ready), .out(c_data));
  pool4      pool (.clk, .rst_n, .in_valid(c_valid), .in_ready(c_ready), .value(c_data),
                   .out_valid(p_valid), .out_ready(p_ready), .out(p_data));
  fifo #(.DEPTH(4)) queue (.clk, .rst_n, .in_valid(p_valid), .in_ready(p_ready), .in_data(p_data),
                   .out_valid(q_valid), .out_ready(q_ready), .out_data(q_data));
  dense_two  full (.clk, .rst_n, .in_valid(q_valid), .in_ready(q_ready), .x(q_data),
                   .out_valid(s_valid), .score(s_data));
  argmax     pick (.clk, .rst_n, .in_valid(s_valid), .score(s_data), .out_valid, .digit(result));
endmodule
```

We tried several depths:

| depth of the queue | cycles for a picture |
|---|---|
| 2 | 1014 |
| 4 | 954 |
| 8 | 834 |
| 16 | 731 |
| 32 | 731 |

With 4 places it's fast enough, and the chip has 56937 square microns. That's 7% more than version 1, for twice the speed. With 16 places, the queue never gets empty in the middle of a picture, and the dense layer works nearly all the time. More than that doesn't help.

Another good way is a dense layer with five multipliers and two cycles for a value. Then the convolution decides the speed again, with 628 cycles. If you've built it, compare the area.

</details>

## Design review: part F

1. The customer asks how good the chip is. Which number do you give, and how was it measured? (24)
2. How do you decide on the number of multipliers before you have any code? (25)
3. Why is it better to connect blocks with a handshake than with a common controller that counts cycles? (25)
4. The chip gives the wrong digit for one of 200 pictures, but the model is right. What are your first three steps? (26)
5. Somebody doubles the speed of one block, and the chip isn't any faster. How do you explain it, and what do you measure? (27)
6. When would you go back to the people who make the algorithm? (24, 27)

<details>
<summary>What we would answer</summary>

1. The result on pictures that were never used for the training or for a decision: 97.07% of 10000. We measured it with the model, and we showed with 200 pictures that the circuit and the model are equal to the last bit.
2. Divide the number of operations by the number of cycles that you have. This gives the minimum. Then look at how the loops can be split, and take a number that fits.
3. Each block can be tested alone, replaced by a faster one, or stopped, and the others still work. With a common controller, each change of a block changes the controller.
4. Simulate only this picture. Compare the result of each layer with the model and take the first difference. Then look at this block in the waves, at the time of this value.
5. Another block is slower and decides the speed. Count for each connection how often a value waits and how often it's missing. Values pile up in front of the slow block, and the blocks behind it have nothing to do.
6. Before the first line of code, and again when the numbers are there. Fewer bits, fewer kernels or a smaller picture can save more than any trick in the RTL. But they can only be judged by someone who can measure what they cost.

</details>

Next comes part G: constraints, the full synthesis, and a simulation of the finished gates.
