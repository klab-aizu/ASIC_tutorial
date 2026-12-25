# Session 22: matrix multiplication

After this session you can turn nested loops into address counters, and you know why accelerators are mostly about moving data and only a little about calculating.

> **Before you start:** open a terminal and type `cd ~/WORKSPACE/rtl_design`, then `source scripts/setup/env.sh`. Type all commands of this session there. The files are in `labs/22_matrix/`. Open them in an editor next to this text.

Nearly all the work in a neural network is matrix multiplication. Whoever can do it fast and with little energy can sell chips. So this session is the heart of the accelerator that you'll build in part F.

## Three loops

Each number of the result C is made from one row of A and one column of B:

![One row times one column](images/matmul_idea.svg)

*Fig. 1. C[1][2] = A[1][0]·B[0][2] + A[1][1]·B[1][2] + A[1][2]·B[2][2] + A[1][3]·B[3][2]. Fields with the same number are multiplied.*

For matrices with 4 rows and 4 columns, the model is:

```python
for i in range(4):
    for j in range(4):
        C[i][j] = 0
        for k in range(4):
            C[i][j] += A[i][k] * B[k][j]
```

Count, as in step 3 of the method: 4 · 4 · 4 = 64 multiplications, and each one is followed by an addition. A unit that does both is called a MAC (multiply and accumulate). For a matrix of 1000 × 1000 it's a billion.

How many bits? The numbers have 8 bits, and one of them is the sign. A product is at most 2<sup>14</sup>, and four of them are at most 2<sup>16</sup>, so 18 bits with the sign are enough.

## One MAC

The matrices are in two memories outside of our design. We give an address, and one clock edge later the number is there, like the RAM from session 14.

Three nested loops look like a complicated controller. But look at the order: k counts fastest, then j, then i. That's one counter with 6 bits, cut into three parts:

```systemverilog
{i, j, k} <= {i, j, k} + 1;
```

The addresses are parts of this counter: `{i, k}` for A and `{k, j}` for B. If the sizes are powers of two, loops cost nearly nothing in hardware.

Open `matmul_1.sv`. The bits `valid`, `first` and `last` are the only tricky part. They say what kind of data comes from the memory, so they have to be one cycle later than the address. You know this from `sum_ram.sv`.

## Four MACs

It takes 64 cycles, plus two for the memory and the output register. That's too slow for you? Take four multipliers and calculate one complete number of C in each cycle. This means unrolling the inner loop, as in the last session.

![Four multipliers need four times as many wires](images/matmul_width.svg)

*Fig. 2. Four multipliers want eight new numbers in each cycle.*

The logic is simple, see `matmul_4.sv`. The problem is somewhere else. The memories now have to deliver a complete row of A and a complete column of B in each cycle: 32 bits each, where it was 8. The same bits have to be cut into other words.

Now think about 64 multipliers. They would want 128 numbers in each cycle, or 1024 bits. The multipliers aren't the difficult part of an accelerator. Feeding them is.

## Sixteen MACs with the same memory

Look at Fig. 1 again. The row A[1] isn't needed only for C[1][2]. All four numbers in this row of C need it. `matmul_4` reads each number of A four times from the memory.

What if a multiplier gave its numbers to a neighbour after using them? That's the idea of a systolic array. The name comes from the heart, which pumps blood through the body in beats.

![Data flows through the array](images/systolic.svg)

*Fig. 3. Sixteen cells, one for each number of C. The numbers of A move to the right, those of B move down, one cell in each cycle.*

Each cell does the same simple thing: multiply what comes in, add it to its own sum, and hand both numbers on.

![One cell](images/pe.svg)

*Fig. 4. The cell, `pe.sv`. PE means processing element.*

The rows start one cycle after each other, and so do the columns. That's why the numbers in Fig. 3 form a staircase. Without it, the wrong numbers would meet. Check it for the cell C[1][1]: the number a10 starts one cycle later than a00 and needs one more to reach the second column, so it arrives in cycle 2. b01 also waits one cycle and then needs one step down. Both are there in cycle 2, and they are multiplied. In the next cycle a11 and b11 meet there.

