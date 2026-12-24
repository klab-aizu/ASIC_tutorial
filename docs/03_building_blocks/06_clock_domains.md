# Session 16: clock domains

After this session you know what happens when a signal comes from another clock, and you have three safe ways to bring it over: a single bit, a word, and a stream of data.

> **Before you start:** open a terminal and type `cd ~/WORKSPACE/rtl_design`, then `source scripts/setup/env.sh`. Type all commands of this session there. The files are in `labs/16_clock_domains/`. Open them in an editor next to this text.

So far, there was one clock, and every signal changed right after its edge. Real chips have several. The camera brings its own clock, the USB port has another one, and the processor runs as fast as it can. All flip-flops that share a clock form a clock domain. This session is about the wires between two domains, where many bugs come from that no ordinary simulation shows.

## A flip-flop that can't decide

In session 6 you learned that the input of a flip-flop must be stable around the clock edge. With one clock, the synthesis tool makes sure of it. When a signal comes from another clock, nobody can. Sooner or later it changes exactly at the edge.

![A flip-flop samples a changing signal](images/metastable.svg)

*Fig. 1. The input changes just when the clock rises. The output can stay between 0 and 1 for some time, and then it falls to one side. Nobody can predict which one, or how long it takes.*

This is called metastability. The danger isn't that you get the old or the new value, both would be fine. The danger is that two gates behind the flip-flop read the undecided voltage differently. Then a state machine can jump to a state that doesn't exist.

You can't prevent it, but you can wait. Undecided outputs get rarer very quickly with time. The solution is a second flip-flop, which gives the first one a whole clock cycle to decide:

![Two flip-flops in a row](images/two_flops.svg)

*Fig. 2. The synchronizer. Only the second flip-flop looks at the undecided output, one cycle later.*

`labs/16_clock_domains/sync2.sv` is short:

```systemverilog
always_ff @(posedge clk or negedge rst_n)
  if (!rst_n) {out, first} <= 0;
  else        {out, first} <= {first, in};
```

How good is it? The average time between two failures is

e<sup>t / τ</sup> / (T × f<sub>clock</sub> × f<sub>data</sub>)

where t is the time that the flip-flop has for its decision, and τ and T are properties of the flip-flop. They come from the factory. As an example, take τ = T = 0.1 ns, a clock with 100 MHz, and a signal that changes 10 million times per second:

| time to decide | one failure in |
|---|---|
| 1 ns | 0.2 seconds |
| 3 ns | 3 years |
| 9 ns, nearly a whole cycle | 10<sup>26</sup> years |

With a single flip-flop and logic behind it, there may be only 1 ns left. With the second flip-flop you get nearly the whole cycle. For very fast clocks people use three.

Three rules for the synchronizer:

1. `in` must come directly from a flip-flop of the other domain. Logic can flicker for a moment before it settles, and the synchronizer might catch just that.
2. Nothing may use `first`, only `out`.
3. Synchronize each signal in one place only. Two synchronizers for the same wire can differ by one cycle.

## Why you can't do this with a number

If one bit is safe with two flip-flops, a counter with 4 bits should be safe with eight. It isn't. The bits of a number travel on different wires and don't arrive at exactly the same moment.

![The bits of a counter change one after the other](images/skewed_bits.svg)

*Fig. 3. The counter goes from 13 (1101) to 14 (1110). Two bits change. If the other clock samples between them, it reads 12, a value the counter never had.*

Now imagine that this number is the write pointer of a FIFO. The reading side would see items that don't exist.

The trick is a different way to count, in which only one bit changes from each number to the next. It's called Gray code. If you sample in the middle of a change, you get the old number or the new one. In code it's one line, `gray = bin ^ (bin >> 1)`.

The testbench `tb_gray_count.sv` runs a counter with one clock and reads it with another one. Its wires have delays between 0.1 and 0.8 ns. It counts how often the number makes a wrong jump. Run it:

```bash
scripts/sim.sh labs/16_clock_domains/gray_count.sv
```

