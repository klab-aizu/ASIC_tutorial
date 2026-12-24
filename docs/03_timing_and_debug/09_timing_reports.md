# Session 9: clocks in Vivado and timing reports

Your circuit gives the right results in the simulation. Will it also work at 100 MHz on the chip? The simulation doesn't know, but Vivado does. In this session you tell Vivado how fast your clock is, and you learn to read its answer line by line.

> **Before you start:** you know what a flip-flop, a clock cycle and slack are, from the RTL course. You have used `-mode out_of_context` in [session 6](../02_rtl_for_fpgas/06_dsp.md). No board is needed. The files are in `labs/09_timing`.

## The question

A signal starts at a flip-flop, goes through some LUTs, and must arrive at the next flip-flop before the next clock edge.

![A path between two flip-flops](images/path.svg)

*Fig. 1. One path. A design has thousands of them, and the slowest one decides how fast the clock can be.*

On the way it loses time in two places. **Logic** is the time in the LUTs. **Net** is the time in the wires between them. On an FPGA the wires often take more time than the logic, because they go through many small switches.

![Where the time goes](images/slack.svg)

*Fig. 2. What is left at the end is the slack. If it is negative, the signal comes too late.*

## Step 1: a design without a clock speed

`find_max.sv` finds the largest of 16 numbers and its place. The loop looks harmless:

```systemverilog
  always_comb begin
    b = x1[0];
    p = 0;
    for (int i = 1; i < 16; i++)
      if (x1[i] > b) begin
        b = x1[i];
        p = i;
      end
  end
```

`x1`, `best` and `place` are registers. Everything between them must happen in one cycle.

1. Create a new project with the name `timing` in your folder `work`, an RTL project for the KV260. Add `find_max.sv`, but no constraints yet.
2. In **Settings**, **Synthesis**, set *More Options* to `-mode out_of_context`, as in session 6.
3. Click **Run Implementation**. When it is ready, choose **Open Implemented Design**.
4. Click **Report Timing Summary** in the Flow Navigator, below *Open Implemented Design*, and then **OK**.

![The report without a clock](images/no_clock.png)

*Fig. 3. No numbers, because Vivado doesn't know what you want.*

Everything looks finished, and there is no error. But Vivado has checked **nothing**. It doesn't know your clock, so it didn't try to be fast. If you see `NA` or `inf` in this window, your clock is missing.

## Step 2: tell Vivado the clock

The file `clk.xdc` has one line:

```tcl
create_clock -name clk -period 10.000 [get_ports clk]
```

`-period` is the time of one cycle in ns: 10 ns are 100 MHz. `get_ports clk` is the input where the clock comes in.

1. Click **Add Sources**, **Add or create constraints**, and add `clk.xdc`.
2. Run the implementation again, open the implemented design, and make the timing summary again.

![The timing summary](images/summary.png)

*Fig. 4. The three questions of the timing summary.*

| | Question | Our answer |
|---|---|---|
| **Setup** | Does the signal arrive before the next clock edge? | yes, 0.057 ns before |
| **Hold** | Does it stay long enough after the edge? | yes |
| **Pulse Width** | Can the flip-flops and blocks work with this clock at all? | yes |

- **WNS** (worst negative slack) is the slack of the slowest path. It should be 0 or more.
- **TNS** (total negative slack) adds up everything that is too late. It tells you if one path is bad or a thousand.
- **WHS** is the same as WNS, but for hold. Vivado repairs hold by itself, with longer wires. You only have to look if it is not negative.

In a design with the ARM, as in session 2, you don't write this line. The block design knows the speed of `pl_clk0` and gives it to Vivado.

## Step 3: read the slowest path

1. Click the blue number next to *Worst Negative Slack*. You see the ten slowest paths.

![The list of the slowest paths](images/paths.png)

*Fig. 5. One line for each path. The slowest one is on top.*

Look at these columns first:

| Column | Our path | What it tells you |
|---|---|---|
| Slack | 0.057 | it just fits |
| Levels | 27 | the signal goes through 27 LUTs and carry blocks |
| From, To | `x1_reg` to `place_reg` | which registers, so you can find the place in your code |
| Logic Delay, Net Delay | 4.5 ns and 5.4 ns | is it too much logic, or are the wires too long? |

2. Double-click the first path. The full report opens.

![One path in detail](images/detail.png)

*Fig. 6. Each line is a LUT, a carry block or a wire. The two columns in the boxes are Incr and Path.*

Read it from top to bottom, like a journey. In each line you see the time of this part (*Incr*) and the time since the start (*Path*). You can see how the signal goes through one comparison after the other. This is the loop!

3. Look at the window *Device*. The white line shows the same path on the chip.

![The path on the chip](images/device.png)

*Fig. 7. The signal runs up and down between the slices. Each piece of the line costs time.*

4. Click the first path in the list again and press **F4**. Vivado draws the schematic of this path. The LUTs stand in a long chain.

![The path as a chain](images/chain.png)

*Fig. 8. The slowest path in the schematic.*

## Step 4: how fast can it be?

From the period and the slack you can calculate the highest frequency:

```text
shortest period  = period - WNS
highest frequency = 1000 / shortest period        (ns and MHz)
```

**Guess first:** calculate it for our design. Then ask Vivado for 200 MHz. What will WNS be?

1. In `clk.xdc`, change the period to `5.000`. Save the file, and run the implementation again.

