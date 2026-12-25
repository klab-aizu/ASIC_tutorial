# Experiments

You have now made one layout, with decisions that somebody else took. In this guide you change one decision at a time and measure what it does.

The script `scripts/innovus/experiment.sh` repeats the whole flow with one change:

```bash
scripts/innovus/experiment.sh
```

```
ram_bottom   RAM at the bottom edge, its pins face the edge
ram_flipped  RAM at the bottom edge, turned over so that its pins face the logic
tight        a smaller core: only 8 rows of cells below the RAM
too_small    an even smaller core: only 4 rows below the RAM
hold_margin  hold uncertainty 0.40 ns, was 0.10
fast_clock   a clock period of 4 ns, was 20
```

Write down what you expect from each one before you go on. Then run a few. Each takes 3 to 4 minutes, and up to three run at the same time.

```bash
scripts/innovus/experiment.sh ram_bottom ram_flipped tight
scripts/innovus/experiment.sh table
```

These are our results:

| Experiment | Setup slack (ns) | Hold slack (ns) | Wire (um) | Logic cells | DRC |
|---|---|---|---|---|---|
| normal | 7.800 | 0.158 | 19,788 | 499 | 0 |
| `ram_bottom` | 5.852 | 0.153 | 49,095 | 599 | 0 |
| `ram_flipped` | 7.876 | 0.142 | 19,654 | 497 | 0 |
| `tight` | 7.827 | 0.139 | 21,622 | 491 | 0 |
| `too_small` | -2.752 | 0.149 | 81,454 | 475 | 421 |
| `hold_margin` | 7.817 | -0.000 | 20,223 | 609 | 0 |
| `fast_clock` | -0.009 | 0.164 | 20,851 | 529 | 0 |

![The normal layout and four of the experiments, with slack and wire length](images/experiments.svg)

*Fig. 1. Floorplans of the experiments with their setup slack and the total length of the wires. The black squares are the data pins of the RAM, and the hatched areas are the cells.*

The drawing has only the experiments with another floorplan.

## A RAM that looks the wrong way

In `ram_bottom` the data pins of the RAM point at the edge of the chip, where there is no room for cells. The layout needs 2.5 times as much wire and 100 more cells. 84 of them are buffers for the long wires. The slack drops by almost 2 ns.

![The RAM pins face the bottom edge](images/exp_ram_bottom.png)

The logic moved to the left side, next to the pins of the chip. The white wires are the data outputs of the RAM. All of them squeeze through the narrow gap at the bottom, and other wires run up the right side. Open the result yourself with `scripts/innovus/experiment.sh open ram_bottom`. In the timing report of the worst path, one small buffer (`clkbuf_1`) takes 2.0 ns, because it has a long wire to charge.

`ram_flipped` puts the RAM at the same place, but mirrored (`MX`), so its pins face the logic. All the numbers are as good as in the normal layout. The direction of the pins mattered, and the position didn't.

DRC is clean in both cases. No check tells you that a floorplan is bad. You only notice when you compare.

## How small can it be

The normal core uses 10% of the space for cells, which looks like a waste. `tight` makes the core 16% smaller. The density goes up to 35%, and nothing gets worse apart from a little more wire. For a real chip we would take this one.

`too_small` goes further, and only 4 rows are left below the RAM. Look at what Innovus said:

```bash
grep -E "Placement Density:|number of violations" work/pnr_exp/too_small/run.out
```

The cells need more space than there is, 102.5%. Optimization squeezed them in at 98.8%, but then the estimate showed an overflow of 6.3% for horizontal wires. The router started with more than 600 violations and got stuck at about 330. Without a limit it goes on for a long time, so the script stops it after 8 rounds.

![Violations in a core that is too small](images/exp_too_small.png)

The white marks are the violations, mostly shorts and wires that are too close. Wires had to take long detours, so the layout has four times as much wire, and the timing fails by 2.75 ns.

The warning came at placement, long before the router started. If you see numbers like these, stop and change the floorplan. More routing won't help.

## Forcing hold repairs

`hold_margin` asks for 0.40 ns of extra safety on every hold path, where we normally ask for 0.10. Many short paths no longer meet it, so Innovus adds delay. We get 110 more cells, among them 22 delay gates called `dlygate4sd2_1`. The setup slack doesn't suffer, because the delay goes into short paths and the slowest path is a different one.

The final hold slack prints as `-0.000`, with one violating path. It misses by less than a picosecond. The tool still counts it as a violation, and so should you: run `optDesign -postRoute -hold` once more, or ask for a little less margin.

Too much margin costs area and power. That is why you don't simply choose a very large number.

## A clock of 4 ns

In the [clock speed guide](../02_synthesis/05_clock_speed.md), synthesis reached 4 ns with 0.002 ns to spare. After layout, the slack is -0.009 ns and two paths fail.

Synthesis had to estimate the wires and the clock. The layout has real ones. The worst path also changed. With 20 ns it started at the RAM. Now it goes from the receiver register `rx_data[2]` through the comparison logic in the controller.

You could repair 9 ps with another round of optimization. The better habit is to give synthesis a target that is 5 to 10% faster than you need.

## Exercises

1. Which experiment would you choose for a real chip, and why?
2. Make your own: a core as in `tight`, with the RAM mirrored at the bottom. Which numbers do you have to change in the two lines `floorPlan` and `placeInstance`? Copy the script of `tight` (you have to run this experiment first), change it, and run it:

   ```bash
   mkdir -p work/pnr_exp/mine
   cp work/pnr_exp/tight/pnr.tcl work/pnr_exp/mine
   gedit work/pnr_exp/mine/pnr.tcl
   scripts/innovus/experiment.sh own mine
   ```

   The table at the end now has a line `mine`.
3. Find the smallest core that still routes without violations. Start between `tight` and `too_small`, with a folder of its own for each size, as in exercise 2.

<details>
<summary>Answers</summary>

1. `tight`. It has the same timing in a smaller area, and a smaller chip is cheaper.
2. The core stays `520 432`, and the RAM goes to `40 20 MX`. The free rows are now above it. We get a setup slack of 7.707 ns, a hold slack of 0.144 ns, 21,284 um of wire and no violations.
3. This has no single right answer. Change the height in steps of 2.72 um, one row, and look at the density after placement and at the overflow. With one row more or less you can see the point where the router starts to struggle.

</details>

Next: [simulate the finished netlist](../04_verification/01_gate_simulation.md)
