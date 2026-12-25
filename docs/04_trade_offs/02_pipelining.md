# Session 18: pipelining

After this session you can make a design faster by cutting it into stages, and you know what it costs and when it doesn't work.

> **Before you start:** open a terminal and type `cd ~/WORKSPACE/rtl_design`, then `source scripts/setup/env.sh`. Type all commands of this session there. The files are in `labs/18_pipelining/`. Open them in an editor next to this text.

A laundry has a washing machine, a dryer and a table for folding. Each step takes half an hour, so one load needs an hour and a half. Nobody waits until the first load is folded before starting the second one. As soon as the washing machine is empty, the next load goes in, and in the end there is a finished load every half hour. Pipelining does this with logic.

## Cut it

The slowest path between two registers sets the clock (session 6). If the path is too long, put registers in the middle of it.

![One long path or three short ones](images/cut.svg)

*Fig. 1. The same logic, cut into three stages. The clock can be almost three times as fast.*

![Four items go through three stages](images/pipe_time.svg)

*Fig. 2. Read it by columns: in cycle 2, three items are in the pipeline at the same time, each one in another stage.*

What changes and what doesn't:

- **Throughput** goes up, because the clock is faster and there is still one result per cycle.
- **Latency** in cycles goes up. In nanoseconds it stays about the same, or gets a little worse.
- **Area** goes up because of the new registers.

"Almost" three times, because every register needs some time for itself. From session 6 you know that a flip-flop takes about 0.6 ns to put out its value and wants its input 0.2 to 0.3 ns before the edge. So each stage pays nearly 1 ns before any work is done. With stages of 9 ns that's nothing. With stages of 2 ns it's half of the time.

## Three versions of a·b + c·d

This formula is everywhere in graphics and in neural networks. The folder has it three times, always with 8-bit numbers and one result per cycle.

`dot_1.sv` calculates everything between two registers:

```systemverilog
y <= a0 * b0 + c0 * d0;
```

`dot_2.sv` stores the two products first:

```systemverilog
p1 <= a0 * b0;
q1 <= c0 * d0;
y  <= p1 + q1;
```

![Two stages](images/dot_stages.svg)

*Fig. 3. `dot_2`. The bits at the bottom go through the same number of registers as the data.*

`dot_3.sv` also cuts the multipliers in two. It multiplies by the upper and the lower four bits of `b0` separately and adds the two parts in the next stage.

Two habits keep you out of trouble here:

1. Give each signal the number of its stage: `a0`, `p1`, `y2`. In one line, all signals on the right side must have the same number. If you see `p1 + c0`, you're mixing two different items.
2. Everything that belongs to an item travels with it, also the valid bit. It goes through a chain of flip-flops: `{out_valid, v1, v0} <= {v1, v0, in_valid}`.

Run the testbench that compares all three:

```bash
scripts/sim.sh labs/18_pipelining/tb_dot.sv
```

```
dot_1: first result after 2 cycles, 1155 results
dot_2: first result after 3 cycles, 1155 results
dot_3: first result after 4 cycles, 1155 results
RESULT: PASS
```

(The number of results can be a little different on your side.) Same results, but each new stage adds one cycle at the beginning.

## What it costs and what it brings

Guess before you go on: at a slow clock of 10 ns, which version is the smallest? And at 4 ns? Then synthesize all three with three time limits (this takes a few minutes):

```bash
scripts/synth.sh labs/18_pipelining/dot_1.sv labs/18_pipelining/dot_2.sv labs/18_pipelining/dot_3.sv 10 6 4
```

```
design             param    limit ns   area um2   delay ns   cells    FFs
dot_1              -              10       4139       9.94     390     51
dot_1              -               6       5301       6.00     440     51
dot_1              -               4       8760       4.49    1714     51
dot_2              -              10       5044       9.94     496     84
dot_2              -               6       5729       5.99     584     84
dot_2              -               4       7716       4.00    1179     84
dot_3              -              10       6309       8.43     588    133
dot_3              -               6       6548       5.84     735    133
dot_3              -               4       7697       4.00     834    133
```

At 10 ns, the registers are pure cost: `dot_3` is half as large again as `dot_1`, and nobody needs its speed.

At 4 ns it turns around. Genus tries everything to make `dot_1` faster. It more than doubles the area, and it still ends at 4.49 ns. The two pipelined versions reach 4 ns and are smaller. When a path is far too long, a register is cheaper than larger gates.

What if you ask for 3 ns? We tried it with the two pipelined versions. `dot_2` ends at 3.69 ns with 9339 square microns, and `dot_3` at 3.12 ns with 9597. The third stage helps now, but neither of them reaches 3 ns. The next step would be a fourth stage, or a smarter cut.

