# Lab: build one side of the ring

In this lab you place the bottom side of the pad ring by hand. Afterwards you know why every micrometre counts.

```bash
scripts/chip/open.sh empty
```

Innovus opens with the netlist and an empty die of 1064 x 984 µm. Innovus has put the four signal pads somewhere. The terminal shows two errors `IMPLF-24` about the pin `VSSIO`. They come from the PDK, and you can ignore them (more in the [next guide](04_close_the_ring.md)). Type the following commands in the terminal where you started it.

First make the pins of the cells visible. Otherwise you only see boxes:

```tcl
setLayerPreference pinObj -isVisible 1
setLayerPreference pinText -isVisible 1
```

## The signal pads

```tcl
placeInstance p_rst_n_u_pad 0 268 R90 -fixed
placeInstance p_clk_u_pad 0 412 R90 -fixed
placeInstance p_rxd_u_pad 0 640 R90 -fixed
placeInstance p_txd_u_pad 853.035 407 R270 -fixed
fit
```

![The die with the four signal pads](images/empty_die.png)

The numbers are the lower left corner of the pad, then its rotation. In the library, a pad stands with its bond pad at the top. The bond pad always has to face the outside:

| Side | Rotation |
|---|---|
| top | `R0` |
| left | `R90` |
| bottom | `R180` |
| right | `R270` |

![The four rotations](images/rotation.svg)

*Fig. 1. The four rotations. The bond pad (shaded) points to the outside of the chip, the pins (black) to the core.*

The core is the large rectangle in the middle.

The `x` of `p_txd` isn't a round number, because the pad is 210.965 µm deep: 1064 - 210.965 = 853.035. The outer edge has to be at the edge of the die.

## The corners

```tcl
addInst -physical -cell sky130_ef_io__corner_pad -inst corner_bl
addInst -physical -cell sky130_ef_io__corner_pad -inst corner_br
placeInstance corner_bl 0 0 R180 -fixed
placeInstance corner_br 860 0 R270 -fixed
fit
```

`addInst -physical` adds a cell that isn't in the netlist. A corner has no function. It only leads the supply rails around the bend.

## Calculate the positions

Between the corners there is space from x = 200 to x = 860, which is 660 µm. It has to hold three supply pads of 75 µm and a connection cell of 20 µm. How much is left, and how large is each gap if all five are the same?

![The bottom side with unknown gaps](images/side_math.svg)

*Fig. 2. The bottom side with its five equal gaps of unknown width `g`. All lengths are in micrometres.*

<details>
<summary>Answer</summary>

660 - 3 x 75 - 20 = 415 µm. Divided by 5, each gap is 83 µm. The cells start at:

| Cell | Start |
|---|---|
| `p_vccd1` | 200 + 83 = 283 |
| `conn_b` | 283 + 75 + 83 = 441 |
| `p_vssd1` | 441 + 20 + 83 = 544 |
| `p_vddio` | 544 + 75 + 83 = 702 |

The last gap ends at 702 + 75 + 83 = 860, at the corner. If your last number doesn't fit, look for the mistake now.

</details>

```tcl
addInst -physical -cell sky130_ef_io__vccd_lvc_clamped_pad -inst p_vccd1
addInst -physical -cell sky130_ef_io__connect_vcchib_vccd_and_vswitch_vddio_slice_20um -inst conn_b
addInst -physical -cell sky130_ef_io__vssd_lvc_clamped_pad -inst p_vssd1
addInst -physical -cell sky130_ef_io__vddio_hvc_clamped_pad -inst p_vddio
placeInstance p_vccd1 283 0 R180 -fixed
placeInstance conn_b 441 0 R180 -fixed
placeInstance p_vssd1 544 0 R180 -fixed
placeInstance p_vddio 702 0 R180 -fixed
zoomBox 0 -20 1064 260
```

![The bottom side with gaps](images/side_pads.png)

## Fill the gaps

The orange stripes at the edges of each cell are the supply rails. They have to run around the whole chip without a break, and no router draws them. The spacer cells `com_bus_slice` contain a piece of every rail. There are four widths: 20, 10, 5 and 1 µm.

83 µm are four times 20 and three times 1. This loop fills all five gaps:

```tcl
set n 0
foreach start {200 358 461 619 777} {
  foreach {offset width} {0 20  20 20  40 20  60 20  80 1  81 1  82 1} {
    set name fill_b[incr n]
    addInst -physical -cell sky130_ef_io__com_bus_slice_${width}um -inst $name
    placeInstance $name [expr {$start + $offset}] 0 R180 -fixed
  }
}
zoomBox 0 -20 1064 260
```

![The bottom side without gaps](images/side_full.png)

## Look at the rails

```tcl
zoomBox 340 0 480 215
```

![The rails, with their names](images/rails.png)

Now you can read the names. `VCCHIB` and `VCCD` are next to the core, then come `VDDIO`, `VSSIO`, `VSSD` and `VSSA`. A wide `VDDIO` rail follows, and `VSSIO` lies at the outer edge. In every spacer they are at the same height, so they join.

The supply pads show only short pieces at their edges. The rails go on inside, where the LEF file doesn't show them.

At the top edge of `p_vccd1` there are two yellow shapes called `VCCD`. This is where the current goes to the core. The next guides connect them.

The cell in the middle is `conn_b`. It has two connections that the others don't have: `VCCHIB` to `VCCD`, and `VSWITCH` to `VDDIO`. Without it, those two rails would have no supply at all, because they have no pad.

## The trap with the 13 µm

Compare the depths:

```tcl
dbGet [dbGet head.libCells.name sky130_ef_io__gpiov2_pad_wrapped -p].size_y
dbGet [dbGet head.libCells.name sky130_ef_io__vccd_lvc_clamped_pad -p].size_y
```

A signal pad is 210.965 µm deep and a supply pad 197.965 µm. The 13 µm are extra wiring on the side of the core. If you align the cells at the core, all rails of the signal pad are 13 µm away from those of its neighbour, and a rail may even touch a different one. Align the outer edges.

![Signal pad and supply pad, aligned at the outer and at the inner edge](images/align.svg)

*Fig. 3. Rails of a signal pad and its neighbour: (a) aligned at the chip edge, the rails meet, (b) aligned at the core side, they do not. The order of the rails is simplified.*

Leave Innovus with `exit`. The next guide uses a script for the whole ring.

## Exercises

1. Calculate the left side. It goes from y = 204 to y = 784 and has three signal pads (80 µm) and one connection cell (20 µm), in the order `rst_n`, `clk`, connection, `rxd`. Compare your numbers with the ones at the beginning of this guide.
2. Which spacers do you need for a gap of 64 µm?
3. Why does the ring have a connection cell on all four sides, although one would be enough to join the rails?

<details>
<summary>Answers</summary>

1. 580 - 3 x 80 - 20 = 320 µm, so each of the 5 gaps is 64 µm. The cells start at 268, 412, 556 and 640.
2. Three times 20 and four times 1.
3. For the resistance. With four connections, the current for `VCCHIB` and `VSWITCH` has a short way from every pad.

</details>

Next: [close the ring](04_close_the_ring.md)
