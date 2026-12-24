# The clock tree

After this guide you can read a skew report, and explain why some paths can fail at any clock speed.

## Why a tree

The clock goes to 141 pins: 140 flip-flops and the RAM. One buffer can't drive all of them with a sharp edge, and the wires have different lengths. So we build a tree. One wire feeds several buffers, and each of them feeds a group of flip-flops.

Two numbers describe the result:

- the insertion delay, the time from the clock pin to a flip-flop
- the skew, the difference between the earliest and the latest flip-flop

A long insertion delay isn't a problem in itself, because it moves launch and capture by the same amount. Skew matters, since it makes one cycle longer for some paths and shorter for others.

![The clock tree, and the arrival of the clock at the flip-flops](images/clock_skew.svg)

*Fig. 1. (a) Principle of the clock tree. Our design has ten buffers for 140 flip-flops and the RAM. (b) Arrival times of the clock in the slow corner.*

## Build it

```tcl
set_ccopt_property buffer_cells   [list ${CELL}clkbuf_2 ${CELL}clkbuf_4 ${CELL}clkbuf_8]
set_ccopt_property inverter_cells [list ${CELL}clkinv_2 ${CELL}clkinv_4 ${CELL}clkinv_8]
set_ccopt_property target_max_trans 0.5
set_ccopt_property update_io_latency false
clock_opt_design
```

The library has special clock buffers. They take the same time for a rising and a falling edge, so the clock keeps its shape. `target_max_trans` asks for edges of 0.5 ns or faster.

The line with `update_io_latency` keeps Innovus from moving the start of the clock. Without it, the slack of the RAM path comes out too good.

```tcl
deselectAll
foreach n [concat clk [dbGet top.nets.name CTS_*]] { selectNet $n }
```

![Clock nets highlighted in white below the RAM](images/clock_tree.png)

The clock enters on the left and runs down to the cells. Innovus can also draw the tree as a diagram:

```tcl
deselectAll
ctd_win
```

![The clock tree debugger](images/ctd.png)

The vertical axis is time, with 0 at the top. The green marker at the top is the clock pin, and the small triangles below it are the ten buffers. Each red group at the bottom is the flip-flops of one buffer. The flatter this bottom line is, the smaller the skew. One red mark on the left hangs lower than all others. Click it to see its name.

## Read the report

```tcl
report_ccopt_skew_groups > rpt/skew.rpt
```

| View | Earliest | Latest | Skew |
|---|---|---|---|
| slow | 0.254 ns | 0.292 ns | 0.038 ns |
| fast | 0.110 ns | 0.124 ns | 0.014 ns |

Ten buffers do this. A skew of 0.038 ns is tiny next to our period of 20 ns. The low red mark in the diagram is the RAM. It is the latest one in the slow corner, because its clock pin is the farthest from its buffer, about 127 um.

## Setup with a real clock

The slack formula from the [constraints guide](../02_synthesis/02_constraints.md) now gets two more terms, the arrival of the clock at the start and at the end:

```
setup slack = period + capture clock - setup time - uncertainty - (launch clock + path delay)
```

```tcl
timeDesign -postCTS -outDir rpt -prefix cts
```

For the RAM path, the launch comes 0.274 ns later and the capture 0.267 ns later. They nearly cancel, and the slack hardly moves: 7.814 ns.

## Hold

Now hold can be checked for the first time:

```tcl
optDesign -postCTS
optDesign -postCTS -hold
timeDesign -postCTS -hold -outDir rpt -prefix cts
```

```
hold slack = launch clock + path delay - capture clock - hold time - uncertainty
```

The period isn't in this formula. If a path fails hold, a slower clock doesn't help, and the finished chip doesn't work at any speed. That is why hold always gets checked in the fast corner, where delays are shortest.

The tightest path in our design is a familiar one, from `s1` to `s2` in the receiver. These are the two flip-flops that catch `rxd`, and there is no gate between them. With the numbers from the finished layout:

| | ns |
|---|---|
| clock arrives at `s1` | 0.115 |
| delay of `s1` and the wire | + 0.250 |
| clock arrives at `s2` | - 0.118 |
| hold time of `s2` | + 0.010 |
| uncertainty | - 0.100 |
| slack | 0.158 |

The hold time is negative here, which is normal for some flip-flops and helps us. The sum gives 0.157, and the rest is rounding.

![The race between the new data and the clock](images/hold_race.svg)

*Fig. 2. Hold check from `s1` to `s2` with the numbers of the finished layout, in nanoseconds. The old data must stay until the end of the hatched time, which is the hold time and the uncertainty.*

If the slack were negative, `optDesign -hold` would put delay cells into the path. In [guide 8](08_experiments.md) you force it to do that.

```tcl
saveDesign db/4_cts.enc
```

## Exercises

1. A path from flip-flop A to B has a delay of 0.3 ns. The clock reaches A at 0.2 ns and B at 0.5 ns. The hold time is 0.05 ns and the uncertainty 0.1 ns. Does it work?
2. In the same case, is the late clock at B good or bad for setup?
3. Find `u_ram/clk0` in `skew.rpt`. How many buffers does the clock pass on its way there?

<details>
<summary>Answers</summary>

1. 0.2 + 0.3 - 0.5 - 0.05 - 0.1 = -0.15 ns. It fails, and it needs at least 0.15 ns of extra delay.
2. Good. B captures 0.3 ns later than A launches, so the path has 0.3 ns more time. Tools sometimes do this on purpose and call it useful skew.
3. One. Each path in the report lists the cells it passes. The clock goes to the buffers directly, and each buffer drives its group.

</details>

Next: [routing](06_routing.md)
