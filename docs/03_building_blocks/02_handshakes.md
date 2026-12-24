# Session 12: handshakes

After this session you can connect two blocks that don't know how fast the other one is, and nothing gets lost.

> **Before you start:** open a terminal and type `cd ~/WORKSPACE/rtl_design`, then `source scripts/setup/env.sh`. Type all commands of this session there. The files are in `labs/12_handshake/`. Open them in an editor next to this text.

`start` and `done` from the last session work for one task at a time. When data flows, you need something better. A camera delivers a pixel now and then, a filter can take one in most cycles but not in all, and a memory is sometimes busy. Every block must be able to say "I have something" and "I can take something".

## Two wires and one rule

![Sender and receiver](images/link.svg)

*Fig. 1. `valid` goes along with the data. `ready` goes the other way.*

- The sender sets `valid` to 1 when `data` is good.
- The receiver sets `ready` to 1 when it can take something.
- **An item moves at every rising clock edge where both are 1.**

That is all. Both sides look at the same two wires at the same edge, so they always agree on whether the item has moved.

![valid and ready over seven edges](images/valid_ready.svg)

*Fig. 2. A waits for one cycle until the receiver is ready. A and B move at edges 3 and 4, directly one after the other. At edge 5 the receiver is ready, but there is nothing to take. C moves at edge 6.*

Two more rules keep designs out of trouble:

1. Once `valid` is 1, the sender keeps `valid` and `data` as they are until the item has moved. It must not change its mind.
2. The sender must not wait for `ready` before it sets `valid`. If the receiver also waits for `valid` before it sets `ready`, both wait forever.

You will meet the same agreement under other names. The AXI buses of ARM work this way on each of their channels.

## A register in between

The simplest block with two such interfaces is a register: data comes in on the left and goes out on the right one cycle later. When can it take something new? When it's empty, or when its item leaves at this same edge. In `labs/12_handshake/stage.sv` this is one line:

```systemverilog
assign in_ready = !out_valid || out_ready;   // empty, or getting empty at this edge

always_ff @(posedge clk or negedge rst_n)
  if (!rst_n)        out_valid <= 0;
  else if (in_ready) out_valid <= in_valid;

always_ff @(posedge clk)
  if (in_ready && in_valid) out_data <= in_data;
```

Learn this line by heart. You will write it in almost every block with a register at the output.

The file `deaf.sv` is what people write before they know about handshakes. It has the same register, but `in_ready` is always 1 and it never looks at `out_ready`.

The testbench connects a sender and a receiver to each of the designs. The sender sends 1, 2, 3 and so on, and the receiver checks that each number is the next one. At first nobody ever waits. Then both sides make random pauses. Run it:

```bash
scripts/sim.sh labs/12_handshake/stage.sv
```

```
nobody waits, 1000 cycles:   stage 1000 items, skid 1000, deaf 1000
random pauses, 4000 cycles:  stage 2515 items, skid 2631, deaf 2045
not the next number:         stage 0, skid 0, deaf 520
RESULT: PASS
```