Open `matmul_sys.sv`. The staircase is made with `wait_n`, a delay of 0, 1, 2 or 3 cycles, and two `generate` loops place the 16 cells and connect neighbours. The controller only counts to 10.

## Compare

Run the testbench. It multiplies 200 pairs of matrices with all three designs:

```bash
scripts/sim.sh labs/22_matrix/tb_matmul.sv
```

```
matmul_1:   1 multiplier,   last result after 66 cycles
matmul_4:   4 multipliers,  last result after 18 cycles
matmul_sys: 16 multipliers, last result after 12 cycles
RESULT: PASS
```

Sixteen multipliers, but only 5.5 times as fast as one? The array reads the matrices in 4 cycles. Then it takes 7 more until the last numbers have gone through to the corner at the lower right. In a small array this waiting is most of the time. With larger matrices or many of them in a row, the next numbers can follow directly behind the last ones, and the waiting happens only once.

Guess the areas, and then synthesize all three:

```bash
scripts/synth.sh labs/22_matrix/matmul_1.sv labs/22_matrix/matmul_4.sv labs/22_matrix/matmul_sys.sv 10
```

```
design             param    limit ns   area um2   delay ns   cells    FFs
matmul_1           -              10       3187       9.98     362     29
matmul_4           -              10       7610      10.00     701     25
matmul_sys         -              10      47641       9.99    4971    583
```

Put everything into one table:

| | `matmul_1` | `matmul_4` | `matmul_sys` |
|---|---|---|---|
| multipliers | 1 | 4 | 16 |
| cycles | 66 | 18 | 12 |
| area | 3187 | 7610 | 47641 |
| area × cycles | 210000 | 137000 | 572000 |
| numbers read for one product | 128 | 128 | 32 |
| memory width, A and B together | 16 bits | 64 bits | 64 bits |

If you look only at our three designs, the systolic array loses. For a 4 × 4 matrix it's six times as large as `matmul_4` and not even twice as fast. Each cell has its own sum with 18 bits and its own registers for passing numbers on, and most cells wait most of the time.

Then why does anybody build one? Google's first TPU was a systolic array with 256 × 256 cells. Look at the last two lines of the table. With the same memory width, the array has four times as many multipliers, and it reads each number only once. With 256 cells in a row, each number is used 256 times. And however large the array gets, a wire only goes to the next cell, while `matmul_4` has to add more and more products in one cycle.

In a large accelerator, the line with the numbers read decides. Reading a number from a large memory costs more energy than multiplying it, and reading from a memory outside of the chip costs hundreds of times more. An architecture that uses each number several times after reading it once wins, even if it looks more complicated.

## The order of the loops

There's one more thing you can choose, and it costs nothing at all. The three loops give the same result in any order:

| inner loop | what happens | good when |
|---|---|---|
| k | one number of C is finished, then the next one starts | you want few registers: only one sum is open |
| j | one number of A is used for a whole row of C | reading A is expensive |
| i | one number of B is used for a whole column of C | reading B is expensive, or B arrives one number at a time |

You always pay with something. If k isn't the inner loop, several sums are open at the same time, and each one needs a register. In exercise 2 you'll need this.

## Exercises

### Exercise 1: feed the multipliers (on paper)

A layer of a neural network multiplies a 64 × 64 matrix of weights by a 64 × 64 matrix of data. All numbers have 8 bits. The clock has 100 MHz.

1. How many MACs does this need?
2. You have 16 multipliers that work in every cycle. How many cycles, and how many microseconds?
3. The 16 multipliers work like `matmul_4`: each gets two new numbers in each cycle. How many bits per cycle do the two memories have to deliver together?
4. A systolic array with 4 × 4 cells also has 16 multipliers. How many bits per cycle does it need?
5. How many bits does each number of the result need, if you don't want any overflow?

<details>
<summary>Solution</summary>

