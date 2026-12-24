# Session 17: throughput, latency, area and power

After this session you can describe a design with four numbers, measure all of them, and use them to choose between two designs.

> **Before you start:** open a terminal and type `cd ~/WORKSPACE/rtl_design`, then `source scripts/setup/env.sh`. Type all commands of this session there. The files are in `labs/17_tradeoffs/`. Open them in an editor next to this text.

"Is this design good?" is a question without an answer. Good for a watch that has to run for a year on one battery is something else than good for a radar. So far you compared area and delay. Two more numbers are missing: how much work the circuit does per second, and how much energy this costs.

## Two designs for one formula

Both designs of this session calculate y = ax² + bx + c. The formula can be written as (a·x + b)·x + c, which needs two multiplications and two additions.

![Two multipliers in a row, or one that is used twice](images/poly_datapaths.svg)

*Fig. 1. `poly_fast` has everything twice. `poly_shared` has one multiplier and one adder, and sends the first result back for the second step.*

Open `poly_fast.sv` and `poly_shared.sv` and find the multiplications. In `poly_shared.sv`, two flip-flops, `first` and `second`, say which step is running.

Run the testbench. It sends 1000 numbers to both, as fast as each one can take them:

```bash
scripts/sim.sh labs/17_tradeoffs/tb_poly.sv
```

```
poly_fast:   first result after 2 cycles, 1000 results in 1001 cycles
poly_shared: first result after 3 cycles, 1000 results in 2001 cycles
RESULT: PASS
```

These are two different properties:

- **Latency** is the time from an input to its result: 2 cycles and 3 cycles.
- **Throughput** is the number of results per time: one per cycle, and one in two cycles.

![Both designs over six cycles](images/latency_throughput.svg)

*Fig. 2. Light: the input is stored. Dark: the calculation. In `poly_shared` the next input can come in during the second step of the last one.*

They don't depend on each other. A ship with containers from Asia to Europe has a terrible latency and an excellent throughput. For a video filter only the throughput counts, because nobody notices that the picture comes 1 ms later. For the brakes of a car it's the latency.

## Cycles are not seconds

A design with half the results per cycle isn't always half as fast. Its logic between two registers is shorter, so its clock may be faster. Synthesize both for 10 ns:

```bash
scripts/synth.sh labs/17_tradeoffs/poly_fast.sv labs/17_tradeoffs/poly_shared.sv 10
```

```
design             param    limit ns   area um2   delay ns   cells    FFs
poly_fast          -              10       8178       9.99     915     58
poly_shared        -              10       5249       9.99     540     59
```

Both reach 10 ns, so with this clock:

| | `poly_fast` | `poly_shared` |
|---|---|---|
| results per second | 100 million | 50 million |
| latency | 20 ns | 30 ns |
| area | 8178 | 5249 |
| area for each million results per second | 82 | 105 |

The last line is a price per work, like the price per kilogram in a shop. The small design is cheaper to buy, but the large one is cheaper per result. If you need 100 million results per second, one `poly_fast` is better than two `poly_shared`. If 40 million are enough, take `poly_shared` and save a third of the area. Speed that nobody uses is wasted area.

So the first question to your customer is always: how many results per second do you need?

## Look closer with PrimeTime

Genus tells you the longest delay because it needs it for its own work. In a company, somebody checks the finished netlist again with a separate tool, whose only job is timing and power. Usually it's PrimeTime from Synopsys. No chip goes to the factory before it's happy.

If you haven't set it up yet, add the three lines for PrimeTime from `scripts/setup/site.example.sh` to your `site.sh`, and load the settings again with `source scripts/setup/env.sh`. Without PrimeTime, read on and use the numbers in this guide.

Open the netlist of `poly_shared` in PrimeTime:

```bash
scripts/timing.sh labs/17_tradeoffs/poly_shared.sv 10
```

The script loads the gates, the cell library and the clock, and then you see the prompt `pt_shell>`. (The first time, it also converts the cell library, which takes some seconds.) Type the first command and press Enter:

