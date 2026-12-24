# Routing

In this guide the wires get drawn. You follow one of them through the layers and calculate what it does to the timing.

```tcl
setNanoRouteMode -routeWithTimingDriven true -routeWithSiDriven true
setNanoRouteMode -routeAntennaCellName ${CELL}diode_2 -routeInsertAntennaDiode true
routeDesign
```

The router works in two passes. Global routing decides roughly which way each wire goes, tile by tile. Detailed routing then draws the exact shapes on the tracks and repairs violations until none are left. The output in the terminal shows the number of violations after each pass going down to 0.

![Global routing and detailed routing](images/routing_steps.svg)

*Fig. 1. (a) Global routing chooses the tiles for a net. (b) Detailed routing draws the wires on the tracks: horizontal on `met1`, vertical on `met2`, black squares are vias.*

![Finished layout](images/routed.png)

![Routed cells below the RAM](images/routed_zoom.png)

## Follow one wire

The slowest path starts at the RAM output `dout0[6]`. Look at the wire that leaves it:

```tcl
deselectAll
selectNet {ram_dout[6]}
zoomSelected
```

![One net from the RAM to its first gate](images/one_net.png)

How long is it on each layer?

```tcl
set n [dbGet top.nets.name {ram_dout[6]} -p]
foreach l {met1 met2 met3 met4 met5} {
  set s 0
  foreach w [dbGet [dbGet $n.wires.layer.name $l -p2] -e] { set s [expr {$s + [dbGet $w.length]}] }
  puts "$l $s um"
}
```

We get 20.46 um on met4, 1.61 um on met3 and 13.71 um on met2, about 36 um in total. The wire leaves the RAM on met4, goes down, moves a little to the side on met3, and continues down on met2 to the gate.

## What the wire does to the timing

A wire has a resistance and a capacitance. Calculate both for this one:

| Layer | Length / width | Resistance |
|---|---|---|
| met4 | 20.46 / 0.30 = 68 squares | x 0.047 = 3.2 ohm |
| met3 | 1.61 / 0.30 = 5 squares | x 0.047 = 0.3 ohm |
| met2 | 13.71 / 0.14 = 98 squares | x 0.125 = 12.2 ohm |

With the vias it is roughly 30 ohm. Innovus extracts a capacitance of 5.7 fF for this net. Resistance times capacitance gives 30 ohm x 5.7 fF = 0.17 ps, or 0.00017 ns. That is far below the delay of a single gate.

![The wire of ram_dout[6], and the resistor and capacitor that stand for it](images/wire_rc.svg)

*Fig. 2. The wire of `ram_dout[6]`: (a) its parts, (b) the model for the timing analysis.*

So does the wire not matter? It does, through its capacitance. The cell that drives the wire has to charge it, and you know from the [delay table](../02_synthesis/04_read_timing.md) that more load means more delay. In a small block, wires slow down the cells that drive them. Only on wires of a millimetre or more does the resistance become important, and then you add buffers along the way.

## Antennas

During manufacturing, a wire is etched while its upper layers don't exist yet. It can collect charge like an antenna. If it is connected to a transistor gate and to nothing else, the charge can break through the thin gate oxide.

The router avoids this by changing to a higher layer near the gate, or by adding a diode that lets the charge flow off. We allowed it to add diodes. This design didn't need any.

![How charge reaches a gate, and two ways to prevent it](images/antenna.svg)

*Fig. 3. (a) During the etching of `met2`, charge from the long wire flows through the thin gate oxide. (b) With a bridge on `met3`, which is made later, the long part is not connected to the gate yet. (c) A diode leads the charge into the silicon.*

## Finish

```tcl
setAnalysisMode -analysisType onChipVariation -cppr both
optDesign -postRoute -setup -hold
addFiller -cell [list ${CELL}fill_8 ${CELL}fill_4 ${CELL}fill_2 ${CELL}fill_1] -prefix FILL
ecoRoute
saveDesign db/5_route.enc
```

With real wires the timing changes a little, so `optDesign` runs once more. `addFiller` closes the gaps between the cells, so that the wells and the supply rails continue through every row. `ecoRoute` repairs what the last changes may have broken.

## Exercises

1. Compare the wire of `ram_dout[6]` with `rst_n`. Which layers does the long one use, and why?
2. Calculate the capacitance of the 20.46 um on met4. The technology LEF gives 8.4e-6 pF per square micron for the area and 36.7e-6 pF per micron for each edge.
3. No signal wire uses met5, although we allowed it. Why?

<details>
<summary>Answers</summary>

1. In our finished layout `rst_n` has 96 um on met1, 223 um on met2 and 59 um on met3. It runs from the pin on the left edge down to the cells, and met2 is a vertical layer. The wire from the RAM starts on met4 because that is where the RAM has its pin.
2. Area: 20.46 x 0.30 x 8.4e-6 = 0.00005 pF. Edges: 2 x (20.46 + 0.30) x 36.7e-6 = 0.0015 pF. Together about 1.6 fF. The rest of the 5.7 fF comes from the other layers and from neighbouring wires. The edges are far more important than the area, because the wire is so narrow.
3. Its wires are 1.6 um wide with a pitch of 3.4 um, so there is room for very few, and our wires are too short to gain anything from it. We use it for power.

</details>

Next: [check the result](07_check.md)
