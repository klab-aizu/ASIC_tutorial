# Session 10: Placement

After this session you know how Innovus finds a place for every gate, you can read a map of the crowded areas, and you know what to do when there isn't enough room for the wires.

> **Before you start:** in a new terminal, type `cd ~/WORKSPACE/backend_design` and `source scripts/setup/env.sh`. You need the run `first` from session 1.

## 1. What is a good place?

There are about 1500 gates and 50,000 sites in the free area. Which gate goes where? The main goal is short wires. A gate should stand close to the gates it's connected to. Short wires have less capacitance, so the circuit is faster and needs less power, and the router has less to do.

![Three phases of placement](images/place_steps.svg)

*Fig. 1. (a) The gates are spread over the area, and they may overlap. (b) Each one moves into a row, to the nearest free site. (c) Neighbours change places as long as the wires get shorter.*

One command does all this:

```tcl
place_opt_design
```

The second half of its name, `opt`, says that it also repairs the timing. It works in rounds: place, calculate the timing, make gates stronger or add buffers, and place again. So step 4 doesn't only move the gates, it changes the netlist, too. The function stays the same.

## 2. Look at the result

```bash
pnr.sh open first 4
```

The number at the end is the step. You see the block before the clock tree and before the real wires.

![The placed cells](images/placed.png)

*Fig. 2. After step 4, with all gates selected. They collect in the left part of the channel, between the pins of the block and the pins of the RAMs.*

1. Hide the supply wires, so that you see the gates better. Type in the terminal:

   ```tcl
   foreach l {met1 met2 met3 met4 met5} { setLayerPreference $l -isVisible 0 }
   ```

2. Where are the flip-flops that store the numbers from the RAM?

   ```tcl
   deselectAll
   selectInst qx_reg*
   selectInst qw_reg*
   ```

   They're highlighted now. Are they close to the RAMs?
3. Do the same with the adder at the end of the calculation: `deselectAll`, then `selectInst s_reg*`.

> **Guess first:** nobody told Innovus that these flip-flops belong together. How does it know?

<details>
<summary>Answer</summary>

It doesn't. It only sees which gates are connected. But flip-flops of the same register are connected to similar things, so they end up near each other. The structure of your Verilog code becomes visible in the layout.

</details>

## 3. Is there room for the wires?

Innovus divides the area into small squares, and it knows how many wires fit through each side of a square. Then it plans a rough way for each net and counts.

![A map of the wires](images/congestion.svg)

*Fig. 3. Used and available tracks. In one square, 12 wires want to go through 10 tracks. This is called an overflow.*

Ask for the result in the terminal:

```tcl
reportCongestion -overflow -hotSpot
```

```
Usage: (3.9%H 4.0%V) = (3.217e+04um 2.396e+04um) = (11826 8807)
Overflow: 0 = 0 (0.00% H) + 0 (0.00% V)
...
[hotspot] +------------+---------------+---------------+
[hotspot] |            |   max hotspot | total hotspot |
[hotspot] +------------+---------------+---------------+
[hotspot] | normalized |          0.00 |          0.00 |
[hotspot] +------------+---------------+---------------+
```

The overflow is the part of the squares that have too many wires, for horizontal and vertical wires. A bit of overflow isn't a problem, because the detailed router finds a way around. As a rule of thumb, more than 1% means trouble. A *hot spot* is a place where many full squares are next to each other.

There are three ways to get rid of a hot spot:

1. **Spread the gates.** `MAX_DENSITY` limits how full any place may be.
2. **Let the tool work harder on it.** `CONGESTION=high` gives the wires more weight against the timing.
3. **Change the floorplan.** If a channel is too narrow, options 1 and 2 only move the problem to another place.

## Exercise 1: dense or loose

**What to do.** Let Innovus fill every place by at most 50%, and compare the result with `first`.

**Before you run it, guess:** the gates stand further apart. Will the wires be longer?

**Run.** Start a second run as well, `again3`, which changes nothing at all:

```bash
pnr.sh run again3 from=first:3
pnr.sh run dens50 from=first:3 MAX_DENSITY=0.5
pnr.sh table first again3 dens50
```

**Done when** you can explain the change of the wire length.

<details>
<summary>Solution</summary>

```
run               setup ns   hold ns density %     wire um   cells    DRC
first                0.070     0.118    77.045  53475.3600    1619      0
again3               0.077     0.145    77.025  52452.3100    1606      0
dens50               0.044     0.132    77.036  54879.8200    1620      0
```

Compared with `again3`, the wires of `dens50` are 5% longer, because the gates stand further apart. That's what you'd expect. It doesn't gain anything, because there was no crowded place to begin with.

But look at the first two lines. `again3` has the same settings as `first`, and still the result is different: 7 ps in the setup slack, 27 ps in the hold slack, 2% in the wire length. It has started from a saved file instead of running through, and that's enough to send the placement on another way.

So every result has some noise. If a setting changes the slack by 20 ps, you've learned nothing. Remember this for all other experiments in this course, and in your work: run the unchanged version twice before you believe in a small improvement.

</details>

## Exercise 2: find the critical place

**What to do.** In session 5 you made the block lower and lower. The run `h870` was clean, `h845` wasn't. Find out where it gets crowded.

**Before you look, guess:** will the crowded places be in the middle of the channel, or somewhere else?

**Run.** The router writes the coordinates of the worst places into the log. Look at the first list of each run:

```bash
for n in first h870 h845; do
  echo "== $n"
  grep "Overflow after GR" work/pnr/$n/run.out | sed -n 2p
  grep -A9 -m1 "top .* congestion hotspot bounding" work/pnr/$n/run.out | cut -c1-75
done
```

`hotspot bbox` are the left, lower, right and upper edges of a crowded place, and the score says how bad it is. Compare the places with the floorplan. The RAMs go from x = 46 to x = 526 um.

**Done when** you can say which wires go through these places, and why they are there.

<details>
<summary>Hint</summary>

Open `h845` and type `zoomBox x1 y1 x2 y2` with the numbers from the list. If you didn't run `h845`, `h870` will do.

</details>

<details>
<summary>Solution</summary>

| Run | Overflow, horizontal and vertical | Worst place |
|---|---|---|
| `first` | 0.02% and 0.02% | a single small one |
| `h870` | 0.03% and 0.04% | (394, 416) to (438, 459), in the channel, with a score of 0.26 |
| `h845` | 0.97% and 1.83% | (525, 416) to (568, 459), with a score of 12.59 |

The worst place of `h845` isn't in the channel. It's at the right side, between the RAM and the edge of the block, and the next ones are there, too, or at the left side. No gate stands there. These are wires that didn't fit into the channel any more. They leave it and go around the RAMs.

That explains the wire length in session 5, too: it jumped from 77 to 305 mm. Below 1% the router copes with it. `h845` is above, and it failed.

</details>

## What to remember

- Placement makes wires short. Everything else follows from that.
- `place_opt_design` also changes gates and adds buffers.
- Overflow tells you early whether the router will have a problem.
- A hot spot next to a RAM is usually a question of the floorplan.

Next: [Session 11, timing](02_timing.md)