```
report_timing
```

PrimeTime prints the slowest path of the design, gate by gate. Read it from top to bottom. This is the end of it, a little shortened:

```
  Point                                                   Incr       Path
  ...
  g394__4319/X (sky130_fd_sc_hd__a22o_1)                  0.33       9.71 f
  y_reg[22]/D (sky130_fd_sc_hd__dfxtp_1)                  0.00       9.71 f
  data arrival time                                                  9.71

  clock clk (rise edge)                                  10.00      10.00
  library setup time                                     -0.29       9.71
  data required time                                                 9.71
  ------------------------------------------------------------------------------
  slack (MET)                                                        0.00
```

- `Incr` is the delay of one gate, and `Path` is the sum up to this point.
- The signal arrives at 9.71 ns. The flip-flop wants it 0.29 ns before the clock edge (its setup time from session 6), so the last allowed moment is also 9.71 ns.
- `slack` is the difference. 0 or more is good and is marked with `MET`. A negative slack says `VIOLATED`, and then the chip doesn't work with this clock.

Now ask for the fastest path:

```
report_timing -delay_type min
```

A signal that comes too early is a problem too: it could reach the next flip-flop at the same edge and overwrite the old value there. This is the hold check. Here the fastest signal needs 0.63 ns, and nothing is wrong.

Leave PrimeTime:

```
exit
```

## Where the power goes

A wire in a chip is a small container for charge. When it goes from 0 to 1, charge flows in from the supply. When it goes back to 0, the charge flows to ground.

![A gate fills the wire behind it](images/charge.svg)

*Fig. 3. Every change costs energy. A wire that keeps its value costs almost nothing.*

So the power depends on how often the wires change, and this depends on the data. You can't read it from the code, and you can't read it from the netlist. You have to let the circuit work.

![Three tools, one after the other](images/power_flow.svg)

*Fig. 4. How we measure power. ModelSim simulates the gates and writes down every change. PrimeTime knows from the cell library what each change costs.*

The script `power.sh` does these three steps. The option `+gap=2` tells the testbench to send a number in every second cycle, so that both designs do the same work in the same time. Guess first: `poly_shared` has a third less area. How much less power does it need? Run it (it takes one or two minutes):

```bash
scripts/power.sh labs/17_tradeoffs/poly_fast.sv labs/17_tradeoffs/poly_shared.sv +gap=2
```

```
design             area um2 clock uW  registers    logic   all uW   time us  energy nJ
poly_fast              8178      190         79      333      602      20.1      12.07
poly_shared            5249      194         79      295      567      20.1      11.38
```

It's only 6% less. Both do two multiplications for each result, and it doesn't matter much whether one multiplier works twice or two work once. Area is what you build. Energy is what you do.

The columns tell you where it goes:

- `clock` is the clock input of all flip-flops. It changes twice in every cycle, no matter if there is something to do.
- `registers` are the flip-flops when their values change.
- `logic` are all the other gates.
- `energy` is the power multiplied by the time of the test. Here it's for 1000 results, so 12.07 nJ means 12 pJ for one result.

The energy per result is the number to compare when two designs need different times. A battery holds energy, and power says only how fast you take it out.

You find the complete report of PrimeTime in a file. Print it and compare it with the line of the table:

```bash
cat work/power/poly_shared/power.rpt
```

`Leakage Power` in this report is the power that a gate needs even if nothing changes at all. Here it's about 3 µW, less than 1% of everything. It never stops, so its share grows when a circuit has little to do: in the last measurement of this session it's almost 8% of `poly_fast`.

## The clock never sleeps

Now give the designs less work: one number in every 20 cycles. Run it again with another gap:

```bash
scripts/power.sh labs/17_tradeoffs/poly_fast.sv labs/17_tradeoffs/poly_shared.sv +gap=20
```

```
design             area um2 clock uW  registers    logic   all uW   time us  energy nJ
poly_fast              8178      190          9       37      236     199.9      47.13
poly_shared            5249      194          9       45      248     199.9      49.49
```