1. 64³ = 262144.
2. 262144 / 16 = 16384 cycles, or 164 µs.
3. 16 · 2 · 8 = 256 bits.
4. Four numbers of A and four of B: 64 bits, a quarter.
5. One product is at most 2<sup>14</sup>. 64 = 2<sup>6</sup> of them are at most 2<sup>20</sup>. With the sign that's 22 bits. (21 bits end at 2<sup>20</sup> - 1, one too small.) In practice, designers use 24 or 32.

</details>

### Exercise 2: one layer of a neural network

**What to build.** y = W · x, where W is a matrix with 4 rows and 8 columns, and x is a vector of 8 numbers:

y0 = W[0][0]·x[0] + W[0][1]·x[1] + ... + W[0][7]·x[7], and the same for y1, y2 and y3 with the other rows.

The numbers of x come one after the other, for example from a sensor. The next one comes only after you've taken the last one. You have one multiplier.

**Rules.**

- `x` stays as it is until `in_ready` is 1. **You don't have room to store all eight numbers of x.**
- W is in a memory outside. You give the address `{column, row}`, and `w_data` has the number one clock edge later.
- `out_valid` is 1 for one cycle after each group of eight numbers. In this cycle, y0 to y3 are all correct.
- At most 4 cycles for each x, when there is always a new one.
- At most 6500 square microns and 10 ns.

**Before you write**, choose the order of the loops. When x[0] is there, which four products can you calculate? What do you have to remember until x[1] comes? Then make the schedule for the first six cycles with these lines: address, `w_data`, multiplier.

**File:** `labs/22_matrix/ex/matvec.sv`

**Run:** first the function, then the area and the delay:

```bash
scripts/sim.sh labs/22_matrix/ex/matvec.sv
scripts/synth.sh labs/22_matrix/ex/matvec.sv 10
```

**Done when** the first command ends with `RESULT: PASS` and the second one with `BUDGET: PASS`.

<details>
<summary>Hint 1</summary>

The outer loop goes over the columns, the inner one over the rows: x[0] is multiplied by W[0][0], W[1][0], W[2][0] and W[3][0], and each product goes to another sum. The address is a counter with 5 bits.

</details>

<details>
<summary>Hint 2</summary>

`w_data` comes one cycle after its address. So everything that belongs to it must also wait for one cycle: the value of `x`, the number of the row, and the bit that says "this is the first column, start a new sum". If all results are wrong, look there first.

</details>

<details>
<summary>Hint 3: the area is too large</summary>

Count your adders. Four lines like `y0 <= y0 + p` make four of them, but only one works in each cycle. With an array you need just one: `y[row_d] <= ... + p`.

</details>

<details>
<summary>Solution</summary>

```systemverilog
// labs/22_matrix/ex/matvec.sv
module matvec (
  input  logic               clk, rst_n,
  input  logic               in_valid,
  output logic               in_ready,
  input  logic signed [7:0]  x,
  output logic        [4:0]  w_addr,              // {column, row}: column 0 to 7, row 0 to 3
  input  logic signed [7:0]  w_data,
  output logic               out_valid,
  output logic signed [18:0] y0, y1, y2, y3       // all four together
);
  logic signed [18:0] y [0:3];
  logic signed [15:0] p;
  logic signed [7:0]  xr;
  logic        [2:0]  col;
  logic        [1:0]  row, row_d;
  logic               valid, first, last;

  // cycle 1: the address goes to the memory
  assign w_addr   = {col, row};
  assign in_ready = (row == 3);
  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      {col, row} <= 0;
      valid      <= 0;
      last       <= 0;
      out_valid  <= 0;
    end else begin
      if (in_valid) {col, row} <= {col, row} + 1;
      valid     <= in_valid;
      last      <= in_valid && ({col, row} == 31);
      out_valid <= last;
    end

  // cycle 2: the weight is here, x and the row have waited for it
  always_ff @(posedge clk) begin
    xr    <= x;
    row_d <= row;
    first <= (col == 0);
    if (valid) y[row_d] <= first ? p : y[row_d] + p;
  end
  assign p  = xr * w_data;
  assign y0 = y[0];
  assign y1 = y[1];
  assign y2 = y[2];
  assign y3 = y[3];
endmodule
```