So don't add stages because fast is good. Add them when the timing report shows a path that is too long for the clock that you need.

## Where to cut

A good cut makes all stages equally long, because the clock has to wait for the slowest one. In `dot_2` the first stage is a multiplication and the second one an addition. Which one limits the clock? Open `dot_2` in PrimeTime, synthesized for 6 ns:

```bash
scripts/timing.sh labs/18_pipelining/dot_2.sv 6
```

Type these two commands at the prompt. The first one shows the slowest path that ends at the registers of the products, the second one the slowest path that ends at `y`:

```
report_timing -to p1_reg*/D
report_timing -to y_reg*/D
```

Look at `data arrival time` in both reports. We got 5.70 ns for the multiplication and 5.38 ns for the addition. Did you expect such a small difference?

An addition doesn't need 5 ns. But Genus had 5 ns, so it used a small and slow adder and saved area. Synthesis tools always do this, and therefore a report with a relaxed clock doesn't tell you which stage is the difficult one. You see it only when the clock is too fast. In our run with 3 ns, the worst path of `dot_2` goes from `a0` to `p1`: the multiplication. This is why `dot_3` cuts the multiplier and leaves the addition alone.

Leave PrimeTime with `exit`.

## Loops can't be cut

A running sum looks harmless:

```systemverilog
sum <= sum + x;
```

![A loop with one register and with two](images/loop_limit.svg)

*Fig. 4. Left: the new sum must be ready at the next clock edge, because the next addition needs it. Right: with a second register in the loop, the sum comes back too late, and you get two separate sums.*

If you put a register into this loop, the circuit calculates something else. This is the limit of pipelining: **a result that is needed in the next cycle can't take two cycles.** Everything outside of such a loop can be cut as often as you want.

There are ways around it, and all of them change the algorithm. The right side of Fig. 4 is one. It makes one sum of all numbers with an even position and one of all with an odd position. At the end you add both. For a sum that's fine, because the order of the additions doesn't matter.

## Stop!

So far, the receiver always took the result. If it can say "not now", as in session 12, all stages must stop. Otherwise the items at the end get overwritten by those behind them. The simplest way is one signal for the whole pipeline, and you'll build this in exercise 3.

## Exercises

### Exercise 1: find the best cut (on paper)

A calculation has five steps, one after the other. They take 2 ns, 3 ns, 1 ns, 4 ns and 2 ns. Each register costs 1 ns per stage (its own delay and the setup time together).

1. What is the shortest clock period without any cut? What is the latency in ns, from the register at the input to the one at the output?
2. You may cut once. Where? What is the new period, and what is the latency?
3. You may cut twice. Where?
4. Does a sixth stage make it faster, if you can only cut between the steps?

<details>
<summary>Solution</summary>

1. 12 ns of logic and 1 ns for the register: 13 ns. The latency is one cycle, also 13 ns.
2. After the third step: 6 ns and 6 ns. The period is 7 ns, and the latency is 2 cycles or 14 ns. The throughput is 1.86 times higher.
3. The slowest stage should be as short as possible. 2 + 3, 1 + 4 and 2 gives stages of 5, 5 and 2 ns, so the period is 6 ns. No other choice is better: the step with 4 ns and a neighbour, or the first three steps together, are always at least 5.
4. No. With a register after every step, there are five stages, and the longest one has 4 + 1 = 5 ns. There is no other place to cut. To go on, you have to look inside the step with 4 ns.

</details>

### Exercise 2: mix two colours

**What to build.** To show a transparent window, a screen mixes the pixel `a` of the window with the pixel `b` behind it. `alpha` says how much you see of `a`:

y = (a · alpha + b · (255 - alpha) + 128) / 256

| `a` | `b` | `alpha` | `y` |
|---|---|---|---|
| 200 | 100 | 255 | 199 |
| 200 | 100 | 0 | 100 |
| 200 | 100 | 128 | 150 |

The file already contains a version that works. It does everything in one cycle and is too slow. Cut it into stages.

**Rules.**

- A new pixel can come in at every clock edge.
- You may use as many stages as you want. `out_valid` must be 1 in the cycle in which `y` belongs to this pixel.
- At most 7500 square microns and 4 ns.

**Before you write**, draw the operations: one subtraction, two multiplications, two additions. Where do you put the registers? Give each signal the number of its stage. The value `255 - alpha` must arrive at the multiplier together with `b`.

**File:** `labs/18_pipelining/ex/blend.sv`

**Run:** first the function, then the area and the delay. This time the limit is 4 ns, so there is a 4 at the end:

```bash
scripts/sim.sh labs/18_pipelining/ex/blend.sv
scripts/synth.sh labs/18_pipelining/ex/blend.sv 4
```

