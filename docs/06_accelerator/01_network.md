# Session 24: a network that reads digits

After this session you can explain how a small neural network works, count its operations, and choose the number of bits for it.

> **Before you start:** open a terminal and type `cd ~/WORKSPACE/rtl_design`, then `source scripts/setup/env.sh`. Type all commands of this session there. The files are in `labs/24_network/`. Open them in an editor next to this text.

Part F is one project over four sessions. At the end you have a circuit that gets the picture of a handwritten digit and says which one it is. You know nearly all of its parts already.

This session is about the algorithm. You'll work with a Python model, because that's step 1 of the method from session 20.

## What the network does

Nobody can write down the rule for what a 7 looks like. So we take a formula with many numbers in it that we can choose freely, the weights. Then a program tries it on thousands of pictures whose answer is known, and changes the weights a little each time, so that the results get better. This is called training. It happens once, on a normal computer. The chip only uses the finished numbers.

All parts of the formula are made of the same small piece:

![Multiply, add, and remove negative numbers](images/neuron.svg)

*Fig. 1. Multiply each input by a weight, add everything and a bias, and replace a negative result by 0. The last step is called ReLU.*

A weight says how much an input counts, and in which direction. The bias is a constant that says how easily the result becomes positive. You've built this already: `conv3` in session 23 and `matvec` in session 22 are nothing else.

Our network has two layers of this kind, with a max pooling in between:

![The whole network](images/network.svg)

*Fig. 2. A picture goes in on the left. The digit with the largest score is the answer.*

1. The convolution moves four kernels of 3 × 3 weights over the picture. Each one looks for something else. The results are called channels.
2. The max pooling keeps the largest of 2 × 2 values, separately for each channel. This leaves 6 × 6 places with 4 channels, 144 values.
3. The dense layer calculates ten scores, one for each digit. Every value has its own weight for every digit, so there are 1440 of them.

## Look inside

The model is `labs/24_network/model.py`. It uses only whole numbers and does exactly what the hardware will do. The folder also has 200 test pictures in `digits.txt`. Look at the first one (on some systems the command is called `python3`):

```bash
python labs/24_network/model.py 0
```

```
         ::--
         ****%%%%%%%%%%**
                 ....++++
                   ..@@..
                   **==
                 ..%%
                 ##==
               ==##
             ..@@..
             **@@
             --::
   score of 0:   -2950
   score of 1:   -2410
   score of 2:    -381
   score of 3:    1069
   score of 4:   -3957
   score of 5:   -2954
   score of 6:   -8094
   score of 7:    4485   <- the largest
   score of 8:   -1882
   score of 9:      36
right answer: 7
```

This is what happens to this picture on its way:

![A seven in all layers](images/digit_layers.png)

*Fig. 3. The 7 after each layer. Dark means a large value.*

Nobody told the kernels what to look for, but you can guess what they've learned. Channel 0 reacts mostly to the horizontal line, and channels 1 and 3 to the steep one. A 7 has a horizontal line at the top and a sloping one below. The dense layer has learned to add points for that.

Now run the model without a number. It reads all 200 pictures:

```bash
python labs/24_network/model.py
```

```
198 of 200 digits are right, wrong: number 149 number 167
a score is always between -51308 and 36996
```

Look at number 149 and number 167 with the first command. Would you have read them correctly?

## Where the weights come from

The weights are in `weights.txt`. We made them with `train.py`, and you don't have to run it. If you're curious: it needs numpy and the MNIST data set, 70000 handwritten digits collected by Yann LeCun, Corinna Cortes and Christopher Burges. The original pictures have 28 × 28 pixels, and we take the average of each 2 × 2.

One detail is important for everyone who works with such networks. The data is divided into three groups. The program learns from 55000 pictures. We compare different designs with another 5000. And the 10000 pictures of the test set are used only for the final number. Without this separation you'd choose the design that happens to fit your pictures, and your number would be too good.

We tried several networks before we chose this one:

| network | multiplications | weights | correct, out of the 5000 |
|---|---|---|---|
| dense layer only, directly on the pixels | 1960 | 1960 | 93.7% |
| 2 kernels | 3312 | 738 | 92.5 to 95.4% |
| **4 kernels** | **6624** | **1476** | **96.5 to 97.7%** |
| 8 kernels | 13248 | 2952 | 98.0 to 98.1% |

The ranges come from three attempts with different random start values. Two things in this table are worth a thought. The network with 4 kernels has fewer weights than the first one, and it makes less than half of the errors. And from 4 to 8 kernels you pay twice as much hardware for less than one percent. We take 4, and from the three attempts the best one.

