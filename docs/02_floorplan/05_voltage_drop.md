# Session 9: The voltage drop

After this session you can calculate how much voltage gets lost on the way to a gate, and you can change a grid until the loss is small enough.

> **Before you start:** in a new terminal, type `cd ~/WORKSPACE/backend_design` and `source scripts/setup/env.sh`. You need the run `first` from session 1.

Every wire has a resistance. When current flows through it, the voltage at its end is lower than at its beginning. A gate with a lower voltage is slower. If the drop is too large, a circuit that passed all timing checks fails on the real chip.

![The way of the current](images/power_path.svg)

*Fig. 1. (a) The current flows from the wide wires at the top down to the gates. (b) On each part of the way, a bit of the voltage is lost.*

A common limit is 5% of the supply for `VPWR` and `VGND` together. At 1.8 V, that's 90 mV.

## 1. Calculate it by hand

You need Ohm's law and the squares from session 2.

Our block needs 6.3 mW in the slow corner at 1.6 V (you find this number in `work/pnr/first/rpt/power.rpt`, in the line `Total Power`). That's a current of 6.3 / 1.6 = 3.9 mA.

Suppose all of it flows through one single stripe on `met5`, 1.6 um wide and 540 um long:

1. Squares: 540 / 1.6 = 338
2. Resistance: 338 · 0.0285 = 9.6 ohm
3. Voltage: 9.6 ohm · 3.9 mA = 37 mV

That's too pessimistic, because we have many stripes, and because the current gets less along the way as the gates take their share. But it shows the size of the problem. With 100 times the current it would be 3.7 V, more than the supply.

> **Guess first:** our grid has a pair of stripes every 40 um in both directions. Will the real drop be nearer to 10 mV, 1 mV, or 0.1 mV?

## 2. Calculate it properly

A real grid has thousands of resistors. The script `ir_drop.sh` reads all supply wires and the power of each cell from a run, builds a network from them, and solves it:

```bash
ir_drop.sh first
```

```
VPWR: 8165 resistors, 7256 points, total current 3.91 mA
  worst on met5:   4.74 mV at (52, 947)
  worst on met4:   4.74 mV at (27, 947)
  worst on met1:   4.74 mV at (37, 946)
  u_ram_w:   4.74 mV
  u_ram_x:   2.33 mV
VGND: 8151 resistors, 7242 points, total current 3.91 mA
  worst on met5:   4.44 mV at (48, 952)
  worst on met4:   4.44 mV at (30, 952)
  worst on met1:   4.49 mV at (243, 459)
  u_ram_w:   4.44 mV
  u_ram_x:   1.79 mV
```

There's one line for each layer with the worst place on it, and one for each RAM. Coordinates are in um.

In companies, this is done with Voltus or RedHawk. Our script is much simpler. It uses the average current, so it doesn't see the short peaks after each clock edge, and it treats a stack of vias as a single resistor. To compare two grids, that's enough.

Is the answer near your guess? Most of the drop doesn't come from the stripes. Try the same calculation with a different feed:

```bash
ir_drop.sh first feed=ring
```

Now the current comes in at all points of the ring, instead of at one pin. The drop falls from 4.7 to 0.8 mV. So the weak point of this grid is the pin, and the way from there to the ring. The upper RAM needs a third of all the current and is far away from it. In a real chip, a block gets its supply from above at many places.

## Exercise 1: a thinner grid

**What to do.** Supply wires take space that signals could use. Find out how many of them you can leave out. Make grids with a distance of 100 and 200 um, and compare the voltage drop and the length of the signal wires.

**Before you run it, guess:** the distance goes from 40 to 200 um, so there is a fifth of the stripes. Will the drop be five times as large?

**Run.**

```bash
pnr.sh run wide100 from=first:2 STRIPE_M4=100 STRIPE_M5=100
pnr.sh run wide200 from=first:2 STRIPE_M4=200 STRIPE_M5=200
pnr.sh table first wide100 wide200
for n in first wide100 wide200; do ir_drop.sh $n; ir_drop.sh $n feed=ring; done
```

**Done when** you have a table with the drop for both kinds of feed, and a recommendation.

<details>
<summary>Solution</summary>

The worst drop on `met1`, in mV:

| Distance of the stripes | feed at the pin, VPWR / VGND | feed at the ring, VPWR / VGND | Signal wires |
|---|---|---|---|
| 40 um | 4.74 / 4.49 | 0.78 / 0.81 | 53.5 mm |
| 100 um | 7.04 / 6.11 | 1.40 / 1.41 | 51.6 mm |
| 200 um | 10.43 / 8.89 | 1.83 / 1.94 | 52.0 mm |

With a fifth of the stripes, the drop is only a bit more than twice as large. A part of the way, the pin and the ring, is the same in all three grids, and the current finds other ways through the `met1` rails.

The signal wires don't get noticeably shorter. This block has so much space that nobody needs the tracks. Even 10 mV are far below the limit of 45 mV, so all three grids are good enough. Keep the 40 um anyway: they cost nothing here, and our calculation doesn't contain the short peaks of the current.

</details>

## Exercise 2: what if it needs more?

**What to do.** Another team wants to use your grid for a circuit of the same size that needs 200 mW. Decide whether it's good enough, without running any tool.

**Rules.** The drop on `VPWR` may be at most 45 mV, which is half of the 5%.

**Before you calculate:** the resistors don't change. What does the drop depend on?

**Done when** you have a number for the feed at one pin and one for the feed at the ring, and a decision for each.

<details>
<summary>Hint</summary>

If the current doubles, every voltage in the network doubles.

</details>

<details>
<summary>Solution</summary>

200 mW are 32 times our 6.3 mW. With the feed at one pin, the drop is 4.7 · 32 = 150 mV, which is far too much. With the feed at the ring it's 0.8 · 32 = 26 mV, and that's fine. So the grid is good enough, but one pin isn't. The other team needs more supply pins.

This works only if the current is distributed in the same way as in our circuit. If all of the 200 mW are used in one corner, they have to calculate again.

</details>

## What to remember

- Drop = current · resistance. Resistance = squares · ohm per square.
- The weakest part is often where the current comes in.
- A lower voltage makes gates slower. The timing check doesn't know about it, unless you tell it.

Next: [Session 10, placement](../03_place_and_clock/01_placement.md)
