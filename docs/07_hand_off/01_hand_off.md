# Session 28: The hand-off

After this session you can write the constraints for a chip, run the complete synthesis, check the gates in four corners, and simulate them with their real delays. Then the design is ready for the people who make the layout.

> **Before you start:** open a terminal and type `cd ~/WORKSPACE/rtl_design`, then `source scripts/setup/env.sh`. Type all commands of this session there. The files are in `labs/28_hand_off/`. Open them in an editor next to this text.

So far `synth.sh` has done the synthesis for you, with a few simplifications: the inputs come at the start of the cycle, the outputs may use all of it, and the clock is perfect. This was good enough to compare two designs. For a real chip, somebody has to say what the surroundings look like. In a company this is usually the job of the front-end team, so it's yours.

![From RTL to the hand-off](images/flow.svg)

*Fig. 1. The steps of this session. The layout team gets the netlist and the constraints.*

The chip is version 3 of the digit reader, the small one with 4-bit pixels. The new top module `reader.sv` adds one block for the reset. Run the RTL simulation first, so that you know the starting point:

```bash
scripts/sim.sh labs/28_hand_off/tb_reader.sv
```

```
20 pictures, 20 read correctly, clock period 10.00 ns
RESULT: PASS
```

## A clean reset

The reset comes from a button or from another chip, so it can change at any time. When it starts, this does no harm. The end is dangerous. If `rst_n` goes to 1 very close to a clock edge, some flip-flops leave the reset in this cycle and others one cycle later. A state machine can then start in a state that doesn't exist.

Flip-flops have two timing checks for this. The *recovery time* says how long before the clock edge the reset must be over. The *removal time* says how long after the edge it must still be there. They are like setup and hold, for the reset pin.

Open `reset_sync.sv`:

```systemverilog
// The reset starts at once, also without a clock. It ends in the middle of a clock cycle,
// so that all flip-flops have half a cycle until the next rising edge.
module reset_sync (
  input  logic clk, rst_n_in,
  output logic rst_n
);
  logic first, second;
  always_ff @(posedge clk or negedge rst_n_in)
    if (!rst_n_in) {second, first} <= 2'b00;
    else           {second, first} <= {first, 1'b1};

  always_ff @(negedge clk or negedge rst_n_in)   // the falling edge
    if (!rst_n_in) rst_n <= 0;
    else           rst_n <= second;
endmodule
```

![The reset starts at once and ends at a falling edge](images/reset.svg)

*Fig. 2. The reset inside the chip starts together with the pin. It ends at a falling edge, far away from both rising edges.*

`first` and `second` are the synchronizer from session 16. The input is a constant 1 which walks through the two flip-flops after the reset. The last flip-flop works at the falling edge. This is the only place in the course where we use it.

## The constraints

The constraints are in `reader.sdc`. SDC is a format that nearly all tools for synthesis, timing and layout can read:

```tcl
# The surroundings of the digit reader. Times in ns, capacitance in pF.

# 1. The clock: 100 MHz
create_clock -name clk -period 10 [get_ports clk]
set_clock_uncertainty -setup 0.5 [get_clocks clk]
set_clock_uncertainty -hold  0.1 [get_clocks clk]
set_clock_transition 0.15 [get_clocks clk]

# 2. The other chips use a part of the cycle, too
set_input_delay  3 -clock clk [get_ports {in_valid pixel[*]}]
set_output_delay 3 -clock clk [get_ports {in_ready out_valid result[*]}]

# 3. What is connected to the pins
set_driving_cell -lib_cell sky130_fd_sc_hd__buf_2 -pin X [get_ports {rst_n in_valid pixel[*]}]
set_load 0.05 [all_outputs]

# 4. Exceptions: rst_n may come at any time, reset_sync takes care of it
set_false_path -from [get_ports rst_n]
```

Go through it part by part.

