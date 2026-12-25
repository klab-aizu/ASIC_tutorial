# Session 16: Wires that disturb each other

After this session you know where the capacitance of a wire comes from, and why a signal can be late because of its neighbour.

> **Before you start:** in a new terminal, type `cd ~/WORKSPACE/backend_design` and `source scripts/setup/env.sh`. You need the run `first` from session 1.

## 1. The capacitance of a wire

Two pieces of metal with something between them form a capacitor. A wire has the wafer and other layers above and below it, and it has neighbours on its own layer.

![Capacitance to the neighbour](images/coupling.svg)

*Fig. 1. Two wires on the same layer, (a) close together and (b) three times as far apart.*

Look at the table that Innovus uses (session 2):

```bash
grep -A9 "^M3$" scripts/flow/sky130.captbl
```

This is `met2`. `Ctot` is the total for 1 um of wire, `Cc` the part to one neighbour, both in fF:

| Space | Total | To one neighbour | Share of both neighbours |
|---|---|---|---|
| 0.14 um | 0.289 | 0.113 | 78% |
| 0.42 um | 0.170 | 0.033 | 39% |
| 0.70 um | 0.157 | 0.014 | 18% |
| 1.26 um | 0.154 | 0.003 | 3% |

At the smallest distance, more than three quarters of the capacitance are between a wire and its neighbours. This is a problem of modern wires. They are higher than they are wide, so they stand next to each other like the plates of a capacitor.

## 2. Crosstalk

Now suppose that both wires switch at the same moment.

![A neighbour makes our signal slower](images/crosstalk.svg)

*Fig. 2. Our signal wants to rise. If the neighbour falls at the same time, it pulls our wire down for a moment, and the edge arrives later.*

- If the neighbour goes in the other direction, our signal gets slower. That's bad for setup.
- If it goes in the same direction, our signal gets faster. That's bad for hold.
- If our wire is quiet, the neighbour makes a small pulse on it, a *glitch*. If it's large enough, a flip-flop could store it.

The tool doesn't know when each signal switches. It calculates the earliest and the latest time for both, and if these times overlap, it assumes the worst case.

> **Guess first:** what can you do about crosstalk? Find at least three ways.

<details>
<summary>Answer</summary>

More space between the wires. A shorter common way. Another layer for one of them. A stronger gate for the victim. A quiet wire, for example a supply wire, between the two (this is called *shielding*). For clocks, the first and the last are common.

</details>

Our clock nets have twice the normal space to their neighbours. Innovus does this on its own. That's why the log says that 18 nets have extra spacing: `clk` and the 17 nets behind its buffers.

## 3. How large is it here?

The router tries to avoid long parallel wires when `-routeWithSiDriven` is true. *SI* means signal integrity. The timing calculation includes the crosstalk because of this line in step 6:

```tcl
setDelayCalMode -SIAware true
```

You can see the effect on the slowest path. In Innovus, calculate the timing with and without it:

```bash
pnr.sh open first
```

```tcl
setDelayCalMode -SIAware true
timeDesign -postRoute -outDir work_si -prefix with
timeDesign -postRoute -hold -outDir work_si -prefix with
setDelayCalMode -SIAware false
timeDesign -postRoute -outDir work_si -prefix without
timeDesign -postRoute -hold -outDir work_si -prefix without
exit
```

The slack is in the line `WNS` of each table, in the column `all`. We got 0.070 ns with crosstalk and 0.091 ns without it. So the neighbours cost 21 ps on this path. The hold slack is the same in both cases, 0.118 ns, because the critical hold path is a very short wire.

On a path of 10 ns, 21 ps are nothing. In a smaller process with closer wires, it can be 10% of the cycle.

## Exercise 1: a router that doesn't care

**What to do.** Route the block again, and tell the router to ignore crosstalk.

**Before you run it, guess:** will the wires be longer or shorter?

**Run.** This starts after step 5, so both runs have the same placement and the same clock tree.

```bash
pnr.sh run nosi from=first:5 SI=no
pnr.sh table first nosi
```

**Done when** you can explain the direction of the change, or explain why there is almost none.

<details>
<summary>Solution</summary>

```
run               setup ns   hold ns density %     wire um   cells    DRC
first                0.070     0.118    77.045  53475.3600    1619      0
nosi                 0.079     0.130    77.045  53303.7200    1619      0
```

The wires are 0.3% shorter, and the slack is even a bit better. So avoiding crosstalk didn't gain anything here. There's so much space that the wires rarely run close together for a long distance, and every detour costs something. In a crowded block it would be different.

Leave the option on anyway. It protects you from bad cases that you can't see in advance.

</details>

## Exercise 2: calculate it

**What to do.** Two wires run side by side for 200 um on `met2`, with a space of 0.14 um. There are no other neighbours. The victim is driven by a `nand2_1`, and its input needs 0.079 ns.

1. How much capacitance does the victim have to the wafer and to the neighbour?
2. If the neighbour switches in the other direction at the same time, the capacitance between them counts twice. How much does the gate see then?
3. Use the delay table from session 2. How much later is the edge? (The column for 0.0958 pF has the value 0.863 ns.)

**Done when** you have the extra delay in ns.

<details>
<summary>Hint</summary>

With only one neighbour, the wire has `Ctot` minus one `Cc`.

</details>

<details>
<summary>Solution</summary>

1. The table is for two neighbours: 0.289 - 2 · 0.113 = 0.063 fF per um go to the wafer and the other layers. With one neighbour the other side has a bit more, but we ignore that. So 200 um have 12.6 fF to the ground and 22.6 fF to the neighbour, together 35.2 fF.
2. 12.6 + 2 · 22.6 = 57.8 fF.
3. Between 0.0335 pF (0.342 ns) and 0.0958 pF (0.863 ns) the delay grows by 0.521 ns for 0.0623 pF. For 35.2 fF it is 0.342 + 0.521 · 0.0017 / 0.0623 = 0.356 ns. For 57.8 fF it is 0.342 + 0.521 · 0.0243 / 0.0623 = 0.545 ns. So the edge comes 0.19 ns later, half as much again.

</details>

## What to remember

- At the smallest distance, most of the capacitance is between neighbours.
- A neighbour that switches in the other direction makes a signal slower, in the same direction faster.
- Space is the simplest remedy.

Next: [Session 17, antennas](03_antenna.md)
