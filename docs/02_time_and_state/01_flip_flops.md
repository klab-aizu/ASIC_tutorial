# Session 6: flip-flops and the clock

After this session you know what a register really does at the clock edge, how fast a clock can be, and why `<=` and `=` are not the same.

> **Before you start:** open a terminal and type `cd ~/WORKSPACE/rtl_design`, then `source scripts/setup/env.sh`. Type all commands of this session there. The files are in `labs/06_flip_flops/`. Open them in an editor next to this text.

In part A almost everything was combinational: the output follows the input, and nothing is remembered. From now on circuits have a past. All of it is stored in one kind of cell.

## The flip-flop

A flip-flop has a data input `d`, a clock input, and an output `q`. At the rising edge of the clock it looks at `d` and puts this value on `q`. Then it ignores `d` until the next edge.

![q takes the value of d at each rising edge](images/sampling.svg)

*Fig. 1. The dashed lines are the rising edges. `q` changes only there. The short pulse of `d` between two edges is lost.*

In SystemVerilog:

```systemverilog
always_ff @(posedge clk)
  q <= d;
```

If `d` and `q` have eight bits, you get eight flip-flops with the same clock. This is a register.

You have also met the latch, in session 2. A latch is transparent as long as its enable is 1, so its output can change in the middle of a cycle. That makes timing hard to check, and in this course every latch is a mistake.

## A register for daily use

`labs/06_flip_flops/register.sv` has two more inputs:

```systemverilog
always_ff @(posedge clk or negedge rst_n)
  if (!rst_n)  q <= 0;
  else if (en) q <= d;
```

`rst_n` is the reset. After you switch on a chip, each flip-flop has some value, and nobody knows which. The reset brings them to a known state. The `_n` means active low: 0 resets, 1 is normal operation. Because `negedge rst_n` is in the first line, the reset works at once and doesn't wait for a clock edge.

`en` is the enable. If it's 0, no line in the block writes to `q`, so `q` keeps its value. In a combinational block this would have given you a latch. Here it's fine, because a flip-flop can hold a value.

![A register with enable and reset](images/enable.svg)

*Fig. 2. The enable becomes a multiplexer in front of the flip-flop: take the new value, or take your own output again.*

The testbench `tb_register.sv` changes the inputs at certain times. Cover the last column of the table below, work out `q` for each line, and then run it:

```bash
scripts/sim.sh labs/06_flip_flops/register.sv
```

```
time   rst_n en   d |   q
  0 ns   1   0    0 |   x
  2 ns   0   0    0 |   0
 12 ns   1   0   11 |   0
 22 ns   1   1   11 |   0
 25 ns   1   1   11 |  11
 32 ns   1   1   22 |  11
 35 ns   1   1   22 |  22
 42 ns   1   0   33 |  22
 58 ns   0   0   33 |   0
```

The rising edges are at 5, 15, 25 ns and so on. At 0 ns `q` is `x`, the simulator's word for "unknown". The reset at 2 ns clears it, and there is no clock edge anywhere near. At 45 and 55 ns there are two more edges, but `en` is 0, so 33 never gets in.

Do all registers need a reset? The ones that control something do, such as states, counters and valid bits. A register that only carries data can go without, if a valid bit says when the data counts. It's a little smaller. When you're not sure, give it a reset.

## <= and =

Three registers in a row, written in two ways:

```systemverilog
always_ff @(posedge clk) begin        always_ff @(posedge clk) begin
  a <= in;                              a = in;
  b <= a;                               b = a;
  c <= b;                               c = b;
end                                   end
```

The left one is `shift_good.sv`, the right one `shift_bad.sv`. This testbench sends the numbers 1 to 5 into both of them. Before you run it, write down what `c` will be in the last line, for the left and for the right one:

```bash
scripts/sim.sh labs/06_flip_flops/tb_shift.sv
```