**The clock.** The period is the target: 10 ns. The *uncertainty* is time that we take away from every path. Before the layout, the wires of the clock don't exist yet. Later they'll reach some flip-flops earlier than others, and each period will be a bit shorter or longer than the last. We reserve 0.5 ns for this. For hold it's 0.1 ns, because there both flip-flops look at the same edge, and only the difference between them matters. The *transition* is the time that the clock signal needs to rise.

**The delays outside.** A pixel comes from a flip-flop in another chip. It needs time to get out of there and through the wires. `set_input_delay 3` says that this takes 3 ns, so 3 ns of the cycle are already over when the pixel arrives at our pin. `set_output_delay 3` says that the next chip needs the result 3 ns before its clock edge.

![How a cycle is divided](images/io_budget.svg)

*Fig. 3. What is left for our logic. The hatched part is the uncertainty.*

**The pins.** A strong cell drives our inputs, and each output has to drive 0.05 pF. Without these lines the tool assumes a perfect driver and no load.

**Exceptions.** `set_false_path` tells the tool to ignore the timing of a path. The reset pin may change at any time and `reset_sync` takes care of it, so there's nothing to check. Be careful with this command. If you write it for the wrong path, nobody will ever check that path again. Write the reason next to each exception.

> **Guess first:** in session 27, version 3 had 27879 um<sup>2</sup> and 8.65 ns, with a limit of 10 ns. Now we take away 0.5 ns for the uncertainty and add the reset block. Will the chip still fit into 10 ns? Will it be larger?

## The full synthesis

Open `synth.tcl` next to this text. You know most of the commands from [guide 4 of the Basics](../00_basics/04_genus.md). These are new:

| Command | What it does |
|---|---|
| `lp_insert_clock_gating` | stops the clock of registers that keep their value, as in session 27 |
| `dont_use` | forbids cells that we don't want, here delay cells and cells for special low power designs |
| `check_design -unresolved` | looks for modules that are used but don't exist |
| `read_sdc` | reads the constraints |
| `check_timing_intent` | looks for holes in the constraints |
| `report_design_rules` | shows cells that drive too much, or signals that rise too slowly |
| `write_sdf` | writes the delay of each cell into a file for the simulator |

Run it. It takes about three minutes:

```bash
scripts/hand_off.sh synth
```

```
check of the constraints:
 Timing exceptions with no effect                                                          1
 Inputs without clocked external delays                                                    1
                                                                           Total:          2
area: 24981 um2 in 2611 cells
slack of the slowest path: 0.000 ns
The results are in work/hand_off/reader
```

It fits exactly, and it's smaller than in session 27. The area is lower because of the clock gating: a register that keeps its value no longer needs a multiplexer in front of every bit. A slack of 0 is normal. When a path is fast enough, Genus takes smaller cells and saves area until nothing is left.

### Read the warnings

A tool prints hundreds of lines, and most of them don't matter. You have to know the ones that do. The first two lines above come from `check_timing.rpt`. Look up what they mean:

```bash
less work/hand_off/reader/check_timing.rpt
```

Press the space bar for the next page and `q` to leave.

1. "Inputs without clocked external delays" names `rst_n`. That's right. We didn't give it a delay on purpose.
2. "Timing exceptions with no effect" names the line with `set_false_path`. `rst_n` has no delay, so Genus has no path to check there anyway, and the exception changes nothing. We leave the line in, because other tools and other people read the file, too.

Both warnings have an explanation. If there was a third one that you can't explain, you would stop here and look for the reason. Exercise 2 shows how expensive a missing line can be.

Then look at the other reports in `work/hand_off/reader`:

| File | What to look for |
|---|---|
| `check_design.rpt` | "Unresolved References", "Undriven" and "Multidriven" must all be 0 |
| `timing.rpt` | the slowest paths: do they start and end where you expect it? |
| `rules.rpt` | "no violations" for transition and capacitance |
| `gating.rpt` | how many flip-flops have a gated clock: 97.8% here |
| `area.rpt`, `gates.rpt` | the size, and which cells were used |

In `timing.rpt`, the slowest path goes from the product register `core_conv_p_reg` to the sum `core_conv_sum_reg`. These are the adders for the nine products of the convolution.