![The same design at 200 MHz](images/summary5.png)

*Fig. 9. Red numbers: this design doesn't work at 200 MHz.*

| Period you ask for | WNS | Shortest period |
|---|---|---|
| 10 ns | 0.057 ns | 9.94 ns |
| 5 ns | -4.211 ns | 9.21 ns |
| 2.5 ns | -7.110 ns | 9.61 ns |

The table also has a third run, with 2.5 ns. The design is always the same, but the shortest period is not. Vivado works only as hard as it must. When all paths fit, it stops. So if you want to know how fast a design can be, ask for a bit more than it can do. But don't ask for far too much: with 2.5 ns the result is worse again.

Vivado makes a bitstream also with negative slack. It only gives a critical warning. The circuit may even seem to work, and then fail when the chip gets warm. **Look at WNS before you use a bitstream, every time.**

## Step 5: what Vivado doesn't check

In the timing window, open **Check Timing**. There you find a list of things that Vivado can't check, for example `no_input_delay`: nobody has said when the signals arrive at the inputs.

- For a small module without pins, as here, this is fine. In the big design these are normal paths between registers.
- For a slow signal such as an LED or a button, the time doesn't matter. Say it, so that the report stays clean:

```tcl
set_false_path -to [get_ports led]
```

`set_false_path` means: don't check this path. It is dangerous, because Vivado believes you. Use it only if you are sure that the time really doesn't matter.

- For a fast connection to another chip you need `set_input_delay` and `set_output_delay` with numbers from its data sheet. We don't need them in this course.

## When something goes wrong

| You see | Reason | What to do |
|---|---|---|
| WNS is empty or `NA` | there is no clock | add `create_clock` |
| `No ports matched 'clk'` | the port has another name | write the name exactly as in your top module |
| two different clocks for the same wire | you wrote `create_clock` for `pl_clk0`, but the block design does it too | remove your line |
| the numbers don't change after an edit of the XDC file | the run is old | run the implementation again |
| your numbers are a bit different from ours | another version of Vivado, or a small change in the code | nothing, the big picture is the same |

## Exercises

### Exercise 1: calculate (on paper)

**What to do.** Fill in the empty fields.

| | Period | WNS | Shortest period | Highest frequency |
|---|---|---|---|---|
| a | 10 ns | 4 ns | | |
| b | 4 ns | -1 ns | | |
| c | | 0.5 ns | | 400 MHz |
| d | 3.333 ns | -0.2 ns, TNS = -0.2 ns | | |

For **d** also: how many paths are too slow? Would you rather change the code or let Vivado try harder?

**Done when** all fields are full.

<details>
<summary>Solution</summary>

| | Period | WNS | Shortest period | Highest frequency |
|---|---|---|---|---|
| a | 10 ns | 4 ns | 6 ns | 167 MHz |
| b | 4 ns | -1 ns | 5 ns | 200 MHz |
| c | 3 ns | 0.5 ns | 2.5 ns | 400 MHz |
| d | 3.333 ns | -0.2 ns | 3.533 ns | 283 MHz |

In **d**, TNS is the same as WNS, so only one register gets its signal too late. For so little, another strategy for the implementation can be enough. If TNS were -500 ns, only a change in the code would help.

</details>

### Exercise 2: be the detective

**What to do.** Here are three slowest paths from three different designs. What is the problem in each one, and what would you do?

| | Slack | Levels | Logic delay | Net delay | High fanout |
|---|---|---|---|---|---|
| a | -3.1 ns | 22 | 4.9 ns | 3.0 ns | 12 |
| b | -0.9 ns | 1 | 0.3 ns | 3.4 ns | 5210 |
| c | -0.6 ns | 1 | 0.4 ns | 3.0 ns | 3 |

*High fanout* is the number of places that the busiest wire of the path goes to.

**Done when** you have a reason for each design.

<details>
<summary>Solution</summary>

- **a:** too much logic between two registers. Put registers in between, or write the calculation in another way.
- **b:** almost no logic, but one signal goes to 5210 places. They can't all be near. Use copies of the register, so that each copy has fewer places.
- **c:** almost no logic and only a few places, so the start and the end must be far from each other, for example in a DSP and in a memory at the other side of the chip. Put one more register on the way.

You repair all three in session 10.

</details>

### Exercise 3: the easy way out

**What to do.** A friend has the design from step 4 with a WNS of -4.211 ns. They add this line, and all red numbers are gone:

```tcl
set_false_path -from [get_cells x1_reg*]
```

1. Try it. What does the timing summary say?
2. Will the circuit work at 200 MHz now?

**Done when** you can explain to your friend what the line does.

<details>
<summary>Solution</summary>

![Nothing is checked any more](images/false_path.png)

*Fig. 10. The report after the line of your friend.*

Vivado says *All user specified timing constraints are met*. But where the slack was, there is only `NA`. All paths of this design start at `x1_reg`, so nothing is left to check. This looks almost like the report without a clock in step 1.

The line changes only the report, and not the circuit. The signal still comes too late, but now nobody tells you. Remove the line again.

</details>

## What to remember

- Without `create_clock`, Vivado checks nothing.
- Look at WNS first. It must not be negative. The shortest period is the period minus WNS.
- In the path, look at the levels, and compare logic with net. They tell you what kind of problem you have.
- `set_false_path` hides a path. It doesn't make it faster.

In [session 10](10_faster.md) you make this design more than five times faster.
