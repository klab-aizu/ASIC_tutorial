# Floorplan

In this guide you choose the size of the chip and place the RAM. These two decisions affect everything that follows, and no later step repairs a bad one.

## How large must it be

Add up what has to fit:

- the RAM: 479.78 x 397.5 um, about 190,700 square microns
- all our cells together: about 6,000 square microns

The RAM is 30 times larger than the logic, so its shape decides the size. We take a core of 560 x 480 um. That leaves a strip of about 80 um on the left and below the RAM.

```tcl
floorPlan -site unithd -s 560 480 16 16 16 16
```

The four 16s are the distance from the core to the edge of the chip, and the power ring goes there. Press `f` in the window to fit the chip.

The utilization says how much of the available space is used. If you count everything, it is (190,700 + 6,000) / 268,800 = 73%. For the logic you should only count the area where cells can go. After the blocked areas around the RAM, 61,600 square microns are left, and the cells fill 10% of that. Typical designs aim for 60 to 80%, because the router needs some room too. Ours is so empty only because of the RAM.

## Place the RAM

Before you type a position, find out where the pins of the RAM are. The bits of `dout0` and `din0` are on its bottom edge. The logic that talks to them should be close, so the RAM goes to the top and the logic below it.

```tcl
placeInstance u_ram 80 95 R0 -fixed
addHaloToBlock 8 8 8 8 u_ram
```

`R0` means not rotated. `-fixed` stops later steps from moving it. The halo is a border of 8 um where no cells may go, so that wires can reach the pins.

![Our floorplan with its dimensions](images/floorplan_dims.svg)

*Fig. 1. Dimensions of the floorplan in micrometres. The hatched halo around the RAM is free of cells. The power ring lies between the core and the chip edge.*

```tcl
editPin -pin {clk rst_n rxd txd} -side Left -layer met3 -spreadType center -spacing 20 -fixedPin 1 -snap TRACK
```

This puts our four pins on the left side. They are on met3 because it is a horizontal layer, and a wire that enters from the left runs horizontally.

![Floorplan with the RAM and the empty cell rows](images/floorplan.png)

This picture shows the finished floorplan. The small yellow squares on the edge of the RAM are its pins. The red band is the halo, and the grey lines are the rows. Use the check boxes on the right to show and hide things.

Select the RAM with a click and press `q`. The window that opens lists its position, orientation and pins. You can do this with every object.

## End caps and tap cells

```tcl
addEndCap -preCap ${CELL}decap_3 -postCap ${CELL}decap_3 -prefix ENDCAP
addWellTap -cell ${CELL}tapvpwrvgnd_1 -cellInterval 26 -checkerBoard -prefix WELLTAP
```

The transistors sit in wells, and each well must be connected to the supply. SKY130 cells don't do this themselves, to save space. Tap cells do it for all their neighbours, so there must be one at regular distances in every row. Without them a well can float, and a short pulse can turn on a parasitic path from supply to ground (latch-up). It can destroy the chip.

![The pattern of the tap cells, and a cut through one of them](images/tap_cells.svg)

*Fig. 2. (a) Tap cells form a checkerboard, and end caps close the rows. (b) Cross-section: the tap contacts connect the substrate to `VGND` and the N-well to `VPWR`.*

The end caps close each row on both sides, so that the last real cell has a proper neighbour.

Zoom in on a few rows below the RAM. The tap cells form a checkerboard, shifted in every second row.

Save your work after each step:

```tcl
saveDesign db/1_floorplan.enc
```

To continue from here another day, start Innovus in the same folder and type `restoreDesign db/1_floorplan.enc.dat uart_sram`. Innovus allows this once per session.

## Exercises

1. You could also place the RAM at the bottom, at `80 20`. What do you expect to happen to the wires?
2. A design has 50,000 square microns of cells and no RAM. How large should a square core be for a utilization of 70%?
3. What would go wrong with a halo of 0?

<details>
<summary>Answers</summary>

1. The pins would point at the bottom edge of the chip with the logic on the other side. All wires would have to go around or over the RAM. [Guide 8](08_experiments.md) has the numbers.
2. 50,000 / 0.7 = 71,400 square microns, so about 267 x 267 um.
3. Cells could sit directly at the RAM pins, and the router would have no room to reach them.

</details>

Next: [power](03_power.md)