## Four corners

We always synthesize with slow transistors at 100 °C and 1.60 V. A chip also has to work in winter, and with the fast transistors from a good day in the factory. A combination of transistor speed, temperature and voltage is called a *corner*, and the cell library has a file for each.

> **Guess first:** when a chip gets colder, does it get faster or slower?

PrimeTime reads the netlist and `reader.sdc` and checks setup and hold in four corners. Run it (the first time it has to prepare the libraries, which takes half a minute more):

```bash
scripts/hand_off.sh timing
```

```
corner         meaning                                  setup ns    paths    hold ns    paths
ss_100C_1v60   slow transistors, hot, low voltage          -0.01        1       0.60        0
ss_n40C_1v60   slow transistors, cold, low voltage         -1.03        8       0.62        0
tt_025C_1v80   typical transistors                          2.61        0       0.26        0
ff_n40C_1v95   fast transistors, cold, high voltage         3.10        0       0.14        0
```

"paths" counts the end points with a negative slack. The -0.01 in the first line is a rounding difference between Genus and PrimeTime. The second line is a real problem: in the cold the chip is 1.03 ns too slow.

Most people expect the opposite, and at a high voltage they'd be right. Cold has two effects on a transistor. The electrons move more easily, which makes it faster. It also needs a higher voltage to switch on, which makes it slower. At 1.60 V there's little voltage to spare, so the second effect wins. This is called *temperature inversion*.

Look at the hold column, too. It gets worse as the transistors get faster, since the new value runs through the logic too early. This is why hold is checked with the fast corner and setup with the slow one.

### Fix it

We took the wrong corner for the synthesis. Run it again with the cold library, by adding the word `cold`, and check the corners once more:

```bash
scripts/hand_off.sh synth cold
scripts/hand_off.sh timing cold
```

```
area: 25128 um2 in 2647 cells
slack of the slowest path: 0.078 ns
The results are in work/hand_off/cold
corner         meaning                                  setup ns    paths    hold ns    paths
ss_100C_1v60   slow transistors, hot, low voltage           0.91        0       0.60        0
ss_n40C_1v60   slow transistors, cold, low voltage          0.07        0       0.62        0
tt_025C_1v80   typical transistors                          2.61        0       0.26        0
ff_n40C_1v95   fast transistors, cold, high voltage         3.10        0       0.14        0
```

All corners are fine now, for 0.6% more area. If we'd found this after the layout, the repair would have been much more work. We hand over this version.

These numbers don't include any wires. The layout will add their delay, and the layout tool will make some cells stronger to get the time back. The 0.5 ns of uncertainty are a reserve for this as well.

## Simulate the gates

The timing check believes everything you wrote into the constraints. A simulation of the gates doesn't read them. It takes the netlist, a Verilog model of each cell, and the delays from the SDF file. The testbench is the same as before. Each flip-flop checks its setup, hold, recovery and removal time at each clock edge. If a check fails, the output becomes X.

Run it with 20 pictures:

```bash
scripts/hand_off.sh gates cold
```

```
timing violations: 0
20 pictures, 20 read correctly, clock period 10.00 ns
RESULT: PASS
```

You can also run all 200 pictures. This takes one and a half minutes. For us it gave the same answers as the model, 198 of them correct:

```bash
scripts/hand_off.sh gates cold +n=200
```

Look at the start in the ModelSim window:

```bash
scripts/hand_off.sh gates cold gui +n=1
```

Click on the tab `Wave`, type `wave zoom range 0ns 160ns` into the `Transcript` and press Enter.

![The reset in the simulation of the gates](images/gate_reset.png)

*Fig. 4. `rst_n` ends at 38 ns, in the middle of nowhere. The reset inside ends after the falling edge at 60 ns.*

`result` is unknown until the first picture is finished. Its register has no reset, and it doesn't need one because nobody looks at it before `out_valid` is 1. Outputs like `in_ready` and `out_valid` must never be X after the reset. The testbench checks this.