```
         with <=        with =
in |   a   b   c  |   a   b   c
 1 |   1   0   x  |   1   1   1
 2 |   2   1   0  |   2   2   2
 3 |   3   2   1  |   3   3   3
 4 |   4   3   2  |   4   4   4
 5 |   5   4   3  |   5   5   5
```

On the left a number moves one register further in each cycle. On the right it is in all three at once.

![Three registers in a row, and three copies](images/shift_registers.svg)

*Fig. 3. The circuits that the two blocks describe.*

`=` works like in C: `a` gets its new value, and the next line already uses it. `<=` works like the hardware: at the edge, all right-hand sides are read first, and then all registers change together. The swap from session 1 works for the same reason.

The rule is short, and you never have to think about it again:

- In `always_ff`, write `<=`.
- In `always_comb` and `assign`, write `=`.
- Write to each signal from one block only.

## How fast can the clock be

Between two clock edges, a signal leaves a flip-flop, goes through some logic, and has to arrive at the next flip-flop in time. In time means a bit before the edge:

![d has to be stable around the clock edge](images/setup_hold.svg)

*Fig. 4. `d` must be stable for the setup time before the edge and for the hold time after it. If it changes in this window, the flip-flop may take the old value, the new one, or need a while to decide.*

So one clock cycle has to have room for three things: the flip-flop that sends, the logic, and the setup time of the flip-flop that receives. `add_path.sv` has registers, a 16-bit adder, and a register again. Synthesize it with three time limits:

```bash
scripts/synth.sh labs/06_flip_flops/add_path.sv 20 3 2
```

```
design             param    limit ns   area um2   delay ns   cells    FFs
add_path           -              20       1271      13.70      65     48
add_path           -               3       1503       2.99     152     48
add_path           -               2       2013       2.09     239     48
```

Print the timing report of the first line:

```bash
cat work/synth/add_path_20/timing.rpt
```

In the table at the end, the first entry with a delay is the flip-flop (`dfxtp`, 544 ps), and then come 16 cells of the adder. The setup time is in the head of the report, in the line `Setup:- 294`. Together:

![The three parts of a clock period](images/reg_path.svg)

*Fig. 5. The path in the first line. 0.54 ns after the clock edge the first flip-flop has its output ready, the adder takes 12.86 ns, and the result has to wait at the next flip-flop 0.29 ns before the edge.*

The shortest period is 13.70 ns, which is a frequency of 1 / 13.70 ns = 73 MHz. With the limit of 3 ns, Genus builds a faster adder, and the same code runs at 334 MHz. At 2 ns it fails. For registered designs, the column `delay` always includes all three parts, so you can read it as the shortest clock period.

Look at the third line once more. About 0.8 ns of each cycle belong to the flip-flops. If you cut a path into shorter and shorter pieces, you pay this again and again. We come back to this with pipelining in session 18.

What about the hold time? It gets violated if data arrives too early, when there is no logic between two flip-flops and the clock reaches the second one late. It depends on the wires, so the place and route tool takes care of it by adding small delays. A slow path you can always save with a slower clock. A hold violation doesn't go away at any clock speed, and the chip is lost.

## Exercises

### Exercise 1: the highest frequency (on paper)

The logic between two registers takes 4.2 ns. As in Fig. 5, the flip-flop needs 0.54 ns after the clock edge, and the setup time is 0.29 ns.

1. What is the shortest clock period, and what frequency is that? (Frequency in MHz = 1000 / period in ns.)
2. You put another register exactly into the middle of the logic, so that each half takes 2.1 ns. What is the frequency now?
3. Why isn't it twice as high?

<details>
<summary>Solution</summary>

1. 4.2 + 0.54 + 0.29 = 5.03 ns, or 199 MHz.
2. 2.1 + 0.83 = 2.93 ns, or 341 MHz, 1.7 times as fast.
3. The logic was halved, but the 0.83 ns of the flip-flops are still there in each half.

