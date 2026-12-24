# Placement

After this guide you can judge whether a placement is good, before you spend time on the clock and the wires.

```tcl
place_opt_design
```

This takes about a minute. Innovus first spreads the cells so that connected ones are close together. Then it moves them onto the rows, and improves the timing by changing sizes and adding buffers.

The power stripes cover the cells. Clear the `V` boxes of Net and Power on the right to hide them, and zoom in on the area below the RAM.

![The placed cells](images/placed.png)

Nearly all cells are right below the RAM, near its data pins. Nobody told Innovus to do that. Short wires were the goal, and the RAM pins are fixed.

Click a cell and press `q` to see its name. To see where a module ended up, select it by name:

```tcl
deselectAll
selectInst u_tx/*
```

![The cells of the transmitter in white](images/placed_tx.png)

The blue lines show where the selected cells have connections. The bundle to the left goes to the `clk` and `rst_n` pins, which every flip-flop needs.

The transmitter doesn't talk to the RAM, so it sits lower down. Now select the controller, `u_ctrl/*`, which has 74 wires to the RAM:

![The controller fills the space right below the RAM](images/placed_ctrl.png)

Its cells took the rows closest to the RAM pins.

## Constants

```tcl
setTieHiLoMode -cell ${CELL}conb_1 -maxFanout 10
addTieHiLo
```

The unused RAM inputs need a constant 0 or 1. A tie cell supplies it. Connecting a transistor gate directly to the supply is avoided, because a voltage spike there could damage it.

## Is it good

Check three things. First, are all cells in legal places, on the rows and without overlaps?

```tcl
checkPlace
```

Second, will the wires fit? Innovus divides the chip into small tiles, estimates how many wires want to cross each one, and compares that with the number of tracks:

```tcl
reportCongestion -overflow
```

![An example: tiles with the number of wires and tracks](images/congestion.svg)

*Fig. 1. Routing tiles with the number of wires that want to cross and the number of tracks (example). The tile with 12 wires has an overflow of 2.*

We get an overflow of 0.01%, which is only 3 places on the whole chip. The white marks below the RAM in the pictures show them. This is no problem. With a few percent, routing would get slow and leave errors. Then you would go back to the floorplan and give the cells more room.

Third, is it still fast enough?

```tcl
timeDesign -preCTS -outDir rpt -prefix place
```

Look for `WNS`, the worst negative slack. Despite its name it can be positive. We get 7.801 ns. After synthesis it was 7.856. The difference is small because Genus had already estimated the wires, and ours are short.

```tcl
saveDesign db/3_place.enc
```

## Exercises

1. Select `u_ctrl/ram_din_reg*` and explain where these flip-flops are.
2. Hold isn't checked in this step. Why not?
3. Which cells did Innovus add? Compare the number of cells with synthesis: `llength [dbGet [dbGet top.insts.isPhysOnly 0 -p] -e]`.

<details>
<summary>Answers</summary>

1. They drive the data inputs of the RAM, so they are close to its bottom edge.
2. Hold compares the arrival of the clock at two flip-flops. There is no clock tree yet, so the clock still arrives everywhere at the same moment, and the result would mean nothing.
3. There are 489 cells now, including the RAM, and Genus ended with 448. Most new ones are buffers with names that start with `FE_`. They drive the RAM inputs and the reset. `LTIE` is the tie cell.

</details>

Next: [the clock tree](05_clock_tree.md)