### What this simulation found

Our first `reset_sync` had two flip-flops, both at the rising edge. That's what you find in most books. The RTL simulation passed, and PrimeTime had nothing to say about the reset in any corner. The simulation of the gates said this:

```
timing violations: 9
125.0 ns: in_ready is x and out_valid is x
...
0 pictures, 0 read correctly, clock period 10.00 ns
RESULT: FAIL, 101 errors
```

The first violation in `sim.log` was:

```
** Error: $removal( posedge CLK &&& awake:55 ns, posedge RESET_B &&& awake:55628 ps, 660 ps );
```

The clock edge was at 55 ns, and the reset ended at 55.628 ns, after 0.628 ns. The flip-flop wants it to stay for 0.660 ns.

Why did PrimeTime see nothing? Compare the delay of the same flip-flop in both tools. The reset wire goes to 50 cells, so it's slow. PrimeTime calculates 2.26 ns and is satisfied. Genus leaves the reset wire out of its calculation, since the layout tool will put a tree of buffers there. In the SDF file it has only 0.628 ns.

So which one is right? Before the layout, nobody knows. The real delay depends on the buffers. A design that only works if a wire is slow enough is a bad thing to hand over. With the last flip-flop at the falling edge, the reset has half a cycle of distance to both edges, and the answer doesn't matter anymore. We pay for one more flip-flop.

When a check fails, find out why before you decide whether it's a false alarm. When two tools disagree, there's usually something to learn about your design.

### Run it too fast

The testbench can also use a faster clock. Run it with 8 ns:

```bash
scripts/hand_off.sh gates cold +n=2 +clk=8
```

```
timing violations: 27
picture 0: xxxx, the model says 7
picture 1: xxxx, the model says 2
2 pictures, 0 read correctly, clock period 8.00 ns
RESULT: FAIL, 2 errors
```

Always look at the first violation. The others are often only a result of it:

```bash
grep -m1 "setup(" work/hand_off/cold/sim.log
```

```
** Error: $setup( negedge D &&& awake:1997033 ps, posedge CLK &&& awake:1997148 ps, 307 ps );
```

The input `D` of `core_conv_sum_reg[11]` changed 115 ps before the clock edge. The flip-flop needs 307 ps.

To see it in the waves, open the window with the same options. Then type the two lines below into the `Transcript`. The first one adds `D` and `Q` of this flip-flop, and `restart -f; run 2100ns` simulates again, because ModelSim has recorded only the signals that were in the window:

```bash
scripts/hand_off.sh gates cold gui +n=2 +clk=8
```

```
do ../../../labs/28_hand_off/wave_setup.do
restart -f; run 2100ns; wave zoom range 1980ns 2022ns
```

![D changes too late and Q becomes X](images/gate_setup.png)

*Fig. 5. `D` falls just before the edge at 1997 ns. After it, `Q` is X for one cycle (the line in the middle).*

The chip doesn't fail at the first pixel but after 2 microseconds, when a slow path is used for the first time. We tried more periods:

| clock period | pictures | result |
|---|---|---|
| 10 ns | 200 | no violation |
| 9.8 ns | 20 | no violation |
| 9.6 ns | 20 | 1 violation, but all pictures are right |
| 9.5 ns | 20 | 2 violations, 2 pictures wrong |
| 9 ns | 10 | 59 violations, 9 pictures wrong |

At 9.5 ns, the first five pictures are fine and the sixth one isn't. A test with only five would have said that everything works. The timing report looks at all paths, also those that your pictures never use. You need both: the timing report for the speed, and the simulation for mistakes in the constraints and in the reset.

The report promises a bit more than the simulation can do. Without the uncertainty, the slowest path needs 10 - 0.5 - 0.08 = 9.42 ns, and yet there's a violation at 9.6 ns. We compared the delays of all cells on this path. They agree, except for one full adder: 0.96 ns in the report, 1.17 ns in the SDF file. This adder has two delays from the carry input to a falling sum, one for a rising carry and one for a falling carry. The report knows which one is needed. The SDF file has room for only one here, so Genus wrote the slower one. That's the missing 0.2 ns.

