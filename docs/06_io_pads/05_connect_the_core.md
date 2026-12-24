# Connect the core

After this guide you can trace a supply from the bond pad to a cell in the core, and you know which wires in a pad ring the router must not touch.

The ring stands around the core, but nothing connects the two yet. Open the chip after its power step:

```bash
scripts/chip/open.sh 1_power
```

## The way of the 1.8 V

Follow one supply from the outside to the inside:

1. The bond pad of `p_vccd1` is a chip pin with its own name, `pad_vccd1`.
2. Inside the pad cell, metal and the protection connect it to the rail `VCCD`.
3. The two yellow shapes on the inner edge of the pad, on met3, bring `VCCD` out to the core side.
4. Two wide straps on met3 lead from there to the ring around the core.
5. From the ring, stripes and rails lead to the cells, as in [the power guide](../03_place_and_route/03_power.md).

![The five steps from the bond pad to a cell](images/supply_way.svg)

*Fig. 1. The way of the 1.8 V: (1) bond pad, (2) rail in the pad cell, (3) pin on the inner edge, (4) strap on `met3`, (5) core ring, stripes and rails.*

Our own step here is number 4. We first tried `sroute`, the command that connected the RAM, and it left most pads open. So `floorplan.tcl` draws the straps itself:

```tcl
add_shape -net $net -layer met3 -rect $r -shape STRIPE -status ROUTED
```

and `editPowerVia` puts the vias where a strap crosses the core ring. Zoom in on one of them:

```tcl
zoomBox 270 180 370 265
```

![Two straps from the pad at the bottom to the core ring](images/straps.png)

Met1, met2 and met5 are hidden here. At the bottom are the two yellow pins of the pad. The straps lead up from them, and the orange squares are the vias to the ring. The ring itself is on met5. Each strap is 24 µm wide. The whole current of the core goes through them, so a normal wire would be far too thin.

## Pins on the bond pads

The chip needs pins, just as the core did. They go on the bond pads, on met5. `pad_nets.tcl` calculates their positions with a small procedure, `chipRect`. It takes a rectangle in the coordinates of the unrotated pad and turns it like the pad itself.

Each supply pad has a net of its own, for example `pad_vccd1`, and only the pad cell connects it to `VCCD`. This keeps the netlist honest: LVS can check that the pin is on the right pad.

## Signals

The router connects the signals like any other wires. Close the window and open the finished chip:

```bash
scripts/chip/open.sh 4_route
```

![Wires at the clock pad](images/clk_pad.png)

This is the clock pad, with its wires on the side of the core. Most of them are control pins, tied to 0 or 1.

Some of them are the loops from `TIE_HI_ESD` and `TIE_LO_ESD` to the `_H` pins, and they carry 3.3 V. Innovus knows no voltages. If one of these wires had a slow edge, it would add a buffer, and a 1.8 V buffer in a 3.3 V net would be destroyed. That is why `pnr.tcl` locks them before anything else happens:

```tcl
set hv [concat [dbGet top.nets.name p_*_hi -p] [dbGet top.nets.name p_*_lo -p]]
foreach n $hv { dbSet $n.dontTouch true }
```

Check that it worked. The command lists the cell of every pin on such a net. It should print the same pad four times, and nothing else:

```tcl
dbGet [dbGet top.nets.name p_clk_hi -p].instTerms.inst.name
```

## A message about the clock

The log has `ccopt_pro failed`, with the reason `6 routed out of 7 total`. The seventh clock net is `clk`, between the chip pin and its pad. The pin lies directly on the pad, so there is no wire to route. Innovus skips an optional tuning step because of this.

## Exercises

1. Which of the five steps on the way of the 1.8 V does LVS check?
2. The strap is 24 µm wide and about 50 µm long. Met3 has a resistance of about 0.047 Ω per square. How much does a strap have, and how much voltage does it lose at 10 mA?
3. Why do the `VDDIO` pads have no straps to the core?

<details>
<summary>Answers</summary>

1. All of them, as connections. LVS doesn't check whether they are wide enough. That takes an IR drop analysis, which we don't do.
2. 50 / 24 is about 2 squares, so about 0.1 Ω. At 10 mA that is 1 mV. Our core needs less than 1 mA.
3. Nothing in the core uses 3.3 V. `VDDIO` only goes around in the ring.

</details>

Next: [check the chip](06_check_the_chip.md)
