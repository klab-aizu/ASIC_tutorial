# Lab: find four LVS errors

In this lab you get four chips that don't match their netlist. DRC wouldn't complain about any of them. For each one, find out what is wrong and where.

| Lab | Hint |
|---|---|
| `lvs1` | something happened to a wire |
| `lvs2` | something happened to two wires |
| `lvs3` | somebody edited the netlist after the layout was finished |
| `lvs4` | everything is connected, but not to the right place |

Each lab takes up to 45 seconds. Try to finish one before you open its answer.

## Lab 1, together

```bash
scripts/verify/lab.sh lvs1
```

```
Final result: Netlists do not match.
Layout: work/labs/lvs1.gds   Netlist: work/labs/lvs1.v   Report: work/labs/lvs1/lvs.rpt
```

Start with the totals:

```bash
grep "Number of" work/labs/lvs1/lvs.rpt | tail -2
```

```
Number of devices: 501                     |Number of devices: 501
Number of nets: 594 **Mismatch**           |Number of nets: 593 **Mismatch**
```

The layout has one net more. By the table in the [last guide](05_lvs.md), a net is probably open. Which one?

```bash
sed -n '/NET mismatches/,/Netlists do/p' work/labs/lvs1/lvs.rpt
```

```
Net: sky130_sram_1kbyte_1rw1r_32x256_8_0/d |Net: ram_dout[6]
  sky130_sram_1kbyte_1rw1r_32x256_8/dout0[ |  sky130_fd_sc_hd__or2_0/A = 1
                                           |  sky130_sram_1kbyte_1rw1r_32x256_8/dout0[
                                           |
Net: sky130_fd_sc_hd__or2_0_0/A            |(no matching net)
  sky130_fd_sc_hd__or2_0/A = 1             |
```

In the netlist, `ram_dout[6]` connects the RAM output to the input of an OR gate. In the layout there are two nets, one with only the RAM and one with only the OR gate. The wire between them is broken.

Now find the place. Open the layout:

```bash
scripts/verify/view.sh work/labs/lvs1.gds
```

1. Go to 258.4, 90 with Display > Goto Position. This is the wire of `ram_dout[6]` just below the RAM. You followed it in the [routing guide](../03_place_and_route/06_routing.md).
2. Open Tools > Trace Net and click the Trace Net button.
3. Click on the vertical met4 wire (71/20).

KLayout follows the wire through all layers and highlights it. It comes down from the RAM and stops at y = 65.2. Zoom in there:

![The met2 wire has a gap](images/lab_open.png)

The met2 wire in the middle has a gap of 0.6 µm.

In a design you don't know, you can get the position of a net from Innovus. Open the routed design with `scripts/innovus/open.sh 4_route` and type `selectNet {ram_dout[6]}` and `zoomSelected`.

## Labs 2, 3 and 4

Now you:

```bash
scripts/verify/lab.sh lvs2
scripts/verify/lab.sh lvs3
scripts/verify/lab.sh lvs4
```

In lab 3 the report looks different. The totals are larger, because Netgen gave up on some cells and compared their transistors instead. The names at the end still lead you to the right cell.

<details>
<summary>Answer to lab 2</summary>

The layout has 592 nets, one fewer than the netlist. One net on the left has the connections of two nets on the right, `u_tx/n_22` and `CTS_6`. They are shorted.

`CTS_6` is a clock net. It drives 16 flip-flops, so this chip would not work at all.

Both wires run next to each other on met2 near 215.7, 60. A small piece of met2 joins them:

![A piece of met2 joins two wires](images/lab_short.png)

It is a legal shape as far as DRC is concerned: wide enough, and with no gap that is too small.

</details>

<details>
<summary>Answer to lab 3</summary>

Search for `Instance:` at the end of the report. The left side always shows `nor2_1`, and the right side always `u_ctrl/g3450__5107`. Look it up:

```bash
grep "g3450__5107" work/labs/lvs3.v work/pnr/out/uart_sram_pg.v
```

In the netlist of the lab this cell is a `nand2_1`. In the layout it is a `nor2_1`. The two totals are equal, since both cells have four transistors.

This happens in practice when somebody makes a late change in the netlist and forgets the layout.

</details>

<details>
<summary>Answer to lab 4</summary>

Two RAM address wires are swapped, `addr0[2]` and `addr0[5]`. The report shows `FE_OFN4_ram_addr_5` and `FE_OFN7_ram_addr_2`, each with the same kinds of connections on both sides. The report cuts off long pin names, so compare the pins in the netlists:

```bash
diff work/labs/lvs4.v work/pnr/out/uart_sram_pg.v
```

A chip with this swap would pass every simulation of the memory. Each word is written to a wrong address and read back from the same wrong address. For our UART it would never matter. It would matter as soon as something else reads the same RAM.

</details>

## Is it ready to manufacture?

Not yet. This table shows where the design stands:

| Check | State |
|---|---|
| timing in Innovus | done |
| gate-level simulation | passes |
| DRC and LVS | clean, without the inside of the RAM |
| timing in a second tool, power | [next chapter](../05_timing_power/01_first_session.md) |
| I/O pads | [last chapter](../06_io_pads/01_what_a_pad_does.md) |
| seal ring, metal fill, metal density | not covered here |

The seal ring protects the edge of the chip when it is cut from the wafer. Metal fill puts dummy shapes into empty areas, because the factory needs a similar amount of metal everywhere. They usually come at the very end, and often the factory adds them.

## Exercises

1. Would the gate-level simulation have found lab 1, lab 2, or lab 3? It uses the netlist from Innovus.
2. Repair lab 1 in KLayout and run LVS on it. You need `edit`, and `GDS=... scripts/verify/run_lvs.sh` checks your own file.

<details>
<summary>Answers</summary>

1. Labs 1 and 2 are errors in the layout, and the simulation never looks at the layout. In lab 3 the netlist itself is wrong, so a simulation can find it. It does: we get `no reply` for the first read, because this gate is part of the controller.
2. Draw a box on met2 (69/20) from 256.84, 64.5 to 256.98, 65.3. It overlaps both ends of the wire. Choose the layer in the list first, then Box in the toolbar, and correct the numbers with `q`. LVS then ends with `Circuits match uniquely`.

</details>

Next: [timing with PrimeTime](../05_timing_power/01_first_session.md)