### Are the gates the same as the RTL?

200 pictures are a good sign and no proof. Companies use one more tool here, a program for *formal equivalence checking*, such as Conformal from Cadence or Formality from Synopsys. It takes the RTL and the netlist and proves with mathematics that each flip-flop gets the same value in both, for all possible inputs. We don't have one of these tools here, so this step is missing in our flow. If your company has one, run it after every synthesis.

## The hand-off

These files go to the layout team:

| File in `work/hand_off/cold` | What it's for |
|---|---|
| `reader.v` | the netlist, the most important file |
| `reader.sdc` | the constraints |
| `timing.rpt`, `rules.rpt`, `check_timing.rpt` | show the state of the design |
| `corners.txt` | the four corners |

Write one page to go with them. Somebody who has never talked to you should be able to start with it. For our chip it could be:

```
Design       reader, digit recognition for 14 x 14 pixels, git commit ...
Size         25128 um2 of cells, 2647 cells, no memories
Clock        clk, 100 MHz. 0.5 ns of uncertainty for setup, 0.1 ns for hold
Reset        rst_n, active low, may change at any time
Corners      setup worst at ss, -40 C, 1.60 V: 0.07 ns left. Hold worst at ff, -40 C, 1.95 V: 0.14 ns left
Known        Genus gives 2 warnings about rst_n in check_timing.rpt, both are intended
Checked      RTL and gates with 200 pictures. No formal equivalence check
Slow part    the adders of the convolution, core_conv_sum_reg
Contact      ...
```

The line "No formal equivalence check" belongs there. Say what you didn't do, because the others will rely on it.

Go through this list before you send anything:

- [ ] All testbenches pass with the RTL that was synthesized, and this version is in Git.
- [ ] You can explain each warning about the design and the constraints.
- [ ] Setup and hold are met in all corners.
- [ ] The simulation of the gates passes, with delays and without any violation.
- [ ] Each exception in the SDC file has a reason next to it.
- [ ] The page says what is missing.

## Exercises

### Exercise 1: divide the cycle (on paper)

The digit reader gets new neighbours. The clock period is 8 ns, with 0.4 ns of uncertainty for setup.

- The camera chip needs 4.2 ns from its clock edge until the pixel is at its pin. The wire to our chip takes 0.8 ns.
- The wire from our `result` to the display chip takes 0.8 ns. The display chip has a setup time of 1.5 ns.

**What to do:**

1. Which numbers do you write into `set_input_delay` and `set_output_delay`?
2. How much time is left for our logic in each of the three kinds of path of Fig. 3?
3. With 10 ns, our paths needed the following times, including the setup time of the flip-flop: 1.29 ns from `in_valid`, 2.99 ns to `in_ready`, 9.51 ns inside. Which ones fit into the new cycle?
4. What would you suggest to the project leader?

**Done when** you have two lines of SDC, three times, and one suggestion.

<details>
<summary>Hint</summary>

Draw Fig. 3 again with the new numbers. All that happens outside of our chip belongs to the input or output delay, including the wires.

</details>

<details>
<summary>Solution</summary>

1. `set_input_delay 5` (4.2 + 0.8) and `set_output_delay 2.3` (0.8 + 1.5).
2. From an input: 8 - 0.4 - 5 = 2.6 ns. To an output: 8 - 0.4 - 2.3 = 5.3 ns. Inside: 8 - 0.4 = 7.6 ns.
3. The input and the output fit. The path inside doesn't: it needs 9.51 ns and has 7.6 ns.
4. The slow path goes from the products through the adders to the sum. Genus stopped at 9.5 ns because this was enough, so first try the synthesis with 8 ns. It will find faster adders, for more area. If it isn't enough, put a register into the adders, as in session 18. This costs a cycle and some flip-flops, and the controller has to wait for it. You could also ask if the clock really has to be faster: at 10 ns, the chip already reads more than 50000 pictures per second.

