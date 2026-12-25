# Session 12: The clock tree

After this session you know why a clock needs a tree of buffers, you can read its report, and you have seen a layout without one.

> **Before you start:** in a new terminal, type `cd ~/WORKSPACE/backend_design` and `source scripts/setup/env.sh`. You need the run `first` from session 1.

Until now, the clock was perfect. Its edge arrived at every flip-flop at the same moment. In step 5 it becomes a real signal with real wires.

## 1. Why a tree?

Our clock goes to 299 flip-flops and two RAMs, together 301 *sinks*. Each of them is a small capacitor, and so is every um of wire. One gate can't drive all that. The edge would need several ns to rise, and it would arrive at the far end much later than at the near end.

So the clock goes through several levels of buffers. Each buffer drives only a part of the sinks.

![A clock tree](images/clock_tree.svg)

*Fig. 1. The clock goes from one buffer to a few, and from there to the flip-flops.*

Two numbers describe a tree:

![Insertion delay and skew](images/skew.svg)

*Fig. 2. Each mark is the clock edge at one flip-flop.*

- The *insertion delay* is the time from the pin `clk` to a flip-flop.
- The *skew* is the difference between the first and the last flip-flop.

The skew matters most for the timing. A long insertion delay isn't a problem by itself, but every buffer on the way needs power, and it switches in each cycle.

> **Guess first:** 301 sinks, and one of our buffers can drive 20 to 40 of them. How many buffers do you expect? How many levels?

## 2. Build it

The commands are in `scripts/flow/5_clock.tcl`:

```tcl
set_ccopt_property buffer_cells   [list ${CELL}clkbuf_2 ${CELL}clkbuf_4 ${CELL}clkbuf_8]
set_ccopt_property inverter_cells [list ${CELL}clkinv_2 ${CELL}clkinv_4 ${CELL}clkinv_8]
set_ccopt_property target_max_trans 0.5
clock_opt_design -cts
```

The first two lines say which cells may be used. The library has special ones for the clock (`clkbuf`, `clkinv`). They rise and fall at the same speed, so the clock pulse keeps its width. `clkbuf_16` is not in the list, because such a strong cell needs a lot of current in one place. `target_max_trans` says that no clock edge may take longer than 0.5 ns.

Look at the report:

```bash
grep -A12 "Clock DAG stats" work/pnr/first/rpt/clock_tree.rpt
grep -A12 "Skew Group Summary" work/pnr/first/rpt/skew.rpt
```

There are 17 buffers with 209 square um, and 2936 um of wire. The second report has a line for each corner:

| Corner | First sink | Last sink | Skew |
|---|---|---|---|
| slow, hot | 0.262 ns | 0.342 ns | 0.080 ns |
| slow, cold | 0.272 ns | 0.368 ns | 0.096 ns |
| fast | 0.110 ns | 0.151 ns | 0.041 ns |

Our tree has only one level: `clk` drives all 17 buffers, and each of them drives about 18 sinks. That's possible because the block is small. A chip with a million flip-flops has 10 levels or more.

## 3. Look at it

```bash
pnr.sh open first 5
```

Hide everything and show only the clock nets. Type in the terminal:

```tcl
deselectAll
foreach n [concat clk [dbGet top.nets.name CTS_*]] { selectNet $n }
```

![The clock tree in the layout](images/clock.png)

*Fig. 3. The clock nets of `first`. All flip-flops are in the channel, but the RAMs get the clock at their edges.*

Now use the tool that Innovus has for this:

1. In the menu, choose `Clock > CCOpt Clock Tree Debugger`.
2. A window opens with the tree. The time goes from top to bottom.
3. Click on one of the green triangles. The buffer is highlighted in the layout, too.

![The clock tree debugger](images/ctd.png)

*Fig. 4. The tree in the debugger. Each red line is a group of flip-flops behind one buffer. The difference in height is the skew.*

## Exercise 1: without a tree

**What to do.** Run the flow without clock buffers. The pin `clk` then drives all 301 sinks directly.

**Before you run it, guess:** which gets worse, setup or hold?

**Run.**

```bash
pnr.sh run notree from=first:4 CLOCK_TREE=no
pnr.sh table first notree
```

