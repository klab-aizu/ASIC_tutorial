# Session 14: data in a stream

A register access costs 7 us. A photo with two million pixels would take 14 seconds, only to get it into the circuit. In this session you build a circuit that takes four pixels in each clock cycle. In the next one you connect it to the memory.

> **Before you start:** you only need Vivado, no board. The files are in `labs/14_axi_stream`. You know valid and ready from the RTL course.

## AXI-Stream

With AXI-Lite, each number has an address. For a picture you don't need this: the pixels come one after the other, always in the same order. **AXI-Stream** leaves the addresses out. What is left is one channel:

| Wire | Who drives it | Meaning |
|---|---|---|
| `tdata` | sender | the data, here 32 bits with four pixels |
| `tvalid` | sender | "the data is good" |
| `tready` | receiver | "I can take it" |
| `tlast` | sender | "this is the last word of the packet" |

![Four words go over](images/stream.svg)

*Fig. 1. A word goes over at a clock edge where `tvalid` and `tready` are both 1.*

Look at word B. The receiver isn't ready, so the sender must keep B on the wires. It may not change it and may not take `tvalid` back. This is the most important rule of the stream.

`tlast` marks the end of a **packet**, for example of a picture. The circuit in this session only passes it on. The DMA in session 15 needs it: without `tlast` it doesn't know that the picture is complete, and it waits forever.

## The circuit

`bright.sv` changes the brightness of a picture. For each pixel it calculates

```text
out = in * gain / 16 + offset
```

and limits the result to 0..255. With `gain` = 16 and `offset` = 0 nothing changes. With `gain` = 24 the contrast is 1.5 times as high.

Four pixels come at once, so the circuit exists four times. `LANES` sets this number.

![Two registers move together](images/step.svg)

*Fig. 2. Multiply in the first cycle, add and limit in the second one.*

What happens when the receiver isn't ready? Then the last register can't let go of its value, so the first one can't either, and no new pixel may come in. One signal does all of this:

```systemverilog
  assign step     = !out_valid || out_ready;  // if the result can't leave, everything stands still
  assign in_ready = step;
```

If the last register is empty (`!out_valid`), the pipeline may move also without a receiver. All registers in the file have `if (step)` in front of them, also the ones for `valid` and `last`.

**Guess first:** why does `last` need two registers, although nobody calculates with it?

It has to stay next to its pixels. The pixels need two cycles, so `last` must take two cycles as well. If you forget this, the packet ends two words too early.

## Step 1: simulate it

1. Make a new project `stream` in your folder `work`, with the KV260 board.
2. Add `bright.sv` and `bright_bad.sv` as design sources, and `tb_bright.sv` as a simulation source.
3. Run the simulation, then **Run All**:

```text
980 words sent, 980 words received
RESULT: PASS
```

The testbench sends 20 packets. The sender makes a pause in one of four cycles, and the receiver too. It checks the results and the order, and also whether a waiting word changes.

Look at the waves, near the beginning. We have kept only the signals of the two streams (select the others and press **Delete**):

![The stream in the simulation](images/stream_wave.png)

*Fig. 3. When `out_ready` is 0 and `out_valid` is 1, everything stands still, and `in_ready` goes to 0 in the same cycle.*

## Step 2: what if you ignore ready?

`bright_bad.sv` is the same circuit with one change:

```systemverilog
  assign step     = 1;
```

It never stops. Many first designs look like this, because with a fast receiver they work.

**Guess first:** of 980 words, how many arrive? The receiver is ready in three of four cycles.

1. In `tb_bright.sv`, change `BAD` to 1.
2. Run the simulation again.

```text
               85000: valid or the data changed before ready came
               95000: got 076ff10f9, but it should be 06a0031b8
              105000: got 09dffffb7, but it should be 076ff10f9
980 words sent, 727 words received
RESULT: FAIL, 979 errors
```

About a quarter of the words is lost. Look at the second and the third line: the value that comes too early in one line is the value that is expected in the next. After the first lost word, all the others are in the wrong place. In a picture you would see that everything moves to the left, more and more.

Set `BAD` back to 0.

> **Why test with random pauses?** In a testbench where `out_ready` is always 1, `bright_bad` passes. On the board the memory isn't always ready, and then the picture is broken. So let your testbench be an unfriendly partner.

## How fast is a stream?

