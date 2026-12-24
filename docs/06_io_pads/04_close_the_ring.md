# Close the ring

After this guide you have a complete ring, and you have seen what happens to a chip when a piece of it is missing.

## The whole ring by script

`scripts/chip/padring.tcl` does what you did by hand, for all four sides. At its top there is one line for each side:

```tcl
set ringSide(bottom) [list "p_vccd1 [pwr vccd_lvc]" "conn_b $CONN" "p_vssd1 [pwr vssd_lvc]" "p_vddio [pwr vddio_hvc]"]
```

The rest is the calculation of the gaps. If a side doesn't end exactly at the corner, the script stops with an error. Look at the result:

```bash
scripts/chip/open.sh ring
```

It prints `PADRING_DONE, 130 spacers`. The ring has 150 cells: 12 pads, 4 corners, 4 connection cells and the spacers. Close Innovus and build the chip:

```bash
scripts/chip/run_pnr.sh
```

```
setup slack (ns): 3.734
hold slack (ns): 0.145
No DRC violations were found
No Violations Found
Layout: work/chip_pnr/out/uart_sram_chip.gds
```

This takes a little over three minutes.

![The chip in Innovus](images/pad_ring.png)

`scripts/chip/open.sh 4_route` opens it in the window.

## Break the ring

What if one spacer is missing? Try it with the finished layout. The lab script takes out a single cell, 1 µm wide, and runs LVS:

```bash
scripts/chip/ring_lab.sh one
```

```
removed sky130_ef_io__com_bus_slice_1um at (286,786.035;287,984)
Final result: Top level cell failed pin matching.
```

![A gap of 1 um cuts all rails](images/ring_gap.png)

Open the layout with `scripts/verify/view.sh work/labs/ring_one.gds` and go to 286, 880. The gap cuts every rail. Now read the totals:

```bash
grep "Number of" work/labs/ring_one/lvs.rpt | tail -2
```

```
Number of devices: 642 **Mismatch**        |Number of devices: 643 **Mismatch**
Number of nets: 631                        |Number of nets: 631
```

One cell is missing, but the number of nets is right. No rail is open, although all of them are cut. A ring has two ways to every point, and the current takes the other one. So LVS only noticed the missing cell. If the cell had been forgotten in the netlist too, LVS would have been clean, and the chip would have a rail with twice the resistance.

## Break it twice

```bash
scripts/chip/ring_lab.sh two
grep "Number of" work/labs/ring_two/lvs.rpt | tail -2
```

```
Number of devices: 641 **Mismatch**        |Number of devices: 643 **Mismatch**
Number of nets: 641 **Mismatch**           |Number of nets: 631 **Mismatch**
```

Before you read on: one gap is at the top left, the other at the bottom left. Which pads are cut off, and why are there exactly 10 more nets?

<details>
<summary>Answer</summary>

The piece between the gaps has the top left corner and the pads `rxd`, `clk` and `rst_n`. It has no supply pad, so these three pads have no power, and the chip gets no clock.

12 rails run through the ring. The connection cells join `VCCHIB` to `VCCD` and `VSWITCH` to `VDDIO`, so these are 10 nets. Each of them is now in two pieces.

![A ring with one gap and with two](images/ring_break.svg)

*Fig. 1. One supply rail in the ring. (a) With one gap all pads are still connected. (b) With two gaps the part with `rxd`, `clk` and `rst_n` (dashed) has no supply.*

</details>

## Problems you may meet in your own chip

All of these are solved in our scripts.

- Innovus refuses to rotate the pads (`IMPDB-2513`). The LEF file has no `SYMMETRY` lines. `make_pad_lef.sh` adds them to a copy.
- The pads stick out of the die by up to 0.04 µm. Innovus rounds the die to its cell grid. `setFPlanMode -snapDieGrid manufacturing` keeps your size.
- `IMPLF-24` says that the pin `VSSIO` is defined twice in two of the `vssa` pads. The PDK file is written that way. LVS compares this connection later.

## Exercises

1. Add a second pad for `VDDIO` on the left side, between `clk` and the connection cell. What do you have to change in `padring.tcl`, and what is the new gap?
2. Why did Innovus itself not complain about a gap in the ring?

<details>
<summary>Answers</summary>

1. Add `"p_vddio2 [pwr vddio_hvc]"` to the list `ringSide(left)`. The free length is 320 - 75 = 245 µm for 6 gaps, so some are 40 and some 41 µm wide. The script handles that. For a finished chip you also need a pin on the new bond pad, in `pad_nets.tcl`.
2. The rails are inside the cells, and Innovus only sees pins. It takes for granted that the pins of one net are joined somewhere. `verify_drc` doesn't help either, because a gap of 1 µm is no violation.

</details>

Next: [connect the core](05_connect_the_core.md)