</details>

### Exercise 2: five mistakes in the constraints

A colleague has written the constraints for our chip and says they are finished. The surroundings are the same as in `reader.sdc`, but there are five mistakes in this file.

**What to do:** find the five mistakes and correct them. Don't look into `reader.sdc` while you search.

**Rules:**

- The clock has 100 MHz, with an uncertainty of 0.5 ns for setup and 0.1 ns for hold.
- The neighbours need 3 ns of the cycle, at all inputs except `rst_n` and at all outputs.
- Each output drives 0.05 pF.

**File:** `labs/28_hand_off/ex/broken.sdc`

**Run** this to see what PrimeTime thinks about our netlist with your constraints. You need the results of `scripts/hand_off.sh synth` for it. It takes about 20 seconds:

```bash
scripts/hand_off.sh compare labs/28_hand_off/ex/broken.sdc
```

Before you change anything, it says:

```
slack in ns                     your file        right
setup, from in_valid                 none         5.21   <- different
setup, from pixel[*]                96.60         6.10   <- different
setup, to in_ready                   none         3.51   <- different
setup, to out_valid               -458.65         5.27   <- different
setup, to result[*]               -501.57         5.26   <- different
setup, between flip-flops         -555.16        -0.01   <- different
hold, from in_valid                  none         3.74   <- different
hold, from pixel[*]                  3.13         3.13
hold, to in_ready                    none         4.36   <- different
hold, to out_valid                 416.59         4.12   <- different
hold, to result[*]                 401.27         3.91   <- different
hold, between flip-flops             0.60         0.60
RESULT: FAIL, 10 lines are different
```

"none" means that nobody checks this path.

**Before you write:** choose one line of the table and ask which of the commands in the file has an influence on it. Correct one mistake at a time and run the command again.

**Done when** the last line is `RESULT: PASS`.

<details>
<summary>Hint 1</summary>

Two paths aren't checked at all. For one of them a line is incomplete, for the other there is a line too many.

</details>

<details>
<summary>Hint 2</summary>

A delay of several hundred nanoseconds isn't logic. What makes a cell so slow? Read the units in the first lines of the file.

</details>

<details>
<summary>Hint 3</summary>

If only "setup, between flip-flops" and a few other lines are 0.5 ns too good, compare the lines for setup and hold at the clock.

</details>

<details>
<summary>Solution</summary>

1. `-period 100` must be `-period 10`. 100 MHz are 10 ns. Somebody has written the frequency.
2. The uncertainty for setup is missing: `set_clock_uncertainty -setup 0.5 [get_clocks clk]`.
3. `in_valid` has no input delay. It has to be `[get_ports {in_valid pixel[*]}]`.
4. `set_load 50` means 50 pF, a thousand times too much. It must be `0.05`.
5. `set_false_path -to [get_ports in_ready]` has to go. This is a normal output, and the neighbour uses it in the same cycle.

Mistakes 1, 2, 3 and 5 make the timing look better than it is. They are the dangerous ones, because the report is green. Mistake 4 makes it look worse, so you find it at once.

We also ran the full synthesis with the wrong file. `check_timing.rpt` finds only number 3: it lists `in_valid` next to `rst_n` as an input without a delay. In `rules.rpt` there are cells that drive 50000 fF and are allowed to drive 1454. No tool can know that you wanted 10 ns, or that `in_ready` is important. For this, somebody has to read the file. Ask a colleague to do it.

</details>

### Exercise 3: a chip that tests itself

When the chips come back from the factory, some of them are broken. A test on a machine costs money for each second. So many chips carry a small block that tests the big one. Build it for the digit reader.

![The self-test and the digit reader](images/self_test.svg)

*Fig. 6. `self_test` sits next to the digit reader, sends pixels to it, and looks at the results.*