**Done when** the first command ends with `RESULT: PASS` and the second one with `BUDGET: PASS`.

<details>
<summary>Hint 1</summary>

Start with a register for the inputs (stage 0), one behind the multipliers (stage 1) and one behind the additions. Simulate it. If the pixels are right but come at the wrong time, count the flip-flops in the chain of the valid bit.

</details>

<details>
<summary>Hint 2</summary>

`255 - alpha` doesn't need a subtractor. Write 255 in binary: 11111111. What happens if you subtract a number from it? If the delay is fine but the area is too large, Genus had to use big, fast cells in the multipliers. Cut the multipliers as `dot_3.sv` does, and the area shrinks too.

</details>

<details>
<summary>Solution</summary>

```systemverilog
// labs/18_pipelining/ex/blend.sv
module blend (
  input  logic       clk, rst_n,
  input  logic       in_valid,
  input  logic [7:0] a, b, alpha,
  output logic       out_valid,
  output logic [7:0] y
);
  logic        v0, v1, v2;
  logic [7:0]  a0, b0, al0, be0;                 // stage 0: 255 - alpha is alpha with all bits inverted
  logic [11:0] pl1, ph1, ql1, qh1;               // stage 1: products of 8 x 4 bits
  logic [15:0] p2, q2;                           // stage 2: put the halves together
  logic [16:0] sum;

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) {out_valid, v2, v1, v0} <= 0;
    else        {out_valid, v2, v1, v0} <= {v2, v1, v0, in_valid};

  assign sum = p2 + q2 + 17'd128;                // stage 3

  always_ff @(posedge clk) begin
    a0  <= a;   al0 <= alpha;
    b0  <= b;   be0 <= ~alpha;
    pl1 <= a0 * al0[3:0];   ph1 <= a0 * al0[7:4];
    ql1 <= b0 * be0[3:0];   qh1 <= b0 * be0[7:4];
    p2  <= pl1 + {ph1, 4'd0};
    q2  <= ql1 + {qh1, 4'd0};
    y   <= sum[15:8];
  end
endmodule
```

We got 6873 square microns and 4.00 ns. The version in the starter file, with everything in one stage, ends at 4.10 ns with 8538 square microns when Genus tries its best.

255 - alpha is the same as `~alpha`: when all bits are 1, there is never a borrow, and each bit is simply inverted.

</details>

### Exercise 3: a pipeline that can wait

**What to build.** The file has a pipeline with three registers in a row that calculates (a + b) · c. It works as long as the receiver takes every result at once. Add `in_ready` and `out_ready`, so that nothing gets lost when the receiver makes a pause.

**Rules.**

- Both sides follow the rules of session 12.
- `out_valid` and `y` don't change while `out_valid` is 1 and `out_ready` is 0.
- If nobody waits, one result comes in every cycle.
- You need no additional registers.

**Before you write**, look at `stage.sv` from session 12. There, one register asks: may I take something new? Now there are three registers. What is the simplest answer that is always safe?

**File:** `labs/18_pipelining/ex/pipe_stall.sv`

**Run:**

```bash
scripts/sim.sh labs/18_pipelining/ex/pipe_stall.sv
```

**Done when** the last line is `RESULT: PASS`.

<details>
<summary>Hint</summary>

One signal `go` for all: either all stages move, or none of them. When may they move? When the last register is empty or is being emptied. Don't forget the valid bits, they have to stop too.

</details>

<details>
<summary>Solution</summary>

```systemverilog
// labs/18_pipelining/ex/pipe_stall.sv
module pipe_stall (
  input  logic        clk, rst_n,
  input  logic        in_valid,
  output logic        in_ready,
  input  logic [7:0]  a, b, c,
  output logic        out_valid,
  input  logic        out_ready,
  output logic [16:0] y
);
  logic        v0, v1;
  logic [7:0]  a0, b0, c0, c1;
  logic [8:0]  s1;
  logic        go;                       // all stages move, or none of them

  assign go       = !out_valid || out_ready;
  assign in_ready = go;

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n)  {out_valid, v1, v0} <= 0;
    else if (go) {out_valid, v1, v0} <= {v1, v0, in_valid};

  always_ff @(posedge clk)
    if (go) begin
      {a0, b0, c0} <= {a, b, c};
      s1 <= a0 + b0;   c1 <= c0;
      y  <= s1 * c1;
    end
endmodule
```

This is simple and correct. It has two weaknesses. `go` drives every flip-flop of the pipeline, which becomes slow when the pipeline is large. And if there is a hole in the middle, it doesn't get filled while the output waits. For long pipelines, people let the data run without stopping into a FIFO at the end, and accept new items only while the FIFO has room for everything that is on its way.

</details>

Next: [session 19, one filter in four ways](03_filter.md)