(We'll come to `skid` in a minute. The numbers with random pauses can be a little different on your side.)

As long as nobody waits, the wrong design is as good as the right one. This is why such bugs survive the first tests. Always test a handshake with random pauses on both sides.

Look at how an item gets lost:

```bash
scripts/sim.sh labs/12_handshake/stage.sv gui
```

1. Click on the tab `Wave`.
2. Type `wave zoom range 10035ns 10165ns` into the `Transcript` and press Enter. This is where the pauses begin.
3. Find the item 1002 in the lower half, at `out_data` of `deaf`, and check `out_ready` at each rising edge.

![One lost item in ModelSim](images/stage_wave.png)

*Fig. 3. Top: `stage` holds its item while `out_ready` is 0. Bottom: `deaf` shows 1002 for a while, but there is no rising edge where `out_valid` and `out_ready` are both 1.*

## The long way back

`stage` has a weakness that no simulation shows. Its `in_ready` depends on `out_ready` in the same cycle. Put 16 of these registers in a row, and the last `out_ready` has to travel through 16 pieces of logic to reach the first sender, all within one cycle. The data has a register at every step, but `ready` has none.

`skid.sv` solves this. Its `in_ready` comes from a flip-flop, so it can say "stop" only one cycle late. In that one cycle another item may arrive. It needs a second place for it.

![Two places](images/two_places.svg)

*Fig. 4. Most of the time, data goes straight through to `out_data`. When the receiver stops, one more item is caught in `extra`.*

```systemverilog
assign in_ready = !extra_valid;
```

The name comes from a car that skids a little after you brake. Read the rest of the file with Fig. 4 next to it. There are three cases: the output is free, the output is stuck and something arrives, and the output is stuck and nothing arrives.

Guess how large and how fast a chain of 16 is with each type, compared with a single one. Then synthesize the chains with 1, 4 and 16 registers:

```bash
scripts/synth.sh labs/12_handshake/chain_stage.sv labs/12_handshake/chain_skid.sv N=1 N=4 N=16 10
```

```
design             param    limit ns   area um2   delay ns   cells    FFs
chain_stage        N=1            10        275       2.37      21      9
chain_stage        N=4            10       1101       3.51      84     36
chain_stage        N=16           10       4404       8.06     336    144
chain_skid         N=1            10        589       3.09      49     18
chain_skid         N=4            10       2369       3.12     199     72
chain_skid         N=16           10       9485       3.12     799    288
```

The chain with `stage` gets slower with every register you add. With `skid` the delay stays at 3.1 ns, for a bit more than twice the area. You can see the reason in the report of the slowest path. Print it:

```bash
cat work/synth/chain_stage_N16_10/timing.rpt
```

The path starts at the last register, `link[15]`, goes through one gate after the other, and ends at `link[0]`, the first one.

In practice you mix them: `stage` in most places, and a `skid` every few blocks or where the path is too long. That's a decision you make after you have seen the timing report.

## Exercises

### Exercise 1: read the waves (on paper)

These are the values at eight rising edges:

| edge | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 |
|---|---|---|---|---|---|---|---|---|
| `valid` | 0 | 1 | 1 | 1 | 0 | 1 | 1 | 0 |
| `ready` | 1 | 0 | 0 | 1 | 1 | 1 | 0 | 1 |
| `data` | - | A | A | A | - | B | C | - |

1. At which edges does an item move, and which one?
2. The sender breaks a rule. Where?
3. A colleague writes a sender with the line `assign valid = have_data && ready;`. With which receivers does it work, and with which does it hang?

<details>
<summary>Solution</summary>

1. A moves at edge 4 and B at edge 6. At edges 1, 5 and 8 the receiver is ready, but there is nothing.
2. C is offered at edge 7 and isn't taken, because `ready` is 0. At edge 8 `valid` is 0 again. The sender took it back.
3. It works with receivers that set `ready` whenever they have room, like `stage`, `skid` and `pack` below. A receiver that waits for `valid` first (`assign ready = valid && ...`) never gets it. Both wires also depend on each other without a register, which is a combinational loop.

</details>

### Exercise 2: two senders, one receiver

**What to build.** A block that adds numbers from two senders. It needs one from each side for a result, and the two sides don't come at the same time.

![The interfaces of join2](images/join.svg)

*Fig. 5. Three handshakes. There is no clock, because the block has no registers.*

**Rules.**

- `out_valid` is 1 when both senders have something.
- An item moves on all three sides at the same edge, or on none of them. If only `a` is there, `a` has to wait.
- The three lines marked with TODO are the only ones to change.

**Before you write**, fill in this table. The test tries all eight cases.

| `a_valid` | `b_valid` | `out_ready` | `out_valid` | does `a` move? | does `b` move? |
|---|---|---|---|---|---|
| 1 | 0 | 1 | | | |
| 1 | 1 | 0 | | | |
| 1 | 1 | 1 | | | |

**File:** `labs/12_handshake/ex/join2.sv`

**Run:**

```bash
scripts/sim.sh labs/12_handshake/ex/join2.sv
```

If something is wrong, the test tells you the case and whether an item is lost or stuck.

**Done when** the last line is `RESULT: PASS`.

<details>
<summary>Hint</summary>

`a` moves when `a_valid` and `a_ready` are both 1. It may move only if the receiver is ready and `b` moves too. So what does `a_ready` have to look at?

</details>

<details>
<summary>Solution</summary>

```systemverilog
// labs/12_handshake/ex/join2.sv
module join2 (
  input  logic       a_valid,
  output logic       a_ready,
  input  logic [7:0] a_data,
  input  logic       b_valid,
  output logic       b_ready,
  input  logic [7:0] b_data,
  output logic       out_valid,
  input  logic       out_ready,
  output logic [8:0] out_data
);
  assign out_data  = a_data + b_data;
  assign out_valid = a_valid && b_valid;
  assign a_ready   = out_ready && b_valid;    // a may go only if b goes too
  assign b_ready   = out_ready && a_valid;
endmodule
```

Here `a_ready` depends on `b_valid`. That's allowed: a receiver may wait for `valid`. Only a sender may not wait for `ready`.

</details>

### Exercise 3: four bytes make a word

**What to build.** Bytes come in on one side, and words of 32 bits go out on the other. You need this whenever a narrow input, such as a serial port, feeds a wide memory.

| bytes that go in | word that comes out |
|---|---|
| 11, 22, 33, 44 (hex) | 44332211 |

**Rules.**

- The first byte goes to `out_data[7:0]`, the fourth to `out_data[31:24]`.
- Both sides use `valid` and `ready`.
- `out_valid` and `out_data` must not change while `out_valid` is 1 and `out_ready` is 0.
- If nobody waits, a byte goes in at every clock edge. There must be no pause between two words.

**File:** `labs/12_handshake/ex/pack.sv`

**Run:**

```bash
scripts/sim.sh labs/12_handshake/ex/pack.sv
```

The test first runs at full speed, then with random pauses on both sides.

**Done when** the last line is `RESULT: PASS`.

<details>
<summary>Hint 1</summary>

You need a register with 32 bits, a counter from 0 to 3, and `out_valid`. When you shift each new byte in at the top, as in session 7, the first byte ends up at the bottom.

</details>

<details>
<summary>Hint 2</summary>

A finished word sits in the same register where the next bytes should go. So while it waits, no byte may come in. When it leaves at an edge, a new byte can come in at the same edge. You already know the line for this from `stage.sv`.

</details>

<details>
<summary>Solution</summary>

```systemverilog
// labs/12_handshake/ex/pack.sv
module pack (
  input  logic        clk, rst_n,
  input  logic        in_valid,
  output logic        in_ready,
  input  logic [7:0]  in_data,
  output logic        out_valid,
  input  logic        out_ready,
  output logic [31:0] out_data
);
  logic [1:0] count;                            // bytes of the current word that we have

  assign in_ready = !out_valid || out_ready;    // the same line as in stage.sv

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      count     <= 0;
      out_valid <= 0;
    end else if (in_ready) begin
      out_valid <= in_valid && (count == 3);    // the fourth byte completes the word
      if (in_valid) count <= count + 1;         // 3 + 1 is 0 again
    end

  always_ff @(posedge clk)
    if (in_ready && in_valid) out_data <= {in_data, out_data[31:8]};
endmodule
```

If the test says that it's too slow at full speed, your `in_ready` is probably `!out_valid`. Then you lose a cycle after every word.

</details>

Next: [session 13, FIFOs](03_fifo.md)
