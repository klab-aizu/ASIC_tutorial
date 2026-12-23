# Cells, clock and routing

## Placement

`place_opt_design` places the cells and resizes them where that helps the timing. Nearly all of them end up right below the RAM, because that is where its data and address pins are.

After that, `addTieHiLo` adds a small cell that supplies the constant 0s and 1s. The RAM's unused inputs connect to it. Wiring transistor gates straight to the supply is avoided because a voltage spike there could damage them.

## Clock tree

```tcl
set_ccopt_property buffer_cells   [list ${CELL}clkbuf_2 ${CELL}clkbuf_4 ${CELL}clkbuf_8]
set_ccopt_property target_max_trans 0.5
clock_opt_design
```

So far the clock was ideal. `clock_opt_design` now builds real buffers and wires for it.

```bash
scripts/innovus/open.sh 3_cts
```

![Clock nets highlighted in white below the RAM](images/clock_tree.png)

The white wires are the clock. To highlight them yourself, type this at the prompt:

```tcl
foreach n [concat clk [dbGet top.nets.name CTS_*]] { selectNet $n }
```

Ten buffers drive 141 clock pins, which are the 140 flip-flops and the RAM. `work/pnr/rpt/skew.rpt` has the arrival times. In the slow corner, the clock needs between 0.254 ns and 0.292 ns to reach them. The difference of 0.038 ns is the skew.

Hold also has to be checked now that the clock is real. If a signal gets from one flip-flop to the next too quickly, it changes the input while the second one is still storing the previous value. `optDesign -postCTS -hold` adds delay where it is needed.

## Routing

`routeDesign` draws the signal wires. The script also lets it add antenna diodes. A long wire collects charge while the chip is being etched, and the diode protects the gate at the end of it. This design didn't need any.

```bash
scripts/innovus/open.sh 4_route
```

![Finished layout](images/routed.png)

![Routed cells below the RAM](images/routed_zoom.png)

`addFiller` fills the gaps between the cells, so that the wells and the power rails run through every row. This chip has far more filler than logic. The core could be smaller, but the RAM sets most of its size.

Next: [check the result](03_check_results.md)