**What to build:** after `start`, the block sends four "pictures" with 196 pixels each. The pixels are made by a shift register with feedback: it's the shift register of session 7, but its new bit is calculated from some of the old ones. This is called an LFSR. The numbers look like noise, but they are the same each time, so a healthy chip always gives the same four results. The parameter `EXPECT` holds these results. For our chip they are 5, 5, 2 and 2, which makes `16'h5522`.

| Pixel | 0 | 1 | 2 | 3 | 4 | 5 | ... |
|---|---|---|---|---|---|---|---|
| Value | 1 | 2 | 4 | 8 | 17 | 35 | ... |

**Rules:**

- `start` is 1 for one cycle. The first pixel after a start is 1. The next one is the old one shifted to the left by one bit, and the new bit 0 is `pixel[7] ^ pixel[5] ^ pixel[4] ^ pixel[3]`.
- The handshake is the usual one: a pixel is taken when `in_valid` and `in_ready` are both 1. Until then it must not change.
- Send exactly 4 * 196 = 784 pixels, then set `in_valid` to 0.
- `done` goes to 0 at a start and to 1 when the test is finished. Then `ok` is 1 only if all four results are right, in the right order.
- A broken chip may never answer. If the four results aren't there after 8192 cycles, set `done` to 1 and `ok` to 0. A healthy chip needs about 7150 cycles.
- After `done`, a new `start` must work.
- At most 2800 um<sup>2</sup>, and 10 ns.

**Before you write:** which registers do you need? How many bits has a counter for 784 pixels, and one for 8192 cycles?

**File:** `labs/28_hand_off/ex/self_test.sv`

**Run** the testbench. It takes a healthy chip, then it breaks single wires inside and looks if your block notices:

```bash
scripts/sim.sh labs/28_hand_off/ex/self_test.sv
```

```
healthy chip                    ok = 1 after 7147 cycles
the same once more              ok = 1 after 7147 cycles
the sums never start again      ok = 0 after 7147 cycles
argmax never sees a better one  ok = 0 after 7147 cycles
all kernels without a bias      ok = 0 after 7147 cycles
a bug that the test misses      ok = 1 after 7147 cycles
a chip that hangs               ok = 0 after 8192 cycles
RESULT: PASS
```

Your numbers of cycles may differ a little. Then check the size:

```bash
scripts/synth.sh labs/28_hand_off/ex/self_test.sv
```

**Done when** both print `PASS`. Then answer this: one of the broken chips gets `ok = 1`. How can that be, and what could you do about it?

<details>
<summary>Hint 1</summary>

One counter for the pixels that are left is enough for the sending side: `in_valid` is 1 as long as it isn't 0. Move the shift register and the counter only when a pixel is taken.

</details>

<details>
<summary>Hint 2</summary>

Collect the results in a 16-bit shift register: `seen <= {seen[11:0], result}`. After four results, compare it with `EXPECT`. Count the cycles in a separate counter, and remember in one flip-flop that the time was over.

</details>

<details>
<summary>Solution</summary>

```systemverilog
// labs/28_hand_off/ex/self_test.sv
module self_test #(parameter logic [15:0] EXPECT = 16'h0000) (
  input  logic       clk, rst_n,
  input  logic       start,
  output logic       in_valid,           // to the digit reader
  input  logic       in_ready,
  output logic [7:0] pixel,
  input  logic       out_valid,          // from the digit reader
  input  logic [3:0] result,
  output logic       done, ok
);
  logic [9:0]  left;                     // pixels that still have to go out
  logic [1:0]  n;                        // number of the next result
  logic [15:0] seen;                     // the four results, the first one on the left
  logic        busy, late;
  logic [13:0] timer;                    // a broken chip may never answer

  assign in_valid = (left != 0);
  assign ok       = done && !late && (seen == EXPECT);

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      left  <= 0;
      n     <= 0;
      busy  <= 0;
      late  <= 0;
      timer <= 0;
      done  <= 0;
      seen  <= 0;
      pixel <= 8'h01;
    end else if (start && !busy) begin
      left  <= 4 * 196;
      n     <= 0;
      busy  <= 1;
      late  <= 0;
      timer <= 0;
      seen  <= 0;
      done  <= 0;
      pixel <= 8'h01;
    end else begin
      if (in_valid && in_ready) begin
        left  <= left - 1;
        pixel <= {pixel[6:0], pixel[7] ^ pixel[5] ^ pixel[4] ^ pixel[3]};
      end
      if (busy && out_valid) begin
        seen <= {seen[11:0], result};
        n    <= n + 1;
        if (n == 3) begin
          busy <= 0;
          done <= 1;
        end
      end
      if (busy) timer <= timer + 1;
      if (timer[13]) begin               // 8192 cycles: give up
        busy  <= 0;
        done  <= 1;
        late  <= 1;
        left  <= 0;
        timer <= 0;
      end
    end