The work is the same as before, 1000 results. The logic and the registers need much less power now, because they rest most of the time. But the clock still needs 190 µW, 80% of everything. So each result costs four times as much energy as before.

The registers have an enable, so most of the time they keep their values. Their clock inputs change anyway. The solution is to stop the clock at the flip-flops that have nothing to do. It's called clock gating.

You should never put a gate into the clock by hand. A short pulse at the wrong moment, and all flip-flops behind it store garbage. But Genus can do it safely with a special cell, wherever it finds a register with an enable. The option `gating` allows it. Run the same measurement with it:

```bash
scripts/power.sh labs/17_tradeoffs/poly_fast.sv labs/17_tradeoffs/poly_shared.sv +gap=20 gating
```

```
design             area um2 clock uW  registers    logic   all uW   time us  energy nJ
poly_fast              7874       22          6       36       64     199.9      12.83
poly_shared            4776       30         10       45       84     199.9      16.88
```

The clock went from 190 to 22 µW, and the energy for a result is almost back at the value of the busy circuit. The area is even a little smaller: a register with an enable normally has a multiplexer in front of each flip-flop, and a stopped clock makes it unnecessary.

For you this means: write `if (en)` in front of every register that doesn't need a new value in every cycle. Without the enable, Genus has nothing to work with.

## Exercises

### Exercise 1: choose with numbers (on paper)

Use the results of this session: with a clock of 10 ns, `poly_fast` has 8178 square microns and gives one result per cycle, `poly_shared` has 5249 and gives one in two cycles.

1. A customer needs 30 million results per second. Which one do you take?
2. Another customer needs 150 million. What do you build, and how large is it?
3. Design A needs 2 mW and 50 µs for a task. Design B needs 5 mW and 15 µs for the same task and is switched off afterwards. Which one is better for a battery?
4. A block has a latency of 40 cycles and a throughput of one result per cycle. How long do 1000 results take? How long does one result take?

<details>
<summary>Solution</summary>

1. `poly_shared`. It can do 50 million, and it's smaller.
2. There are two good answers. Two `poly_fast` can do 200 million with 16356 square microns. One `poly_fast` and one `poly_shared` can do exactly 150 million with 13427. The second one is smaller, but it has no reserve, and somebody has to send the right numbers to each of them.
3. A needs 2 mW × 50 µs = 100 nJ, and B needs 5 mW × 15 µs = 75 nJ. B is better, although its power is higher.
4. The first one comes after 40 cycles, and then there is one in every cycle: about 1040 cycles. A single one takes 40.

</details>

### Exercise 2: only as fast as necessary

**What to build.** A camera chip compares small pieces of two pictures. For four pairs of pixels it needs the sum of the absolute differences:

sum = |a0 - b0| + |a1 - b1| + |a2 - b2| + |a3 - b3|

| `a` (a3 a2 a1 a0) | `b` (b3 b2 b1 b0) | `sum` |
|---|---|---|
| 10, 20, 30, 40 | 12, 20, 25, 41 | 2 + 0 + 5 + 1 = 8 |
| 255, 255, 255, 255 | 0, 0, 0, 0 | 1020 |

The customer needs only one result in 4 cycles. So one circuit for a difference is enough, if it works four times.

**Rules.**

- `a` and `b` have 32 bits. `a0` is `a[7:0]`, and `a3` is `a[31:24]`.
- The sender keeps `in_valid`, `a` and `b` as they are until `in_ready` is 1. You don't have to store them.
- `out_valid` is 1 for one cycle for each result, together with `sum`.
- One result in at most 4 cycles, when the sender always has something.
- At most 1700 square microns and 10 ns.

**Before you write**, draw the datapath: one absolute difference, one adder, one register. Which signal selects the pair? In which step is `in_ready` 1?

**File:** `labs/17_tradeoffs/ex/sad4.sv`

**Run:** first the function, then the area and the delay:

```bash
scripts/sim.sh labs/17_tradeoffs/ex/sad4.sv
scripts/synth.sh labs/17_tradeoffs/ex/sad4.sv 10
```

