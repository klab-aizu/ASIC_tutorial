# LVS with Netgen

DRC doesn't know what the circuit is supposed to do. LVS (layout versus schematic) does: Magic works out the circuit from the shapes in the GDS, and Netgen compares it with the netlist from Innovus.

```bash
scripts/verify/run_lvs.sh
```

After about 45 seconds:

```
Final result: Circuits match uniquely.
```

The full comparison is in `work/lvs/lvs.rpt`. Near the end it lists the totals and the pins:

```
Number of devices: 501                     |Number of devices: 501
Number of nets: 593                        |Number of nets: 593
rxd                                        |rxd
clk                                        |clk
rst_n                                      |rst_n
txd                                        |txd
VGND                                       |VGND
VPWR                                       |VPWR
```

The left side is the layout and the right side is the netlist. `VGND` is a single net on both, so the `VGND` messages from Innovus were not real opens.

As in DRC, the RAM counts as a finished block. LVS checks that every wire goes to the right RAM pin and does not look inside.

## What has to be in the netlist

The script uses `uart_sram_pg.v`. Unlike the netlist for simulation, it has the power pins, and it includes the tap cells and the `decap_3` cells at the ends of the rows. These do nothing in the logic, but `decap_3` contains transistors, so Magic finds them in the layout. When we first left them out, LVS reported two extra devices.

The chip also needs `VPWR` and `VGND` pins of its own. `createPGPin` adds them in `pnr.tcl`. Without them Netgen ends with `Top level cell failed pin matching`.

## When it doesn't match

Start with the number of nets. If the layout has fewer than the netlist, two nets are probably shorted. If it has more, one is probably open. Then search `lvs.rpt` for `no matching`, and look at the names next to it.

To see a failure, swap `ram_addr[0]` in the `.addr0` list of `work/pnr/out/uart_sram_pg.v` with the name above it, and run LVS again. The result is `Netlists do not match`. Run `scripts/innovus/run.sh` to get the correct file back, or keep a copy before you edit it.

## Is it ready to manufacture?

No. The layout passes DRC and LVS, but it has no I/O pads, no seal ring and no metal fill, and nobody has checked the metal density. The pads come in the last chapter.

Next: [timing with PrimeTime](../05_timing_power/01_primetime.md)
