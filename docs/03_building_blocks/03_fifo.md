# Session 13: FIFOs

After this session you can build a queue between two blocks, calculate how deep it has to be, and test it properly.

> **Before you start:** open a terminal and type `cd ~/WORKSPACE/rtl_design`, then `source scripts/setup/env.sh`. Type all commands of this session there. The files are in `labs/13_fifo/`. Open them in an editor next to this text.

With valid and ready, a fast sender has to wait for a slow receiver. Some senders can't wait. A camera delivers its pixels whether you're ready or not. If the receiver is fast enough on average, a queue in between solves the problem: it fills during a burst and empties during the pause. In hardware the queue is called a FIFO, for first in, first out.

## A ring of places

The obvious idea is a row of registers where all items move up when the first one leaves. With 64 places, every item would move 64 times. It's better to leave the items where they are and to move two pointers.

![A ring with eight places](images/fifo_ring.svg)

*Fig. 1. `wr` is the place for the next item that comes in, `rd` is the item that leaves next. Both only ever move to the right.*

When an item comes in, it's written to place `wr`, and `wr` goes up by one. When an item leaves, only `rd` goes up. With eight places and pointers of 3 bits, 7 + 1 is 0, and the ring closes by itself.

One problem is left. When `wr` and `rd` point to the same place, the FIFO is empty. After eight items came in, they point to the same place again, and now it's full. The trick is to give both pointers one bit more than they need. For 8 places they have 4 bits and count from 0 to 15:

| | `wr` | `rd` | lower 3 bits | top bit |
|---|---|---|---|---|
| empty | 0101 | 0101 | equal | equal |
| full | 1101 | 0101 | equal | different |

If the top bits are different, `wr` has gone around once more than `rd`.

Open `labs/13_fifo/fifo.sv`. Both sides have the handshake from the last session:

```systemverilog
localparam A = $clog2(DEPTH);
logic [W-1:0] mem [0:DEPTH-1];
logic [A:0]   wr, rd;                 // one bit more than an address needs

assign out_valid = (wr != rd);
assign in_ready  = !(wr[A] != rd[A] && wr[A-1:0] == rd[A-1:0]);
assign out_data  = mem[rd[A-1:0]];
```

`mem [0:DEPTH-1]` with the brackets behind the name is an array: `DEPTH` places, each with `W` bits, and `mem[3]` is one of them. `$clog2(DEPTH)` is the number of bits for an address, 3 for 8 places.

The rest are the two pointers with an enable each, and one line that writes to the memory. The size must be a power of two. Exercise 2 removes this limit.

## Test it at the edges

A FIFO works nearly always. The bugs are at two points: when it's full and when it's empty. So the testbench `tb_fifo.sv` goes there on purpose. It fills the FIFO and tries to write two more items, empties it and tries to read two more, and lets both sides work at the same time. Then it makes 15000 random cycles, some of them with a fast sender and some with a fast receiver, so that the FIFO is often full and often empty. A long list in the testbench is the model.

Run it in the ModelSim window:

```bash
scripts/sim.sh labs/13_fifo/fifo.sv gui
```

1. Click on the tab `Wave`.
2. Type `wave zoom range 0ns 250ns` into the `Transcript` and press Enter.
3. Look at `wr` and `rd`. At which value of `wr` does `in_ready` go to 0? What are the lowest three bits of this number?

![A FIFO fills up and empties again](images/fifo_wave.png)

*Fig. 2. Eight items go in, then eight come out. `in_data` changes all the time, but after `in_ready` has gone to 0, nothing is stored.*

In the lower part you see that `out_data` shows the first item as soon as it's inside, before anybody asks. This kind is called "first word fall through". There are also FIFOs that deliver the data one cycle after you ask for it. When you use a FIFO that somebody else wrote, find out first which kind it is.

## How deep?

You will calculate this for real designs, so let's do it once. The camera sends 16 pixels in 16 cycles, then it pauses for 16 cycles. The receiver takes one pixel in every second cycle. On average both have the same speed.

![The number of items over time](images/burst.svg)

*Fig. 3. During the burst 16 pixels come in and 8 go out. After 16 cycles, 8 are inside. The pause is long enough to get rid of them.*

The calculation has two steps:

1. Depth = what comes in during the burst minus what goes out during the same time: 16 - 16 / 2 = 8.
2. Check that the pause is long enough to empty the FIFO: 8 pixels at one in every two cycles need 16 cycles. This is just enough.