## Whole numbers

The training works with real numbers, with 32 bits each. The hardware should have small whole numbers. To get them, each layer is multiplied by a constant, so that its largest weight just fits into the wanted number of bits, and then everything is rounded. The constant doesn't change which score is the largest one. That's the only thing we look at.

After the convolution, the sums are much too large for 8 bits. So the hardware divides them by 256, a shift by 8, and limits the result to 0..255. You know this from `conv3`. ReLU comes for free: limiting to 0 at the bottom is the same thing.

How many bits do the weights need? Before you look at the table, write down your guess for the dense layer. This is the output of `train.py`, for the same network with fewer and fewer bits:

| kernels | weights | pixels | values after layer 1 | 5000 pictures | test set |
|---|---|---|---|---|---|
| real numbers | | | | 97.64% | 97.31% |
| 8 | 8 | 8 | 8 | 97.62% | 97.26% |
| 8 | 6 | 8 | 8 | 97.64% | 97.25% |
| 8 | 5 | 8 | 8 | 97.68% | 97.22% |
| **8** | **4** | **8** | **8** | **97.44%** | **97.07%** |
| 8 | 3 | 8 | 8 | 94.70% | 94.26% |
| 8 | 2 | 8 | 8 | 59.00% | 57.82% |

Four bits are enough, the numbers from -8 to 7. The network adds up 144 products, and most of the rounding errors cancel each other. With 3 bits it gets worse quickly, and with 2 bits it falls apart.

So we take 4 bits for the 1440 weights. This halves their memory, and the multiplier gets half as large. It costs 0.2%, about 20 of the 10000 test digits. You can't make a trade like this at the level of gates, no matter how good you are there. That's why a hardware designer should talk to the people who make the algorithm.

## How wide is a score?

The scores are the largest numbers in the design. The simple estimate: 144 products of at most 255 · 8, so 293760. That needs 20 bits with the sign.

But we know the weights. For the largest possible score of a digit, all values with a positive weight must be 255 and all others 0. The model calculates this for all ten digits, and you've already seen the result: a score is always between -51308 and 36996. This fits into 17 bits, and no picture can ever break it. Three bits less, for ten sums, for free.

You could go further. In the 10000 test pictures, no score is outside of -10161 to 6126. That would be 15 bits. But this is an observation and no guarantee. Somebody will show a picture to your circuit that you haven't thought of. With 17 bits you can sleep well.

## Exercises

### Exercise 1: count (on paper)

Somebody asks you for a larger version: pictures with 28 × 28 pixels, 8 kernels of 3 × 3, max pooling 2 × 2, and again ten digits.

1. How many windows does the convolution have? How many multiplications?
2. How many values come out of the pooling?
3. How many weights does the dense layer have, and how many multiplications?
4. How many bits of memory do you need for the dense weights, with 4 bits each?
5. In our small network, the convolution needs 78% of the multiplications but has only 2% of the weights. Why?

<details>
<summary>Solution</summary>

1. 26 × 26 = 676 windows. Each one is multiplied by 8 kernels with 9 weights: 676 · 72 = 48672.
2. 13 × 13 places with 8 channels: 1352.
3. 1352 · 10 = 13520 weights, and the same number of multiplications. Each weight is used once per picture.
4. 54080 bits.
5. The convolution uses the same few weights again for every window. So the convolution needs fast arithmetic, and the dense layer needs memory. In a real accelerator these two often get different hardware for this reason.

</details>

### Exercise 2: who is the winner?

**What to build.** The last block of the chip. It gets the ten scores one after the other, for digit 0 first, and says which one is the largest.

| score of | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | `digit` |
|---|---|---|---|---|---|---|---|---|---|---|---|
| set 1 | -50 | 20 | 7 | 90 | 3 | -8 | 0 | 12 | 5 | 1 | 3 |
| set 2 | -9 | -4 | -6 | -9 | -5 | -7 | -8 | -4 | -9 | -6 | 1 |

**Rules.**

- A score comes in each cycle with `in_valid` = 1. There can be pauses between them.
- After the tenth score, `out_valid` is 1 for one cycle, together with the right `digit`. The next set can follow directly.
- If two scores are equal, the first one wins, as in set 2.
- At most 1300 square microns and 10 ns. There's no room to store all ten scores.

**Before you write**, look at set 2. All scores are negative. With which value do you compare the first one?

**File:** `labs/24_network/ex/argmax.sv`

**Run:** first the function, then the area and the delay:

```bash
scripts/sim.sh labs/24_network/ex/argmax.sv
scripts/synth.sh labs/24_network/ex/argmax.sv 10
```

