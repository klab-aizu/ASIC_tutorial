# Session 7: counters and shift registers

After this session you can make a circuit wait, count, blink and collect bits, and you know why slow things in a chip don't get a slow clock.

> **Before you start:** open a terminal and type `cd ~/WORKSPACE/rtl_design`, then `source scripts/setup/env.sh`. Type all commands of this session there. The files are in `labs/07_counters/`. Open them in an editor next to this text.

A register that feeds itself through some logic is the pattern behind most of digital design. The simplest logic you can put there is `+ 1`.

## A counter that wraps

`labs/07_counters/counter.sv` counts from 0 to N - 1 and starts again:

```systemverilog
module counter #(parameter N = 10) (
  input  logic                 clk, rst_n,
  input  logic                 en,
  output logic [$clog2(N)-1:0] count,
  output logic                 last      // 1 during the last count, together with en
);
  assign last = en && (count == N - 1);

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n)    count <= 0;
    else if (last) count <= 0;
    else if (en)   count <= count + 1;
endmodule
```

![A counter: register, adder, comparator, multiplexer](images/counter_loop.svg)

*Fig. 1. The counter without its enable. In every cycle the register gets either its own value plus 1, or 0.*

`$clog2(N)` is the number of bits you need for N different values: 4 for N = 10, 6 for N = 60. The tool computes it, so you can change `N` and everything fits.

Check the end of the range twice, always. A counter that goes from 0 to N - 1 has N states. If you compare with `N` by mistake, you get N + 1, and everything downstream is a little too slow.

If N is a power of two, you can leave out the comparison. A 3-bit register that contains 7 becomes 0 by itself when you add 1.

## One second from 50 MHz

Say the clock has 50 MHz and you want to count seconds. You need something that happens once in 50 million cycles. Beginners like to build a slow clock for this:

```systemverilog
always_ff @(posedge slow_clk) ...      // please don't
```

It works in the simulator. On a chip, the slow clock comes out of a flip-flop, passes some gates, and arrives at its registers later than the main clock does at the others. Now you have two clocks that don't agree on when an edge is, and every signal between them can arrive at the wrong moment.

Use one clock for everything, and an enable that is 1 for a single cycle now and then. That's what `last` is for:

![Three counters in a chain, all with the same clock](images/tick_chain.svg)

*Fig. 2. A clock with minutes and seconds. Each counter tells the next one when to move. All flip-flops are connected to the same clock.*

```systemverilog
counter #(FAST) prescale (.clk, .rst_n, .en(1'b1),   .count(unused),  .last(tick));
counter #(60)   sec      (.clk, .rst_n, .en(tick),   .count(seconds), .last(minute));
counter #(60)   min      (.clk, .rst_n, .en(minute), .count(minutes), .last(hour));
```

This is also how you use a module inside another one. `counter` is the type, `sec` the name of this copy, and `#(60)` sets its parameter. `.count(seconds)` connects its pin `count` to the wire `seconds`, and `.clk` alone means that the pin and the wire have the same name.

![The tick is one cycle long](images/tick_wave.svg)

*Fig. 3. `tick` is 1 in the last cycle of each second. At the edge that ends this cycle, `seconds` moves.*

Run the clock:

```bash
scripts/sim.sh labs/07_counters/clock_display.sv
```

```
after    1 s:  0 min 1 s
after    2 s:  0 min 2 s
after   59 s:  0 min 59 s
after   60 s:  1 min 0 s
after   61 s:  1 min 1 s
after 3599 s:  59 min 59 s
after 3600 s:  0 min 0 s
...
RESULT: PASS
```

The testbench sets `FAST` to 5, so a second takes five cycles. With the real 50 million, one simulated hour would keep your computer busy for days. Always make such numbers a parameter.

## Collecting bits

Many chips talk over a single wire, one bit after another. To get a byte back, push each new bit into a shift register:

```systemverilog
always_ff @(posedge clk or negedge rst_n)
  if (!rst_n)  data <= 0;
  else if (en) data <= {data[6:0], bit_in};
```

![A shift register](images/shift_in.svg)

*Fig. 4. With every enabled edge all bits move one place, and the new one comes in at the end.*

The curly brackets put bits side by side: the lower seven bits of `data`, then the new bit. The old `data[7]` falls out. After eight bits, the first one has arrived at the top. A counter for eight tells you when the byte is complete. The whole circuit is in `ser2par.sv`. Run it. The testbench sends some bytes bit by bit and compares what comes out:

```bash
scripts/sim.sh labs/07_counters/ser2par.sv
```

```
sent 11111001, got 11111001, valid 1
sent 01011100, got 01011100, valid 1
RESULT: PASS
```

(Your bytes may be different ones, they are random.) To see the bits move, add `gui` to the command, click on the tab `Wave`, and look at `data`.

Going the other way, from a byte to single bits, works with the same register: load all eight bits at once, then shift them out. You will build that in the next session.

## Taking turns: two ways

Sometimes you want N signals that take turns, for example to select one of N units after the other. A counter with a decoder does it, and so does a ring of N flip-flops in which a single 1 goes around:

```systemverilog
step <= {step[N-2:0], step[N-1]};      // steps_ring.sv
```

The ring has more flip-flops and almost no logic. Guess: which one is smaller for N = 4, and which for N = 64? Which one is faster? Write down your guess, and then synthesize both files with three values of `N`:

```bash
scripts/synth.sh labs/07_counters/steps_binary.sv labs/07_counters/steps_ring.sv N=4 N=16 N=64 10
```

