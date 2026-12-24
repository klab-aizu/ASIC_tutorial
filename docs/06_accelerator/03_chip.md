# Session 26: the complete chip

After this session you have a circuit that reads handwritten digits, also your own ones. And you know how to find the block with the bug when a whole chain of blocks gives a wrong result.

> **Before you start:** open a terminal and type `cd ~/WORKSPACE/rtl_design`, then `source scripts/setup/env.sh`. Type all commands of this session there. The files are in `labs/26_digit_reader/`. Open them in an editor next to this text.

All four blocks exist: `conv_layer` from session 25, `pool4` and `dense` from its exercises, and `argmax` from session 24. If you've skipped an exercise, use our version from `labs/26_digit_reader/`.

## Connect them

Open `digit.sv`. There's no logic in it at all, only four instances and the wires between them:

```systemverilog
conv_layer conv (.clk, .rst_n, .in_valid, .in_ready, .pixel,
                 .out_valid(c_valid), .out_ready(c_ready), .out(c_data));
pool4      pool (.clk, .rst_n, .in_valid(c_valid), .in_ready(c_ready), .value(c_data),
                 .out_valid(p_valid), .out_ready(p_ready), .out(p_data));
```

The top level of a good design is boring. Each connection has a letter: `c_` comes from the convolution, `p_` from the pooling, `s_` are the scores. If you keep to such a rule, you'll find every wire in the waves at once.

Before you run it, make a guess: how many cycles for one picture? Use the table in session 25. Then run the test with 200 digits:

```bash
scripts/sim.sh labs/26_digit_reader/tb_digit.sv
```

```
200 pictures, 198 of them read correctly
first result after 1923 cycles, then one every 1884 cycles
cycles in which a pixel waited: 1687, a conv value: 1292, a pool value: 1296, no pool value: 444
RESULT: PASS
```

It works, and it's fast enough: 1884 cycles are less than 2000, so the chip reads 53000 digits per second. The two wrong ones are number 149 and number 167, the same as in the model.

This is what `PASS` means here: the circuit does exactly what the model does, with its mistakes. Whether the model is good enough is another question, and you answered it in session 24 with 10000 pictures in Python. A simulation of the circuit with so many pictures would only cost time.

## Draw your own

Make a text file with an editor, `my.txt` in the folder `rtl_design`. It has 14 lines. Draw a digit with the character `#`, about 10 lines high and in the middle. Dots and spaces are black. For example:

```
.
.
......####
.....#....#
..........#
.........#
.......##
.........#
..........#
.....#....#
......####
.
.
.
```

Run the model with it first:

```bash
python labs/24_network/model.py my.txt
```

Then run the simulation of the chip with the same picture. The testbench needs the full path, because the simulator works in another folder:

```bash
scripts/sim.sh labs/26_digit_reader/tb_digit.sv +pic=$PWD/my.txt
```

```
this is a 3
RESULT: PASS
```

Try a few. You'll soon find one that it reads wrong. The network has learned from soft, grey pictures of pen strokes, and yours has hard edges. Move the digit by two columns or make the lines thicker, and look at the scores. A network is only good at what it has seen in the training. This isn't a bug in the hardware, but a customer will tell you about it anyway.

## Where the time goes

1440 cycles is the minimum for the dense layer, and we got 1884. Let's find the other 444. Run one picture, this time with the waves:

```bash
scripts/sim.sh labs/26_digit_reader/tb_digit.sv gui +n=1
```

1. ModelSim opens with the whole run in the window `Wave`. The signals are in groups, one for each connection.
2. Zoom in with the mouse: hold the middle button and draw to the lower right over the part you want to see. Choose the time from 0 to 5000 ns, the first 500 cycles.
3. Look at `in_ready`. It's 1 nearly all the time at first, then it has short pulses, and then come long times with 0.
4. Compare with `p_valid` in the group `pool to dense`. In some places it's 0 for a long time.
5. Close the window when you're done.

This is what you see, for one pair of lines:

![Upper and lower line](images/two_lines.svg)

*Fig. 1. Two lines of the picture. In the hatched parts, the convolution stands still.*