Is a depth of 8 enough, then? `tb_burst.sv` sends 100 bursts through FIFOs with different depths and counts the lost pixels. Run it:

```bash
scripts/sim.sh labs/13_fifo/tb_burst.sv
```

```
depth  2:  700 of 1600 pixels lost
depth  4:  500 of 1600 pixels lost
depth  8:  100 of 1600 pixels lost
depth 16:    0 of 1600 pixels lost
```

With 8 places, one pixel in each burst is lost. When the 16th pixel comes, all eight places are taken. The receiver takes a pixel at this same edge, but `in_ready` doesn't know that: it's 0 whenever the FIFO is full. You could let `in_ready` look at `out_ready`, as `stage` does, and get the long path of session 12 in return. The calculation is right on average, and such details change it by one or two places. In a real project, calculate first, then add a few places, then simulate the worst case.

What do these places cost? Synthesize four depths:

```bash
scripts/synth.sh labs/13_fifo/fifo.sv DEPTH=4 DEPTH=8 DEPTH=16 DEPTH=32 10
```

```
design             param    limit ns   area um2   delay ns   cells    FFs
fifo               DEPTH=4        10       1424       3.65     119     38
fifo               DEPTH=8        10       2659       4.11     232     72
fifo               DEPTH=16       10       5074       4.48     441    138
fifo               DEPTH=32       10       9707       5.02     858    268
```

About 300 square microns for every place of 8 bits. Twice the depth costs nearly twice the area, and the pointers hardly count. So "let's take 64, just to be safe" is a decision that costs as much as four 16-bit multipliers.

A FIFO doesn't help if the receiver is too slow on average. Then every depth is too small, and it only takes longer until the first pixel is lost.

## Exercises

### Exercise 1: calculate the depth (on paper)

A sender delivers 100 items in 100 cycles and then makes a pause. The receiver takes 3 items in every 4 cycles.

1. How deep must the FIFO be? `fifo.sv` needs a power of two. Which one do you choose?
2. How long must the pause be, so that the FIFO is empty before the next burst?
3. The pause is only 20 cycles long. How deep must the FIFO be now?

<details>
<summary>Solution</summary>

1. During the burst 75 items go out, so 25 are left. Take 32. That also gives you some reserve.
2. 25 items at 3 in 4 cycles need 33.3 cycles, so at least 34.
3. No depth is enough. In 20 cycles only 15 items leave, and 10 stay behind. After every burst there are 10 more. You need a faster receiver or a slower sender.

</details>

### Exercise 2: any depth, and a level

**What to build.** A FIFO that can have any depth, for example 6, and that tells you how many items are inside. Some blocks need this: a sender that wants to write a packet of four items first checks that there is room for all of them.

| items inside | `level` | `in_ready` | `out_valid` | `almost_full` |
|---|---|---|---|---|
| 0 | 0 | 1 | 0 | 0 |
| 3 | 3 | 1 | 1 | 0 |
| 4 | 4 | 1 | 1 | 1 |
| 6 | 6 | 0 | 1 | 1 |

**Rules.**

- The table is for `DEPTH` = 6. `almost_full` is 1 when two or fewer places are free.
- The handshakes work as in `fifo.sv`.
- If an item comes in and another one goes out at the same edge, `level` stays the same.

**Before you write**, think about the two pointers. With 6 places they go from 0 to 5. What happens at 5 + 1 if you do nothing? And do you still need the extra bit, now that you have `level`?

**File:** `labs/13_fifo/ex/fifo_count.sv`

**Run:**

```bash
scripts/sim.sh labs/13_fifo/ex/fifo_count.sv
```

**Done when** the last line is `RESULT: PASS`.

<details>
<summary>Hint</summary>

Define two signals first: `push = in_valid && in_ready` and `pop = out_valid && out_ready`. Then `level` has three cases: only `push`, only `pop`, and everything else. The pointers must go back to 0 after `DEPTH - 1`, like the counter in session 7.

</details>

<details>
<summary>Solution</summary>