</details>

### Exercise 2: notice that a button was pressed

**What to build.** The input `button` stays at 1 as long as somebody holds the button, which can be thousands of clock cycles. The output `rise` should be 1 for one cycle only, at the moment when `button` goes from 0 to 1.

| cycle | 1 | 2 | 3 | 4 | 5 | 6 | 7 |
|---|---|---|---|---|---|---|---|
| `button` | 0 | 0 | 1 | 1 | 1 | 0 | 1 |
| `rise` | 0 | 0 | 1 | 0 | 0 | 0 | 1 |

`rise` comes in the same cycle as the change, not one later. The reset `rst_n` works like in `register.sv`.

**File:** `labs/06_flip_flops/ex/edge_detect.sv`

**Run:**

```bash
scripts/sim.sh labs/06_flip_flops/ex/edge_detect.sv
```

**Done when** the last line is `RESULT: PASS`.

<details>
<summary>Hint</summary>

To know that something has changed, you have to remember how it was. Use a flip-flop, `old`, that takes `button` at each clock edge. Then an `assign`: when is `rise` 1, seen from `button` and `old`?

</details>

<details>
<summary>Solution</summary>

```systemverilog
// labs/06_flip_flops/ex/edge_detect.sv
module edge_detect (
  input  logic clk,
  input  logic rst_n,
  input  logic button,
  output logic rise
);
  logic old;                       // the button one cycle ago

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) old <= 0;
    else        old <= button;

  assign rise = button & ~old;
endmodule
```

This pattern is worth knowing by heart. "Something has changed" always means a flip-flop with the old value and a comparison. (A real button isn't in step with your clock, so it needs two more flip-flops in front. That's in session 16.)

</details>

### Exercise 3: clean up a noisy signal

**What to build.** The input `noisy` sometimes jumps for a short time. The output `clean` changes only when the input has been the same at three clock edges in a row:

- three times 1: `clean` becomes 1,
- three times 0: `clean` becomes 0,
- anything else: `clean` keeps its value.

| clock edge | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 |
|---|---|---|---|---|---|---|---|---|
| `noisy` at the edge | 1 | 0 | 1 | 1 | 1 | 0 | 0 | 0 |
| `clean` after the edge | 0 | 0 | 0 | 0 | 1 | 1 | 1 | 0 |

`clean` changes at the same edge that takes the third sample. After the reset, `clean` is 0, and the samples before count as 0.

**File:** `labs/06_flip_flops/ex/three_ones.sv`

**Run:**

```bash
scripts/sim.sh labs/06_flip_flops/ex/three_ones.sv
```

**Done when** the last line is `RESULT: PASS`. How many flip-flops did you need? Check with:

```bash
scripts/synth.sh labs/06_flip_flops/ex/three_ones.sv
```

<details>
<summary>Hint</summary>

Remember the last two samples in `logic [1:0] old;`. The third sample is the one that is at the input right now. `{old, noisy}` puts all three side by side, and you can compare them with `3'b111`. To push a new sample in: `old <= {old[0], noisy};`

</details>

<details>
<summary>Solution</summary>

Three flip-flops: two old samples and the output.

```systemverilog
// labs/06_flip_flops/ex/three_ones.sv
module three_ones (
  input  logic clk,
  input  logic rst_n,
  input  logic noisy,
  output logic clean
);
  logic [1:0] old;                 // the two samples before

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      old   <= 0;
      clean <= 0;
    end else begin
      old <= {old[0], noisy};
      if ({old, noisy} == 3'b111)      clean <= 1;
      else if ({old, noisy} == 3'b000) clean <= 0;
    end
endmodule
```

If you used three flip-flops for the samples and one for `clean`, the output changes one cycle later, and the testbench complains. Off-by-one-cycle errors are the most common bugs of all. Drawing the clock edges on paper helps.

</details>

Next: [session 7, counters and shift registers](02_counters.md)