The pooling gives nothing during an upper line, because it only remembers the maxima. So the dense layer waits for 50 cycles. In the lower line, four values come from each pair of windows, and the dense layer needs 40 cycles for them. The convolution would need only 8. There are also 4 cycles between two groups, until the next values arrive. Together: 50 + 6 · 44 = 314 cycles for two lines, and 6 · 314 = 1884 for the picture.

The testbench has counted the same thing. In 444 cycles there was no value for the dense layer. In 1687 cycles a pixel had to wait. You need such counters in a real chip, too. In exercise 2 you build one.

## When it doesn't work

It worked for us, because every block had been tested before. Usually something is wrong at this point, for example this:

```
RESULT: FAIL
picture 0: the chip says 3, the model says 7
```

You have 1884 cycles, 4 blocks and 1000 flip-flops. Where do you start?

Compare in the middle. The Python model knows the results of all layers, and `tb_digit.sv` checks every value on every connection. The first connection with a wrong value tells you the block. The number of the value tells you the window and the channel. Then you're back at a small problem, and session 10 tells you how to solve it.

That's why the model from session 24 returns `conv` and `pool` too, and not only the scores. Plan this at the beginning. A model that gives you only the final answer is half as useful.

## What does it cost?

Write down your guess: which of the four blocks is the largest one? Synthesize the other three (you know the number for `conv_layer` already):

```bash
scripts/synth.sh labs/26_digit_reader/pool4.sv labs/26_digit_reader/dense.sv labs/26_digit_reader/argmax.sv 10
```

| block | area, um2 | share | what is in it |
|---|---|---|---|
| `conv_layer` | 30548 | 58% | nine multipliers, and two lines of pixels |
| `dense` | 12717 | 24% | ten sums, the ROM, one small multiplier |
| `pool4` | 8750 | 16% | mostly the 28 stored values |
| `argmax` | 1090 | 2% | one comparison |
| together | 53105 | | |

The convolution needs more than half of the area, and in Fig. 1 you saw how it spends most of its time. That will be our topic in session 27.

## Exercises

### Exercise 1: think like the chip (on paper)

1. The customer buys a faster dense layer that needs only 5 cycles for a value. Estimate the cycles for a picture. (Use Fig. 1, and forget the 4 extra cycles.)
2. And with 1 cycle for a value?
3. The camera sometimes stops for 500 cycles in the middle of a picture. What does the chip do? Is the result still right?
4. The first result comes after 1923 cycles, and then there's one every 1884 cycles. Where do the 39 cycles come from? You don't have to find each of them.

<details>
<summary>Solution</summary>

1. A pair of windows needs 20 cycles, still more than the 8 of the convolution. So 50 + 6 · 20 = 170 for two lines, and 6 · 170 = 1020 cycles for the picture. In reality it is a bit more.
2. Now the convolution is the slow one: 628 cycles.
3. Everything stops after a few cycles, because no block gets a new value. Then it goes on. The result is right, because a block only counts when `valid` and `ready` are 1.
4. The first two lines give no window, but the chip has to read them: 28 cycles, and 2 more at the start of the third line. With the following pictures this happens while the dense layer still works on the old one. The rest is the way through the pipelines.

</details>

### Exercise 2: a meter for a connection

**What to build.** A small block that watches one connection with a handshake and counts what happens there. It only listens. Large chips have dozens of these, and they are often the only way to find out why a system is slow.

| cycle | 1 | 2 | 3 | 4 | 5 | 6 | 7 |
|---|---|---|---|---|---|---|---|
| `valid` | 1 | 1 | 1 | 0 | 1 | 1 | 1 |
| `ready` | 0 | 0 | 1 | 1 | 1 | 0 | 1 |
| | stalled | stalled | moved | idle | moved | stalled | moved |

After cycle 7: `moved` = 3, `stalled` = 3, `idle` = 1, `longest` = 2.

**Rules.**

- `moved`: cycles with `valid` = 1 and `ready` = 1. `stalled`: `valid` = 1 and `ready` = 0. `idle`: `valid` = 0.
- `longest` is the length of the longest stall so far, in cycles without an interruption. It must be right after every cycle, also while the stall still goes on.
- If `clear` is 1, everything is 0 after the next clock edge. This cycle isn't counted.
- You don't have to care about counters that overflow.
- At most 4500 square microns and 10 ns.

**Before you write**, think about `longest`. You need the length of the stall that is running now. Can you do it without a comparison for "larger than"?

