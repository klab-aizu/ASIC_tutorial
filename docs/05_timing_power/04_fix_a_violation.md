# Lab: fix a violation

In this lab the layout is finished, and then somebody wants a faster clock. You find out why it fails, repair it with a single cell, and prove that it works.

A small change to a finished layout is called an ECO (engineering change order). Close to a deadline you don't run the whole flow again. You change as little as possible, so that everything you already checked stays valid.

## The new clock

The period goes down from 20 ns to 6.4 ns, or 156 MHz. `design/constraints/uart_sram_fast.sdc` has the new numbers.

```bash
scripts/primetime/run_sta.sh fast
```

```
SLACK ff_n40C_1v95 setup 2.142687 hold 0.165034
SLACK ss_100C_1v60 setup -0.141463 hold 0.594391
```

Setup fails in the slow corner. Hold hasn't changed in the fast one, because it doesn't depend on the period.

## Look at the failures

```bash
scripts/primetime/open.sh ss fast
```

![23 endpoints fail](images/endpoints.png)

The first line of the table has everything you need for a first impression: 23 violating endpoints (NVE), the worst slack is -0.141 ns (WNS), and all of them added up are -2.399 ns (TNS). The histogram shows how they are spread. They all miss by about the same amount, and the list below shows that they are all bits of `out_reg`. That suggests one common reason.

Click the first endpoint in the list, and then Inspect Worst Paths.

![One path in detail](images/path_inspector.png)

The bars show how much of the time each cell takes. Then click Path Schematic:

![The failing path from register to register](images/path_schematic.png)

This is a different path from the one at 20 ns. It starts at `state_reg[1]`, the state of the controller, and goes through the logic that decides whether `out_reg` loads new data.

## Find the common cell

The console gives you the numbers:

```tcl
report_timing -nosplit
report_bottleneck -nosplit
```

The second report counts how many failing paths go through each cell. Six cells have 23, so all failing paths use them. If you make one of these faster, all paths get better.

| Cell | Type | Delay (ns) |
|---|---|---|
| `state_reg[1]` | `dfrbp_1` | 1.41 |
| `g3683__3680` | `nor2_1` | 0.99 |
| `g3675__5477` | `nand2_1` | 0.44 |
| `g3668__9315` | `or2_2` | 0.76 |
| `g3536__1881` | `o21a_1` | 0.74 |
| `FE_OFC43_n_111` | `clkbuf_2` | 0.94 |

The last one is a buffer that Innovus added. It drives 24 cells, and 0.94 ns is a lot for a buffer.

![The delays along the slowest path](images/failing_path.svg)

*Fig. 1. Delays along the slowest path at 6.4 ns, in nanoseconds. All 23 failing paths go through the first six cells. The shaded cell is only a buffer.*

## Try it before you do it

PrimeTime can replace a cell in memory and calculate the timing again at once:

```tcl
size_cell u_ctrl/FE_OFC43_n_111 sky130_fd_sc_hd__buf_2
update_timing
report_timing -nosplit
```

```
  slack (MET)                                                              0.09
```

All 23 violations are gone. Why does it help, when both are buffers with strength 2? A `clkbuf` is built for clock trees. Its rising and falling edges have about the same delay, and it pays for that with a weaker falling edge. Our path needs the falling edge.

Before you decide, try some others. Go back to the old cell each time with `size_cell`, so that you only compare one change:

| Change | Setup slack (ns) | Extra area (µm²) |
|---|---|---|
| none | -0.141 | |
| `FE_OFC43_n_111` to `buf_2` | 0.092 | 0 |
| `FE_OFC43_n_111` to `buf_4` | 0.342 | 2.50 |
| `g3536__1881` to `o21a_2` | 0.064 | 1.25 |
| `g3683__3680` to `nor2_2` | 0.185 | 2.50 |
| `state_reg[1]` to `dfrbp_2` | 0.179 | 1.25 |
| `g3722` to `a22oi_2` | -0.148 | 5.00 |

The last line is the interesting one. A stronger cell made it worse. `g3722` is behind the slow buffer, and a stronger cell has a larger input. The buffer now has more to drive and gets even slower. Besides, only one of the 23 paths goes through this cell.