One word goes over in each cycle, if nobody waits. So

```text
speed = clock x bytes in a word
```

| Clock | Width | Speed | A photo with 1920 x 1080 pixels |
|---|---|---|---|
| 100 MHz | 32 bits | 400 MB/s | 5.2 ms |
| 250 MHz | 32 bits | 1000 MB/s | 2.1 ms |
| 250 MHz | 128 bits | 4000 MB/s | 0.5 ms |

Two registers more or less in the pipeline don't change this. They only make the first word come a few nanoseconds later. In session 16 you measure how much of this speed the board really reaches.

## When something goes wrong

| You see | Reason | What to do |
|---|---|---|
| words are missing or come twice | a register moves although the receiver isn't ready | every register needs `if (step)` |
| the simulation hangs | both sides wait: the sender waits for ready, and the receiver waits for valid | `tvalid` must never wait for `tready` |
| the packet has the wrong length | `last` has another delay than the data | give it the same number of registers |
| the first results are `x` | the data registers have no reset. That is fine as long as `out_valid` is 0 | look at the data only when valid is 1 |

## Exercises

### Exercise 1: read the waves (on paper)

**What to do.** Look at Fig. 1 again.

1. How many cycles does the picture show, and in how many of them does a word go over?
2. At 100 MHz with 32 bits, what is the average speed in this picture?
3. The sender takes `tvalid` back in the second cycle, because B isn't collected. What goes wrong?

**Done when** you have an answer for all three.

<details>
<summary>Solution</summary>

1. Seven rising edges, counting the one at the very left. Words go over at four of them.
2. 4 of 7 cycles, so 400 MB/s x 4/7 = about 230 MB/s.
3. It breaks the rule. The receiver may have seen that a word is there and may have prepared itself for it. In Fig. 1, B would simply be lost, and no message would tell you.

</details>

### Exercise 2: add up a packet

**What to build.** A module `add_up`. It adds up all numbers of a packet. After the last one, it sends the sum as a packet with a single word.

| Input | Output |
|---|---|
| 3, 5, 10 (last) | 18 (last) |
| 7 (last) | 7 (last) |

**Rules.**

- The numbers have 16 bits without a sign, the sum has 32 bits.
- The receiver of the sums is slow. A sum must stay until it is collected, and no number may get lost.
- While no sum is waiting, the circuit takes one number in each cycle.

**Before you write**, think about `in_ready`. When exactly must the circuit say "wait"?

**File:** `labs/14_axi_stream/ex/add_up.sv`

**Run:** add `add_up.sv` and `tb_add_up.sv` from the same folder to your project, and set `tb_add_up` as top of the simulation.

**Done when** you see `200 of 200 sums came` and `RESULT: PASS`.

<details>
<summary>Hint</summary>

You need a register for the sum so far, and `out_data` with `out_valid` for the finished one. The simplest rule is the same as in `bright`: take a number only if `!out_valid || out_ready`.

</details>

<details>
<summary>Solution</summary>

```systemverilog
  logic [31:0] sum;                            // of the numbers so far
  logic        take;

  assign in_ready = !out_valid || out_ready;   // the place for the result must be free
  assign take     = in_valid && in_ready;
  assign out_last = 1;                         // each result is a packet of its own

  always_ff @(posedge clk)
    if (!rst_n) begin
      sum       <= 0;
      out_valid <= 0;
    end else begin
      if (out_ready) out_valid <= 0;
      if (take) begin
        sum <= in_last ? 0 : sum + in_data;
        if (in_last) begin
          out_data  <= sum + in_data;
          out_valid <= 1;
        end
      end
    end
```

`out_valid <= 1` stands after `out_valid <= 0`. If a sum leaves and a new one is ready in the same cycle, the last line wins, and that is what we want.

You can do better: while a sum waits, the circuit could already take the numbers of the next packet, and stop only before their last one. Try `assign in_ready = !out_valid || out_ready || !in_last;`. In the testbench, the sender then waits 412 cycles instead of 1010.

</details>

## What to remember

- AXI-Stream is data with valid, ready and last. There are no addresses.
- A word that waits must not change.
- When the output waits, the whole pipeline waits. One signal `step` is enough for this.
- `last` and `valid` need as many registers as the data.
- Speed = clock x width.

In [session 15](15_dma.md) the stream gets its data from the memory of the ARM, and you send a real picture through it.