The table looks fine. Don't believe it yet. Open the block and ask how the clock was calculated:

```bash
pnr.sh open notree
```

```tcl
report_clock_timing -type skew
```

All arrival times are 0. The command that builds the tree also tells Innovus to calculate the real clock from then on. We left this command out, so the clock is still perfect in all reports. Switch the real clock on and calculate again:

```tcl
set_interactive_constraint_modes func
set_propagated_clock [all_clocks]
timeDesign -postRoute -outDir real -prefix real
timeDesign -postRoute -hold -outDir real -prefix real
report_clock_timing -type skew
exit
```

`timeDesign` prints a lot. Look for the table with the line `WNS`: the number in the column `all` is the worst slack. `TNS` is the sum of all negative slacks, and `Violating Paths` counts the paths that fail. `reg2reg` are the paths between two flip-flops, `default` all others.

**Done when** you can explain the difference to somebody who has never heard of a clock tree.

<details>
<summary>Solution</summary>

```
run               setup ns   hold ns density %     wire um   cells    DRC
first                0.070     0.118    77.045  53475.3600    1619      0
notree               0.070     0.143    76.997  50388.0150    1596      0
```

With the real clock, the picture is different:

| | with a tree | without |
|---|---|---|
| skew (cold corner) | 0.096 ns | 0.294 ns |
| setup slack | 0.070 ns | -0.357 ns, 16 paths fail |
| hold slack | 0.118 ns | -0.016 ns, 1 path fails |

Both get worse. The flip-flops near the pin get the clock after 6 ps, the ones at the far end after 300 ps. A path from far to near loses this time for setup, and a path from near to far loses it for hold.

And this is still too optimistic. Our constraints don't say what drives the pin `clk`, so the calculation uses a perfect driver. A real one would need several ns to charge 2.6 mm of wire and 301 inputs.

There's a second lesson here. A clean report is only as good as its assumptions. "No violations" with a perfect clock means very little.

</details>

## Exercise 2: ask for less skew

**What to do.** The skew was 0.080 ns. Ask for at most 0.05 ns, and then allow 0.5 ns.

**Before you run it, guess:** what does Innovus do to make the skew smaller?

**Run.**

```bash
pnr.sh run again4 from=first:4
pnr.sh run skew50 from=first:4 TARGET_SKEW=0.05
pnr.sh run skew500 from=first:4 TARGET_SKEW=0.5
for n in again4 skew50 skew500; do echo "== $n"; grep "setup.late .*func" work/pnr/$n/rpt/skew.rpt | head -1; grep "^Buffers" work/pnr/$n/rpt/clock_tree.rpt; done
pnr.sh table again4 skew50 skew500
```

**Done when** you can say whether it's worth it.

<details>
<summary>Solution</summary>

```
run               setup ns   hold ns density %     wire um   cells    DRC
again4               0.052     0.109    77.033  53192.3750    1604      0
skew50               0.052     0.109    77.033  53192.3750    1604      0
skew500              0.040     0.109    77.032  53164.9900    1605      0
```

| | again4 | skew50 | skew500 |
|---|---|---|---|
| buffers | 14 | 14 | 14 |
| skew, slow corner | 0.087 ns | 0.087 ns | 0.088 ns |

The setting changes almost nothing. With 0.05 ns, the tree is exactly the same as without a setting, and the report has a star next to the number: `*0.050`. The line below the table explains it: `* - indicates that target was not met`. Innovus has tried, didn't find a better tree with the cells it may use, and went on. It isn't an error, and nobody tells you if you don't look.

With 0.5 ns it's similar. The tree already has much less skew than that, simply because it has only one level.

So a setting is a wish. Check in the report whether it came true. (And `again4` has 14 buffers where `first` had 17. That's the noise from session 10 again, so compare with `again4` and not with `first`.)

</details>

## What to remember

- Insertion delay: from the clock pin to a sink. Skew: the difference between sinks.
- Use the clock cells of the library, and limit the time of the edges.
- After this step the clock is real, and all timing numbers change.

Next: [Session 13, useful skew](04_useful_skew.md)