```
design             param    limit ns   area um2   delay ns   cells    FFs
steps_binary       N=4            10         95       1.56       9      2
steps_binary       N=16           10        274       2.01      37      4
steps_binary       N=64           10        578       2.25     105      6
steps_ring         N=4            10        140       1.61       9      4
steps_ring         N=16           10        546       1.61      33     16
steps_ring         N=64           10       2167       2.89     129     64
```

The counter wins on area every time, and by a factor of almost four at N = 64. The delays are close, because 10 ns gave Genus no reason to hurry. (At N = 64 the ring is even slower here: its enable signal has to reach 64 flip-flops.) The ring has one advantage that this table doesn't show. Its outputs come directly from flip-flops, so they are clean and early in the cycle. The outputs of a decoder can flicker while the counter changes.

With numbers like these you can answer the question "why not one flip-flop per step?" in a review. The same choice comes back with state machines.

## Exercises

### Exercise 1: how wide is the counter (on paper)

The clock has 100 MHz, so one cycle takes 10 ns. A pocket calculator is enough.

1. A counter has to count the cycles of one millisecond. How many cycles are that, and how many bits does it need?
2. The same for one hour.
3. A chip has a counter with 32 bits that counts clock cycles. After what time does it start again from 0?

<details>
<summary>Solution</summary>

1. 100000 cycles. 2<sup>16</sup> = 65536 is too small, 2<sup>17</sup> = 131072 is enough, so 17 bits.
2. 3.6 × 10<sup>11</sup> cycles, 39 bits.
3. After 2<sup>32</sup> × 10 ns = 43 seconds. This is a real bug in real products: it works in every short test and fails on the customer's desk.

</details>

### Exercise 2: dim a lamp

**What to build.** You can't give a lamp half the voltage with a digital output, but you can switch it on and off so fast that the eye sees only the average. The time is divided into periods of 256 clock cycles. In each period, the output `out` is 1 for `duty` cycles and 0 for the rest.

![The output is 1 while the counter is below duty](images/pwm_wave.svg)

*Fig. 5. Two brightness settings. With `duty` = 64 the lamp is on for a quarter of the time.*

- The first period starts right after the reset.
- `duty = 0` means always off.
- `duty = 255` means on for 255 of the 256 cycles.

**File:** `labs/07_counters/ex/pwm.sv`

**Run:**

```bash
scripts/sim.sh labs/07_counters/ex/pwm.sv
```

The test tries 12 values of `duty` and counts in how many cycles `out` is 1.

**Done when** the last line is `RESULT: PASS`.

<details>
<summary>Hint</summary>

You need a counter with 8 bits that runs all the time, and one comparison. Fig. 5 shows both.

</details>

<details>
<summary>Solution</summary>

```systemverilog
// labs/07_counters/ex/pwm.sv
module pwm (
  input  logic       clk, rst_n,
  input  logic [7:0] duty,
  output logic       out
);
  logic [7:0] count;

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) count <= 0;
    else        count <= count + 1;      // 255 + 1 is 0 again

  assign out = count < duty;
endmodule
```

If you wrote `<=` instead of `<`, the lamp glows at `duty = 0`.

</details>

### Exercise 3: a button that bounces

**What to build.** When somebody presses a button, the metal contact bounces, and the signal goes up and down for some milliseconds before it stays. A machine that counts would see ten presses. Your circuit waits: `clean` takes the new value of `button` only when `button` has had it at `N` clock edges in a row. If `button` goes back earlier, you start counting again from 0. After the reset, `clean` is 0.

With `N` = 4, for example:

| clock edge | 1 | 2 | 3 | 4 | 5 | 6 | 7 |
|---|---|---|---|---|---|---|---|
| `button` at the edge | 1 | 1 | 0 | 1 | 1 | 1 | 1 |
| `clean` after the edge | 0 | 0 | 0 | 0 | 0 | 0 | 1 |

In session 6 you solved this for N = 3 by remembering all samples. For a real button, N is about 100000. Why is that a bad way here? What else can you remember?

**File:** `labs/07_counters/ex/debounce.sv`. `N` is a parameter, and the test uses 20.

**Run:**

```bash
scripts/sim.sh labs/07_counters/ex/debounce.sv
```

**Done when** the last line is `RESULT: PASS`.

<details>
<summary>Hint</summary>

Count for how many edges `button` has been different from `clean`. There are three cases, in this order:

1. `button` is equal to `clean`: set the counter to 0.
2. It's different, and the counter has reached its last value: `clean` takes the new value, and the counter goes to 0.
3. It's different, but not for long enough: count one up.

If the test complains about one cycle too many or too few, look at the last value of the counter. Is it `N` or `N - 1`?

</details>

<details>
<summary>Solution</summary>

A shift register would need 100000 flip-flops. You don't have to remember the samples, only for how long the button has been different. A counter does this with 17 bits.

```systemverilog
// labs/07_counters/ex/debounce.sv
module debounce #(parameter N = 20) (
  input  logic clk, rst_n,
  input  logic button,
  output logic clean
);
  logic [$clog2(N)-1:0] count;     // for how long button has been different

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      count <= 0;
      clean <= 0;
    end else if (button == clean) begin
      count <= 0;
    end else if (count == N - 1) begin
      count <= 0;
      clean <= button;
    end else begin
      count <= count + 1;
    end
endmodule
```

Writing down the cases before the code is most of the work.

</details>

Next: [session 8, state machines](03_state_machines.md)
