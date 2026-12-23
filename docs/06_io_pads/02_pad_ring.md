# Build the pad ring

```bash
scripts/chip/run_pnr.sh
```

This takes a little over three minutes and prints:

```
setup slack (ns): 3.734
hold slack (ns): 0.145
No DRC violations were found
No Violations Found
Layout: work/chip_pnr/out/uart_sram_chip.gds
```

![The chip in Innovus](images/pad_ring.png)

The orange squares are the bond pads. The core in the middle has the same size and the same RAM position as before, and the chip is now 1064 x 984 um.

## What goes into the ring

The pads get their power from metal rails that run around the whole chip. No router draws these rails. Each cell contains a short piece of them, and the pieces join when the cells touch, so the ring must not have gaps. `scripts/chip/padring.tcl` places these cells:

- the 12 pads, three on each side
- a corner cell in each corner
- 130 spacer cells (`com_bus_slice`), 1 to 20 um wide, to fill the space between the pads
- one `connect_vcchib_vccd_and_vswitch_vddio` slice on each side

The last one ties two extra rails to supplies we already have: `VCCHIB` to `VCCD`, and `VSWITCH` to `VDDIO`. Without it, those rails would have no power.

The script calculates every position. Signal pads are 13 um deeper than supply pads, so you have to align the outer edges. If you align the inner edges, the rails don't meet.

## Connecting the core

The router connects the signals. Here is the clock pad, on the left, with its wires:

![Wires at the clock pad](images/clk_pad.png)

The green wires along the pad edge are its control pins, including the 3.3 V loops from `TIE_HI_ESD` and `TIE_LO_ESD`. `pnr.tcl` locks those nets, so that Innovus can't put a 1.8 V buffer on them.

For the core supply, `floorplan.tcl` draws two wide met3 straps from each 1.8 V pad to the core ring. We tried `sroute` first, and it left most of the pads open. The straps are the wide shapes at the top and bottom of the first picture.

## Problems we ran into

All of these are handled in the scripts, but you may meet them in your own design.

Innovus refused to rotate the pads (`IMPDB-2513`) and left the ones on the left and right sides pointing up. The LEF file has no `SYMMETRY` lines. `make_pad_lef.sh` adds them to a copy in `work/lib/`.

Innovus rounded the chip size to its cell grid, and the pads stuck out by up to 0.04 um. `setFPlanMode -snapDieGrid manufacturing` keeps the exact size.

The log contains `ccopt_pro failed`, with the reason `6 routed out of 7 total`. The seventh clock net is `clk` between the chip pin and its pad. The pin lies directly on the pad, so there is no wire to route. Innovus skips one optional clock tuning step because of this.

`IMPLF-24` says that the pin `VSSIO` is defined twice in two of the `vssa` pads. That is how the PDK file is written. LVS compares this connection in the next guide.

Next: [check the chip](03_check_the_chip.md)