**File:** `labs/26_digit_reader/ex/meter.sv`

**Run:** first the function, then the area and the delay:

```bash
scripts/sim.sh labs/26_digit_reader/ex/meter.sv
scripts/synth.sh labs/26_digit_reader/ex/meter.sv 10
```

**Done when** the first command ends with `RESULT: PASS` and the second one with `BUDGET: PASS`.

<details>
<summary>Hint</summary>

A counter `row` counts the stalled cycles without interruption. `longest` can only grow by one at a time, and only when `row` has just caught up with it.

</details>

<details>
<summary>Solution</summary>

```systemverilog
// labs/26_digit_reader/ex/meter.sv
module meter (
  input  logic        clk, rst_n,
  input  logic        clear,
  input  logic        valid, ready,
  output logic [15:0] moved, stalled, idle, longest
);
  logic [15:0] row;                      // length of the stall that is running now

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n)     {moved, stalled, idle, longest, row} <= 0;
    else if (clear) {moved, stalled, idle, longest, row} <= 0;
    else if (!valid) begin
      idle <= idle + 1;
      row  <= 0;
    end else if (ready) begin
      moved <= moved + 1;
      row   <= 0;
    end else begin
      stalled <= stalled + 1;
      row     <= row + 1;
      if (row == longest) longest <= longest + 1;    // this stall is longer than all before
    end
endmodule
```

We got 3975 square microns.

</details>

### Exercise 3: four bugs

**What to do.** The file `labs/26_digit_reader/ex/broken.sv` contains the whole digit reader, with four bugs. They're the kind of mistakes that everyone makes. `window3`, the two ROMs and `argmax` are correct, the bugs are in the other modules.

**Rules.**

- Find one bug, repair it, run the test again. The messages change after each repair.
- For each bug, write down three things before you touch the code: which layer was wrong first, what the wrong values had in common, and what you expect to see after the repair.
- Don't compare the file with the correct modules. That's cheating, and in your next project nobody gives you a correct version.

**File:** `labs/26_digit_reader/ex/broken.sv`

**Run** the test with three pictures. More of them wouldn't tell you more:

```bash
scripts/sim.sh labs/26_digit_reader/ex/broken.sv +n=3
```

It begins like this:

```
conv : picture 0, value 0 is 0, the model says 7
conv : picture 0, value 3 is 7, the model says 0
conv : picture 0, value 4 is 0, the model says 7
conv : picture 0, value 7 is 7, the model says 0
```

**Done when** the same command ends with `RESULT: PASS`, and then also without `+n=3`.

<details>
<summary>Hint 1: the convolution</summary>

The value 7 is there, but in the wrong place: it belongs to kernel 0 and appears with kernel 3. The first pixels are all 0, so only the bias can make a difference here. Count the stages that the bias goes through, and the ones for the products.

</details>

<details>
<summary>Hint 2: the pooling</summary>

Some values are missing and the others have moved up. That smells like a handshake. In which cycles may the block store something?

</details>

<details>
<summary>Hint 3: the dense layer, first picture</summary>

All scores are wrong from the first picture on. Which values of `x` are dangerous? Think of session 4 and of the numbers from 128 to 255.

</details>

<details>
<summary>Hint 4: the dense layer, second picture</summary>

The first picture is right now, and the second one isn't. So something isn't back at its start value. And `n` has 8 bits.

</details>

<details>
<summary>Solution</summary>

1. In `conv_b`, `bias2 <= bias;` skips a stage. The bias arrives one cycle too early and gets added to the products of the kernel before. Add a register `bias1`: `bias1 <= bias;` and `bias2 <= bias1;`.
2. In `pool_b`, the block with the storage begins with `if (in_valid)`. It must be `if (take)`. As it is, it writes into `left`, `best` and `out` while it's waiting. `out` changes before the dense layer has read it.
3. In `dense_b`, `$signed(xr)` turns 200 into -56. It must be `$signed({1'b0, xr})`.
4. In `dense_b`, `n <= n + 1` counts on to 255 after 143, so the second picture gets the wrong weights and never finishes in time. It must be `n <= (n == 143) ? 0 : n + 1;`.

The fourth one is the dangerous one. A test with a single picture would have passed.

</details>

Next: [session 27, make it better](04_better.md)