```
 0   binary 0000   Gray 0000
 1   binary 0001   Gray 0001
 2   binary 0010   Gray 0011
 3   binary 0011   Gray 0010
 4   binary 0100   Gray 0110
 5   binary 0101   Gray 0111
 6   binary 0110   Gray 0101
 7   binary 0111   Gray 0100
 8   binary 1000   Gray 1100
625.3 ns: binary counter read as 13, then 12
632.7 ns: binary counter read as 12, then 14
825.1 ns: binary counter read as 1, then 0
20000 samples: 1000 wrong jumps in binary, 0 in Gray code
RESULT: PASS
```

Compare neighbours in the right column: there is always exactly one bit that changes, also from 7 to 8.

We had to put the delays into the testbench by hand to see this. In a normal RTL simulation all bits change at the same instant, and the binary counter looks perfect. That's why companies use special tools that search the code for signals between clocks, and why you mark every crossing in your diagrams.

## A FIFO between two clocks

For a stream of data, take the FIFO from session 13 and give each side its own clock. The data itself doesn't need a synchronizer: it's written into the memory and stays there. Only the two pointers have to cross, and they do it in Gray code.

![The FIFO with two clocks](images/async_fifo.svg)

*Fig. 4. The dashed line is the border between the clocks. Each side compares its own pointer with a copy of the other one that is two cycles old.*

Open `async_fifo.sv` and find the three parts: the write side, the read side, and the crossing. In the crossing, one synchronizer for every bit of each pointer is enough:

```systemverilog
for (genvar i = 0; i <= A; i++) begin : pointer
  sync2 to_w (.clk(wclk), .rst_n(wrst_n), .in(rgray[i]), .out(rgray_w[i]));
  sync2 to_r (.clk(rclk), .rst_n(rrst_n), .in(wgray[i]), .out(wgray_r[i]));
end
```

The copies are old. Is this a problem? The write side sees a read pointer from the past, so it may think that the FIFO is full although an item has just left. Then it waits for two cycles too long. It never thinks that there is room when there isn't. The read side is in the same position with "empty". Both errors are on the safe side.

The comparison for "full" looks a little different from session 13. In Gray code, "gone around once more" means that the top two bits are different and the rest is equal.

Look at it in ModelSim:

```bash
scripts/sim.sh labs/16_clock_domains/async_fifo.sv gui
```

1. Click on the tab `Wave`.
2. Type `wave zoom range 30ns 170ns` into the `Transcript` and press Enter.
3. Find a change of `wgray` and look for the same value in `wgray_r`, the copy on the read side. Count the rising edges of `rclk` in between.

![The pointer crosses to the other clock](images/async_fifo_wave.png)

*Fig. 5. `out_valid` goes to 1 only after the new pointer has gone through the synchronizer.*

Close the window and run the whole test. It has one part with a fast reader and one with a slow reader:

```bash
scripts/sim.sh labs/16_clock_domains/async_fifo.sv
```

```
write clock 100 MHz, read clock 152 MHz: 7503 items, 0 errors
write clock 100 MHz, read clock  43 MHz: 10684 items, 0 errors
RESULT: PASS
```

(The second number contains the items of the first part.)

What does the second clock cost? Synthesize the FIFO with one clock and the one with two:

```bash
scripts/synth.sh labs/13_fifo/fifo.sv labs/16_clock_domains/async_fifo.sv 10
```

```
design             param    limit ns   area um2   delay ns   cells    FFs
fifo               -              10       2659       4.11     232     72
async_fifo         -              10       3289       4.09     268     94
```

22 more flip-flops and 24% more area, for the Gray code and the synchronizers. Our script tells Genus that the two clocks have nothing to do with each other, so it doesn't measure the paths between them. You'll write such constraints yourself in part G.

## Exercises

### Exercise 1: safe or not? (on paper)

A colleague shows you five crossings from clock a to clock b. Which ones are safe? What would you change in the others?