endmodule
```

It has 2307 um<sup>2</sup> and 53 flip-flops, so the self-test adds about 9% to the chip.

The bug that nobody notices is a wire in the dense layer that is always 0. It changes the scores, but the largest one stays the largest, and we only look at the digit. Two ways to improve this: send more pictures, or look at more than the digit. You could also add up all the scores and compare the sum. Real chips have still another way. The flip-flops are connected to long shift registers, so that a machine can write and read every one of them. This is called *scan*, and the synthesis tool can add it for you.

</details>

## Design review: part G

1. Where does the number for `set_input_delay` come from?
2. The timing report is green, and the chip fails in the lab. Which three things about the constraints do you check first?
3. Why did we synthesize with the cold library, and check hold with the fast one?
4. You have the timing report for all corners. Why do you simulate the gates as well?
5. The simulation of the gates shows 300 violations. What do you do?
6. The layout team asks for 0.3 ns more. What can you offer, and what does it cost?

<details>
<summary>What we would answer</summary>

1. From the data sheet of the chip in front of us: the time from its clock edge to its output pin, plus the wire. If nobody knows it yet, agree on a part of the cycle for each side and write it down.
2. The clock period with its unit, paths that aren't checked (`check_timing` lists many of them), and the exceptions: does each false path really not matter?
3. For setup the slowest corner counts, and at 1.60 V this is the cold one. For hold the danger is a value that arrives too early, so the fastest corner counts.
4. The timing report believes the constraints. The simulation doesn't know them, so it finds a wrong exception, a problem with the reset, or a register that never gets a value.
5. Look only at the first one. Which flip-flop, which check, how much is missing? Then search for the path in the timing report. If it isn't there, a constraint is missing or wrong.
6. A register in the slowest path costs a cycle and some area. Faster cells cost area and energy. Fewer bits cost accuracy, so the people with the model have to agree. A slower clock costs pictures per second, and often it's the cheapest answer.

</details>

## Where to go from here

You started with a gate and a flip-flop. Now you have a chip that reads digits, and you can say what it costs, how fast it is, and how you know that it works.

For the next design, take these questions with you:

1. What is the limit: time, area, energy, or the hours you have?
2. How many operations are there, and how many cycles do you have for them?
3. Which values have to be stored, and for how long?
4. Who waits for whom?
5. How will I know that the result is right?

Some ideas:

- **Make the layout.** The [backend course](https://github.com/klab-aizu/ASIC_tutorial/tree/backend-in-depth) starts where this one ends. It teaches floorplan, clock tree, routing, DRC and LVS from the beginning, and its final project is the layout of this digit reader, from the same `reader.v` and `reader.sdc` that you have in `work/hand_off/cold`.
- **Take another algorithm** and go through the seven steps of [session 20](../05_algorithm_to_rtl/01_method.md): a filter from your own field, a checksum, a sorting problem. Begin with something that fits on one page of Python.
- **Give the accelerator a processor.** Small open RISC-V cores exist. Connect the digit reader to one of them, with a register for each of its signals. Then software can send the pictures.
- **Read other people's RTL.** You know enough to follow it. Ask of each block what it stores, what limits its speed, and what the author gave up for it.

Back to the [list of sessions](../../README.md)