```systemverilog
// labs/13_fifo/ex/fifo_count.sv
module fifo_count #(parameter W = 8, DEPTH = 6) (
  input  logic                   clk, rst_n,
  input  logic                   in_valid,
  output logic                   in_ready,
  input  logic [W-1:0]           in_data,
  output logic                   out_valid,
  input  logic                   out_ready,
  output logic [W-1:0]           out_data,
  output logic [$clog2(DEPTH+1)-1:0] level,
  output logic                   almost_full
);
  logic [W-1:0]             mem [0:DEPTH-1];
  logic [$clog2(DEPTH)-1:0] wr, rd;
  logic                     push, pop;

  assign in_ready    = (level != DEPTH);
  assign out_valid   = (level != 0);
  assign almost_full = (level >= DEPTH - 2);
  assign out_data    = mem[rd];
  assign push        = in_valid && in_ready;
  assign pop         = out_valid && out_ready;

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      wr    <= 0;
      rd    <= 0;
      level <= 0;
    end else begin
      if (push) wr <= (wr == DEPTH - 1) ? 0 : wr + 1;     // go back to 0 yourself
      if (pop)  rd <= (rd == DEPTH - 1) ? 0 : rd + 1;
      if (push && !pop)      level <= level + 1;
      else if (pop && !push) level <= level - 1;          // both: no change
    end

  always_ff @(posedge clk)
    if (push) mem[wr] <= in_data;
endmodule
```

A common bug is to write `if (push) level <= level + 1; if (pop) level <= level - 1;`. When both happen, the last line wins and the level is one too small.

</details>

### Exercise 3: break a FIFO

**What to build.** A testbench. `queue4.sv` is a correct FIFO with 4 places, and the comment at its top says exactly what it promises. There are also eight broken versions of it. Your testbench must accept the correct design and find all eight bugs. You did the same with a counter in session 9.

**Rules.**

- Change only `tb_queue4.sv`.
- Don't look into `bugs_queue4.sv` before you are finished.
- The testbench prints `RESULT: PASS` when it found no error, and `RESULT: FAIL` otherwise.

**Before you write**, read the five promises in `queue4.sv`. For each of them, write down a situation where a bad design would break it. What happens at the edges, full and empty? What if both sides move at the same time?

**File:** `labs/13_fifo/ex/tb_queue4.sv`

**Run:** first with the correct design, then with the broken ones:

```bash
scripts/sim.sh labs/13_fifo/ex/tb_queue4.sv
scripts/grade_tb.sh labs/13_fifo/ex/tb_queue4.sv
```

**Done when** the second command ends with `GRADE: 8 of 8 bugs found`.

<details>
<summary>Hint 1</summary>

Write a task `cycle(iv, ordy, x)` that sets the inputs, waits a little, checks all three outputs, and goes on to the next falling edge. Then the test itself is a list of such calls. For the model, take an array and two numbers: how many items went in, and how many came out.

</details>

<details>
<summary>Hint 2</summary>

If one or two bugs are left: Do you write while it's full and the receiver is ready? Do you read while it's empty? Is there exactly one item inside when both sides move? Did you send every possible value once?

</details>

<details>
<summary>Solution</summary>

```systemverilog
// labs/13_fifo/ex/tb_queue4.sv
module tb_queue4;
  logic clk = 0, rst_n = 0, in_valid = 0, in_ready, out_valid, out_ready = 0;
  logic [7:0] in_data = 0, out_data;
  int errors = 0;
  queue4 dut (.*);
  always #5 clk = ~clk;

  // The model: everything that went in, and how many went in and out
  logic [7:0] list [0:9999];
  int in_count = 0, out_count = 0, n;

  task cycle(input logic iv, input logic ordy, input logic [7:0] x);
    in_valid = iv;  out_ready = ordy;  in_data = x;
    n = in_count - out_count;                    // items inside before the edge
    #1;
    if (in_ready  !== (n < 4)) errors++;
    if (out_valid !== (n > 0)) errors++;
    if (n > 0 && out_data !== list[out_count]) errors++;
    if (iv && n < 4) begin list[in_count] = x;  in_count++; end
    if (ordy && n > 0) out_count++;
    @(negedge clk);
  endtask

  initial begin
    repeat (2) @(negedge clk);  rst_n = 1;
    repeat (3) cycle(0, 1, 0);                   // take from the empty FIFO
    for (int i = 0; i < 6; i++) cycle(1, 0, i);  // fill it, and try to go on
    cycle(1, 1, 99);                             // full, and both sides want to
    repeat (6) cycle(0, 1, 0);                   // empty it, and try to go on
    for (int i = 0; i < 256; i++) cycle(1, 1, i);           // every value, both at once
    repeat (3000) cycle($urandom, $urandom, $urandom);
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
```

</details>

Next: [session 14, memories](04_memories.md)