**Done when** the first command ends with `RESULT: PASS` and the second one with `BUDGET: PASS`.

<details>
<summary>Hint</summary>

It's the running maximum from session 1, and next to the best score you store its number. A counter tells you which digit it is. The first score of each set wins without any comparison.

</details>

<details>
<summary>Solution</summary>

```systemverilog
// labs/24_network/ex/argmax.sv
module argmax (
  input  logic               clk, rst_n,
  input  logic               in_valid,
  input  logic signed [16:0] score,
  output logic               out_valid,
  output logic        [3:0]  digit
);
  logic signed [16:0] best;
  logic        [3:0]  n;
  logic               better;

  assign better = (n == 0) || (score > best);

  always_ff @(posedge clk)
    if (in_valid && better) begin
      best  <= score;
      digit <= n;
    end

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      n         <= 0;
      out_valid <= 0;
    end else begin
      out_valid <= in_valid && (n == 9);
      if (in_valid) n <= (n == 9) ? 0 : n + 1;
    end
endmodule
```

We got 1090 square microns.

</details>

### Exercise 3: are you sure?

**What to build.** A machine that sorts letters should not guess. If it isn't sure, a person can look at the letter. A simple way to measure this is the lead: the best score minus the second best one. Extend `argmax` by a signal that says whether the lead is large enough.

| scores | best | second best | lead | `is_sure` for `margin` = 500 |
|---|---|---|---|---|
| 0, 1, 2, **3000**, 4, 5, 6, 2499, 8, 9 | 3000 | 2499 | 501 | 1 |
| 0, 1, 2, **3000**, 4, 5, 6, 2501, 8, 9 | 3000 | 2501 | 499 | 0 |

**Rules.**

- `digit` and `out_valid` as in exercise 2.
- `is_sure` is 1 if the lead is at least `margin`. It must be right in the cycle with `out_valid` = 1.
- `margin` is a number from 0 to 65535 and doesn't change while scores come in.
- At most 2900 square microns and 10 ns.

**Before you write**, answer two questions. The scores have 17 bits with a sign: how many bits does the lead need? And what happens to the old best score when a better one comes?

**File:** `labs/24_network/ex/sure.sv`

**Run:** first the function, then the area and the delay:

```bash
scripts/sim.sh labs/24_network/ex/sure.sv
scripts/synth.sh labs/24_network/ex/sure.sv 10
```

**Done when** the first command ends with `RESULT: PASS` and the second one with `BUDGET: PASS`.

<details>
<summary>Hint 1</summary>

There are three cases for a new score. It's better than the best one: then the old best one is now the second. It's only better than the second one: it takes this place. Or it's worse than both.

</details>

<details>
<summary>Hint 2</summary>

The lead can be up to 65535 + 65536. That needs 18 bits with the sign. And `margin` has no sign: put a 0 in front before you compare it with a signed number.

</details>

<details>
<summary>Solution</summary>

```systemverilog
// labs/24_network/ex/sure.sv
module sure (
  input  logic               clk, rst_n,
  input  logic               in_valid,
  input  logic signed [16:0] score,
  input  logic        [15:0] margin,
  output logic               out_valid,
  output logic        [3:0]  digit,
  output logic               is_sure
);
  logic signed [16:0] best, second;
  logic signed [17:0] lead;                      // up to 65535 - (-65536): one bit more
  logic        [3:0]  n;
  logic               better;

  assign better  = (n == 0) || (score > best);
  assign lead    = best - second;
  assign is_sure = (lead >= $signed({2'b00, margin}));

  always_ff @(posedge clk)
    if (in_valid)
      if (better) begin
        best   <= score;
        digit  <= n;
        second <= (n == 0) ? -17'sd65536 : best; // the old winner is the second one now
      end else if (score > second) second <= score;

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      n         <= 0;
      out_valid <= 0;
    end else begin
      out_valid <= in_valid && (n == 9);
      if (in_valid) n <= (n == 9) ? 0 : n + 1;
    end
endmodule
```

We got 2531 square microns.

Is it worth it? We tried it on the 10000 test pictures:

| margin | pictures it answers | wrong among them |
|---|---|---|
| 0 | 100% | 2.93% |
| 250 | 97.1% | 1.72% |
| 500 | 94.2% | 1.06% |
| 1000 | 85.9% | 0.42% |
| 2000 | 54.0% | 0.00% |

With a margin of 500, a person has to look at 6 of 100 pictures, and among the others there is only about a third of the errors. That's a lot for one more register and two comparisons.

</details>

Next: [session 25, the architecture](02_architecture.md)