We take `buf_2`. It has the same size as the old cell, so nothing in the layout has to move. With `buf_4` the neighbours would have to make room.

PrimeTime can also search by itself. Put the old cell back, and try:

```tcl
size_cell u_ctrl/FE_OFC43_n_111 sky130_fd_sc_hd__clkbuf_2
fix_eco_timing -type setup -methods {size_cell} -slack_lesser_than 0
write_changes -format text -output changes.txt
```

It chooses the same single change. Now you know why. (`changes.txt` lists everything you changed in this session, your own trials too. The choice of PrimeTime is the last line.)

## Change the layout

So far only PrimeTime knows about the new cell. Write the change for Innovus:

```bash
echo "ecoChangeCell -inst u_ctrl/FE_OFC43_n_111 -cell sky130_fd_sc_hd__buf_2" > work/fix.tcl
scripts/innovus/eco.sh work/fix.tcl
```

```
No DRC violations were found
New netlist and wires: work/eco/out
```

This takes half a minute. `scripts/innovus/eco.tcl` opens the finished layout, takes out the filler cells, makes the change, puts the fillers back, and lets the router repair the few wires that no longer fit. All other cells and wires stay where they are.

## Prove it

The new layout has new wires, so the prediction isn't enough. Check it again, in both corners:

```bash
scripts/primetime/run_sta.sh fast eco
```

```
SLACK ff_n40C_1v95 setup 2.142687 hold 0.165034
SLACK ss_100C_1v60 setup 0.090331 hold 0.594391
```

PrimeTime predicted 0.092 ns, and the real layout has 0.090 ns. Hold is still fine. For a real chip you would now also repeat DRC, LVS and the gate-level simulation, because the layout has changed.

![The steps of this lab](images/eco_loop.svg)

*Fig. 2. The steps of the repair, with the worst setup slack after each. The value of step 2 is a prediction, because the wires do not move in PrimeTime.*

## Exercises

1. At 20 ns the path from the RAM was the worst one, and at 6.4 ns it is another. The RAM path has half a period and needs 2.183 ns of it. The path from `state_reg[1]` has a full period and needs 6.541 ns. At which period do they swap places?
2. How fast can the layout go with `size_cell` alone? Copy `uart_sram_fast.sdc`, change the period, and use `fix_eco_timing`. Start with 6.0 ns.
3. The factory now asks for 0.30 ns of hold uncertainty instead of 0.10. Open `scripts/primetime/open.sh ff`, set it with `set_clock_uncertainty -hold 0.30 [get_clocks clk]`, and find a repair. `size_cell` won't help this time.

<details>
<summary>Answers</summary>

1. The slacks are P/2 - 2.183 and P - 6.541. They are equal at P = 8.716 ns. Below that, the path between the registers is the worst. You can't see this from a report at 20 ns, so always check at the period you want.
2. We could go down to 5.0 ns:

   | Period (ns) | Slack before (ns) | Failing endpoints | Cells changed | Slack after (ns) |
   |---|---|---|---|---|
   | 6.0 | -0.541 | 23 | 2 | 0.166 |
   | 5.5 | -1.041 | 29 | 5 | 0.124 |
   | 5.0 | -1.541 | 49 | 11 | 0.012 |

   These are predictions. With 11 changes, more wires move, so the real result can differ more.
3. One path fails, from `s1_reg` to `s2_reg`, with -0.035 ns. The data has to be slower, so it needs a buffer:

   ```tcl
   fix_eco_timing -type hold -methods {insert_buffer} -buffer_list {sky130_fd_sc_hd__buf_1 sky130_fd_sc_hd__dlygate4sd1_1} -slack_lesser_than 0
   ```

   PrimeTime inserts one `buf_1` in front of `s2_reg/D`. In Innovus the same change is `ecoAddRepeater -term u_rx/s2_reg/D -cell sky130_fd_sc_hd__buf_1`. After `eco.sh` the slack is 0.011 ns.

</details>

Next: [where the power goes](05_power.md)