1. The output of an 8-bit binary counter goes through eight `sync2`.
2. A push button goes through one `sync2`.
3. `a_full && a_enable`, made by a gate in domain a, goes through one `sync2`.
4. A 32-bit word sits in a register of domain a and doesn't change. One bit, `ready_to_read`, goes through `sync2`. When domain b sees the bit, it reads the word directly, without any synchronizers.
5. The bit `go` goes through one `sync2` to a state machine, and through another `sync2` to a counter. Both have to start in the same cycle.

<details>
<summary>Solution</summary>

1. Not safe. Several bits can change at once. Use Gray code or exercise 3.
2. Safe. (It still bounces, see session 7.)
3. Not safe. The gate can flicker while its inputs change. Put a flip-flop with clock a behind the gate, and synchronize its output.
4. Safe, as long as domain a really doesn't touch the word until b has read it. The word has been stable for a long time when b looks at it. You'll build this in exercise 3.
5. Not safe. One of them can see `go` a cycle earlier than the other. Use one `sync2` and connect both to its output.

</details>

### Exercise 2: a short pulse

**What to build.** A fast domain sends a pulse that is one cycle of `clk_a` long. The slow domain b has to see it. The starter file uses only a `sync2`, and it misses most of the pulses, because they are over before the next edge of `clk_b`. Run it as it is to see this.

![A pulse becomes a change](images/toggle.svg)

*Fig. 6. The idea: a level that turns around with every pulse stays long enough for the slow clock. On the other side, look for a change.*

**Rules.**

- For each pulse at `in`, `out` is 1 for exactly one cycle of `clk_b`.
- Two pulses are at least 4 cycles of `clk_b` apart.
- Nothing except the output of a flip-flop goes into `sync2`.

**File:** `labs/16_clock_domains/ex/pulse_cross.sv`

**Run:**

```bash
scripts/sim.sh labs/16_clock_domains/ex/pulse_cross.sv
```

The test sends 500 pulses with 250 MHz to a clock with 68 MHz.

**Done when** it prints `500 pulses sent, 500 cycles with out = 1` and the last line is `RESULT: PASS`.

<details>
<summary>Hint</summary>

Domain a: one flip-flop that changes its value when `in` is 1. Domain b: the synchronizer, one more flip-flop that remembers the old value, and an XOR. "Something has changed" is the pattern from the exercises of session 6.

</details>

<details>
<summary>Solution</summary>

```systemverilog
// labs/16_clock_domains/ex/pulse_cross.sv
// needs: sync2.sv
module pulse_cross (
  input  logic clk_a, rst_a_n,
  input  logic in,
  input  logic clk_b, rst_b_n,
  output logic out
);
  logic level;                           // changes once for every pulse
  logic level_b, old;

  always_ff @(posedge clk_a or negedge rst_a_n)
    if (!rst_a_n) level <= 0;
    else if (in)  level <= ~level;

  sync2 s (.clk(clk_b), .rst_n(rst_b_n), .in(level), .out(level_b));

  always_ff @(posedge clk_b or negedge rst_b_n)
    if (!rst_b_n) old <= 0;
    else          old <= level_b;

  assign out = level_b ^ old;            // a change in either direction
endmodule
```

</details>

### Exercise 3: a word without a FIFO

**What to build.** Now and then, a word of 16 bits has to go from domain a to domain b, for example a setting. A FIFO would be too much. Do it with a handshake that crosses the border in both directions:

1. Domain a puts the word into a register and changes the bit `req`.
2. Domain b sees the change after its synchronizer. Now the word has been stable for a while, so b can copy it directly.
3. Domain b changes the bit `ack` as an answer.
4. Domain a sees the answer after its own synchronizer and is ready for the next word.

**Rules.**

- Side a has `in_valid` and `in_ready` as in session 12.
- Side b sets `out_valid` to 1 for one cycle for each word, together with `out_data`.
- Only single bits go through `sync2`.
- It must work for a faster and for a slower `clk_b`.

**Before you write**, draw both domains with all registers and the border between them, as in Fig. 6. Write the name of the clock next to each register.

