# Power

In this guide you build the metal that brings 1.8 V to every cell, and calculate how much voltage gets lost on the way.

## Say what belongs together

The netlist from synthesis has no power pins. Innovus has to know which pin belongs to which supply net:

```tcl
foreach p {VPWR VPB vccd1} { globalNetConnect VPWR -type pgpin -pin $p -inst * }
foreach p {VGND VNB vssd1} { globalNetConnect VGND -type pgpin -pin $p -inst * }
globalNetConnect VPWR -type tiehi
globalNetConnect VGND -type tielo
```

The standard cells call their supply pins `VPWR` and `VGND`. `VPB` and `VNB` are the wells. The RAM comes from another group and calls its pins `vccd1` and `vssd1`. Check that it got its supply:

```tcl
dbGet [dbGet top.insts.name u_ram -p].pgInstTerms.net.name
```

This must print `VGND VPWR`. We left out `vccd1` and `vssd1` once to see what happens. The command printed two empty names, so the RAM had no power. DRC reported no violations, and the connectivity report didn't mention the RAM at all. Ask this question yourself for every macro in your design.

## Ring, stripes and rails

```tcl
addRing -nets {VPWR VGND} -type core_rings -follow core -layer {top met5 bottom met5 left met4 right met4} -width 3 -spacing 2 -offset 3
addStripe -nets {VPWR VGND} -layer met4 -direction vertical -width 1.6 -spacing 1.6 -set_to_set_distance 40 -start_offset 10
addStripe -nets {VPWR VGND} -layer met5 -direction horizontal -width 1.6 -spacing 3.4 -set_to_set_distance 40 -start_offset 10
sroute -nets {VPWR VGND} -connect {corePin blockPin} -blockPin useLef -allowJogging 1 -allowLayerChange 1 -layerChangeRange {met1 met5}
```

Look at the window after each command.

| Command | Draws |
|---|---|
| `addRing` | a loop for each supply around the core |
| `addStripe` (met4) | vertical stripes. The RAM uses met4 inside, so they stop at its edge |
| `addStripe` (met5) | horizontal stripes over the whole chip, also across the RAM |
| `sroute` | thin met1 rails along every row, and the connection to the RAM |

![Power ring, stripes and cell rails](images/power.png)

The current comes in at the ring, spreads over the stripes, goes down through vias to the met1 rails, and reaches the cells. Zoom in where a stripe crosses a rail and look at the stack of vias.

White crosses at the sides of the RAM mark the ends of the met1 rails, which stop at the halo. They are harmless.

## Calculate the voltage drop

Metal has a resistance, so the voltage at a cell is lower than at the edge of the chip. A lower voltage makes the cells slower. Is our grid good enough?

![The way of the current, and the voltage on the way](images/power_path.svg)

*Fig. 1. (a) The way of the supply current from the ring to a cell. (b) The supply voltage falls along this way.*

Start with a case that is worse than reality: the whole current goes through one met5 stripe, from one end to the other.

1. The current is the power divided by the voltage. PrimeTime will later give 1.38 mW, so 1.38 mW / 1.8 V = 0.77 mA.
2. The stripe is 560 um long and 1.6 um wide, so it has 560 / 1.6 = 350 squares. With 0.0285 ohm each, the resistance is 10 ohm.
3. The drop is 0.77 mA x 10 ohm = 7.7 mV.

That is 0.4% of 1.8 V. A common limit is 5%, and in reality many stripes share the current. Our power grid is much stronger than needed, which costs nothing here because the upper layers are empty anyway.

This is an average. When many flip-flops switch at the same moment, the current is much higher for a short time. Larger chips need a special tool for that analysis.

## Pins for the supply

The chip needs a pin for each supply, or the final checks can't know where the power comes in. This puts one on the longest met5 wire of each net:

```tcl
foreach net {VPWR VGND} {
  set best 0
  foreach w [dbGet [dbGet top.nets.name $net -p].sWires] {
    if {[dbGet $w.layer.name] ne "met5"} continue
    lassign [lindex [dbGet $w.box] 0] x1 y1 x2 y2
    if {$x2 - $x1 > $best} { set best [expr {$x2 - $x1}]; set box [list $x1 $y1 $x2 $y2] }
  }
  createPGPin $net -net $net -geom met5 {*}$box
}
saveDesign db/2_power.enc
```

## Exercises

1. Repeat the calculation for a chip that uses 500 mW with the same single stripe. What would you change?
2. Why are the stripes not on met1 and met2?
3. The met1 rails are thin, and in our design they don't cross the RAM. What limits the drop along a rail?

<details>
<summary>Answers</summary>

1. 500 mW / 1.8 V = 278 mA, and 278 mA x 10 ohm = 2.8 V. That is more than the supply itself, so it can't work. You need many wide stripes in parallel. 60 pairs of them, each 3 um wide, would bring it into a reasonable range.
2. Met1 and met2 have more than four times the resistance of met5, and the signal wires need them.
3. The distance to the next met4 stripe. They are 40 um apart, so a cell is never more than about 20 um away from one in the logic area.

</details>

Next: [placement](04_placement.md)