We got 5557 square microns. Four open sums of 19 bits are the price for not storing x. If you add a bias and a function like "negative numbers become 0", this is a complete layer of a neural network. You'll meet it again in part F.

</details>

### Exercise 3: rows in, columns out

**What to build.** `matmul_4` needs a row of A and a column of B. But memories usually store both matrices row by row. So we need a block that takes the rows of a 4 × 4 matrix and gives out its columns. It should do this without a pause: while one matrix goes out, the next one comes in.

| step | `row` (first number on the left) | `col` |
|---|---|---|
| 0 to 3 | 11 12 13 14, then 21 22 23 24, 31 32 33 34, 41 42 43 44 | nothing, `out_valid` = 0 |
| 4 | first row of the next matrix | 11 21 31 41 |
| 5 | second row of the next matrix | 12 22 32 42 |
| 6, 7 | and so on | 13 23 33 43, then 14 24 34 44 |

**Rules.**

- A step happens in each cycle with `in_valid` = 1. In all other cycles nothing changes, and `out_valid` is 0.
- `col` and `out_valid` belong to the same cycle as the step.
- The first number is in the bits [7:0] of `row` and `col`.
- At most 5500 square microns and 10 ns. There is no room for two matrices, only for 16 numbers.

**Before you write**, take 16 coins or draw a 4 × 4 field. The first matrix comes in from below, and everything moves up. Where is column 0 now? In which direction does the matrix have to move so that its columns come out one after the other? And which side becomes free for the next matrix?

**File:** `labs/22_matrix/ex/transpose.sv`

**Run:** first the function, then the area and the delay:

```bash
scripts/sim.sh labs/22_matrix/ex/transpose.sv
scripts/synth.sh labs/22_matrix/ex/transpose.sv 10
```

**Done when** the first command ends with `RESULT: PASS` and the second one with `BUDGET: PASS`.

<details>
<summary>Hint 1</summary>

Matrix 1 moves up into the field, and leaves it to the left, column by column. While it leaves, matrix 2 comes in from the right. It's stored on its side now, so it has to leave upwards. Matrix 3 then comes in from below, like the first one.

</details>

<details>
<summary>Hint 2</summary>

One bit says in which direction everything moves. It changes after every fourth step. Each of the 16 registers has two possible sources: the neighbour below or the neighbour on the right. At the edge, the source is `row`.

</details>

<details>
<summary>Solution</summary>

```systemverilog
// labs/22_matrix/ex/transpose.sv
module transpose (
  input  logic        clk, rst_n,
  input  logic        in_valid,
  input  logic [31:0] row,               // column 0 is in [7:0]
  output logic        out_valid,         // 1 in each step, but not during the very first matrix
  output logic [31:0] col                // row 0 is in [7:0]. It belongs to the same cycle as the step
);
  logic [7:0] m [0:3][0:3];
  logic [1:0] n;
  logic       sideways, filled;          // sideways: this matrix moves to the left

  assign out_valid = in_valid && filled;
  always_comb
    for (int i = 0; i < 4; i++) col[8*i +: 8] = sideways ? m[i][0] : m[0][i];

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      n        <= 0;
      sideways <= 0;
      filled   <= 0;
    end else if (in_valid) begin
      n <= n + 1;
      if (n == 3) begin
        sideways <= !sideways;
        filled   <= 1;
      end
    end

  always_ff @(posedge clk)
    if (in_valid)
      for (int r = 0; r < 4; r++)
        for (int c = 0; c < 4; c++)
          if (sideways) m[r][c] <= (c == 3) ? row[8*r +: 8] : m[r][c+1];
          else          m[r][c] <= (r == 3) ? row[8*c +: 8] : m[r+1][c];
endmodule
```

We got 4975 square microns. The simple solution with two memories, where one is filled while the other one is read, needs 256 flip-flops, and they alone are larger than this whole design.

</details>

Next: [session 23, image convolution](04_convolution.md)