**File:** `labs/16_clock_domains/ex/word_cross.sv`

**Run:**

```bash
scripts/sim.sh labs/16_clock_domains/ex/word_cross.sv
```

**Done when** the last line is `RESULT: PASS`.

<details>
<summary>Hint 1</summary>

You need two copies of `sync2`: one with `clk_b` for `req`, and one with `clk_a` for `ack`. `req` changes once for every word, like the level in exercise 2. `ack` simply follows it on the other side.

</details>

<details>
<summary>Hint 2</summary>

Side a is ready when `req` and the synchronized `ack` are equal: the last word has arrived. Side b has a new word when the synchronized `req` and its own `ack` are different.

</details>

<details>
<summary>Solution</summary>

```systemverilog
// labs/16_clock_domains/ex/word_cross.sv
// needs: sync2.sv
module word_cross (
  input  logic        clk_a, rst_a_n,
  input  logic        in_valid,
  output logic        in_ready,
  input  logic [15:0] in_data,
  input  logic        clk_b, rst_b_n,
  output logic        out_valid,
  output logic [15:0] out_data
);
  logic [15:0] hold;                     // the word waits here and doesn't move
  logic req,   ack_a;                    // req changes: there is a new word
  logic req_b, ack;                      // ack follows req: side b has it

  assign in_ready = (req == ack_a);      // both equal: the last word has arrived

  always_ff @(posedge clk_a or negedge rst_a_n)
    if (!rst_a_n)                  req <= 0;
    else if (in_valid && in_ready) req <= ~req;

  always_ff @(posedge clk_a)
    if (in_valid && in_ready) hold <= in_data;

  sync2 to_b (.clk(clk_b), .rst_n(rst_b_n), .in(req), .out(req_b));
  sync2 to_a (.clk(clk_a), .rst_n(rst_a_n), .in(ack), .out(ack_a));

  always_ff @(posedge clk_b or negedge rst_b_n)
    if (!rst_b_n) begin
      ack       <= 0;
      out_valid <= 0;
    end else begin
      ack       <= req_b;
      out_valid <= (req_b != ack);       // a change: take the word
    end

  always_ff @(posedge clk_b)
    if (req_b != ack) out_data <= hold;
endmodule
```

Every word takes a trip in both directions, so it's slow: in our test, about one word in four cycles of `clk_a` when `clk_b` is faster, and one in eleven when it's slower. The FIFO moves up to one word per cycle. In return, this block has 1137 square microns, a third of the FIFO, although the words are twice as wide.

</details>

## Design review: part C

1. Somebody proposes a block with `start` and `done` for a stream of video data. What do you ask? (11, 12)
2. A design works in every test, and in the lab it loses about one item per hour. Which two places do you look at first? (12, 13, 16)
3. Your colleague wants a FIFO with 1000 places, because the receiver is sometimes slow. What do you want to know? (13, 14)
4. A block reads from a memory, and every result is off by one position. What do you suspect? (14)
5. The timing report shows a path of 20 gates that goes backwards through the whole pipeline. What is it, and what can you do? (12)

<details>
<summary>What we would answer</summary>

1. How long the block takes, and whether a new item can arrive before `done`. With `start` and `done`, the next item has to wait until the last one is finished. For a stream, valid and ready on both sides fit better.
2. The handshakes: does something change while `valid` is 1 and `ready` is 0, or is a full FIFO written? And all signals between two clocks. Both show up only with rare combinations in time.
3. The average speed of both sides, the length of the longest burst, and the length of the pause after it. If the receiver is too slow on average, 1000 places don't help. If they are needed, use an SRAM and not flip-flops.
4. The data comes one cycle after the address, and some control bit or counter that belongs to it doesn't have this delay.
5. The `ready` signal. It goes from the last block to the first one without a register. Put a `skid` somewhere in the middle.

</details>

Next: [session 17, throughput, latency, area and power](../04_trade_offs/01_trade_offs.md), the first one of part D