**Done when** the first command ends with `RESULT: PASS` and the second one with `BUDGET: PASS`.

<details>
<summary>Hint 1</summary>

You need a counter `step` from 0 to 3. `a[8*step +: 8]` is the group of 8 bits that starts at bit `8*step`. Genus makes a multiplexer out of it.

</details>

<details>
<summary>Hint 2</summary>

In step 0 the register `sum` takes the difference itself. In the other steps it takes `sum` plus the difference. That way you don't need an extra cycle to set it to 0.

</details>

<details>
<summary>Solution</summary>

```systemverilog
// labs/17_tradeoffs/ex/sad4.sv
module sad4 (
  input  logic        clk, rst_n,
  input  logic        in_valid,
  output logic        in_ready,
  input  logic [31:0] a, b,
  output logic        out_valid,
  output logic [9:0]  sum
);
  logic [1:0] step;
  logic [7:0] p, q, diff;

  assign p = a[8*step +: 8];            // the pair of this step
  assign q = b[8*step +: 8];
  assign diff = (p > q) ? p - q : q - p;
  assign in_ready = (step == 3);        // after the last pair the sender may go on

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      step      <= 0;
      out_valid <= 0;
    end else begin
      if (in_valid) step <= step + 1;   // 3 + 1 is 0 again
      out_valid <= in_valid && (step == 3);
    end

  always_ff @(posedge clk)
    if (in_valid) sum <= (step == 0) ? diff : sum + diff;
endmodule
```

It has 1411 square microns. With all four differences at once we got 2464. That's 1.7 times the area for 4 times the throughput, so the large one has the better price per result. But this customer doesn't need more results.

</details>

### Exercise 3: a quiet multiplier

**What to build.** The file contains a multiplier that works correctly. In our test it's used in only one of ten cycles, but its inputs change all the time, because other blocks use the same wires. It multiplies all this garbage and nobody looks at the results. Change it so that it needs less power.

| | power |
|---|---|
| as it is | 986 µW |
| your goal | at most 400 µW |

**Rules.**

- The timing at the outputs stays the same: `out_valid` is 1 two clock edges after `in_valid`, together with `p`.
- When `out_valid` is 0, `p` may be anything.

**Before you write**, go through the registers one by one. For each one ask: in which cycles does somebody need a new value here?

**File:** `labs/17_tradeoffs/ex/quiet.sv`

**Run:** first the function, then the power:

```bash
scripts/sim.sh labs/17_tradeoffs/ex/quiet.sv
scripts/power.sh labs/17_tradeoffs/ex/quiet.sv
```

The function passes from the beginning. This time only the power counts. (The second command needs PrimeTime. With the free tools you can still change the design and compare it with the solution.)

**Done when** the second command ends with `POWER BUDGET: PASS`.

<details>
<summary>Hint</summary>

The multiplier is only logic. It rests when its inputs `ar` and `br` keep their values. You need two enables, and you already have signals for both.

</details>

<details>
<summary>Solution</summary>

```systemverilog
// labs/17_tradeoffs/ex/quiet.sv
module quiet (
  input  logic        clk, rst_n,
  input  logic        in_valid,
  input  logic [15:0] a, b,
  output logic        out_valid,
  output logic [31:0] p
);
  logic        valid;
  logic [15:0] ar, br;

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) {out_valid, valid} <= 0;
    else        {out_valid, valid} <= {valid, in_valid};

  always_ff @(posedge clk) begin
    if (in_valid) begin            // the inputs of the multiplier move only when there is work
      ar <= a;
      br <= b;
    end
    if (valid) p <= ar * br;
  end
endmodule
```

We got 308 µW. The logic went from 628 to 71 µW, because the multiplier rests in nine of ten cycles. What is left is mostly the clock with 216 µW. Try it once more with `gating` at the end of the command: then the clock needs 35 µW, and all together it's 120 µW. That's an eighth of the first version, with the same function and the same speed.

</details>

Next: [session 18, pipelining](02_pipelining.md)
