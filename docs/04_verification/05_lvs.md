# Compare the layout with the netlist

After this guide you know how a tool gets a circuit out of shapes, and you can read an LVS report.

DRC doesn't know what the circuit is supposed to do. An empty chip passes it. LVS (layout versus schematic) finds out whether the shapes form the circuit in your netlist.

![Two ways to the same circuit](images/lvs_flow.svg)

*Fig. 1. LVS compares the circuit found in the layout with the netlist.*

```bash
scripts/verify/run_lvs.sh
```

After about 45 seconds:

```
Final result: Circuits match uniquely.
```

## Step 1: a circuit from shapes

Magic reads the GDS file and looks for transistors, which are the places where poly crosses active silicon. Shapes that touch, or that are joined by a via, belong to the same net. The result is a SPICE netlist. Look at the NOR gate from [guide 2](02_inside_the_gds.md):

```bash
sed -n '/^.subckt sky130_fd_sc_hd__nor2_1 /,/^.ends/p' work/lvs/uart_sram.spice
```

```
.subckt sky130_fd_sc_hd__nor2_1 VPB VNB VGND VPWR A B Y
X0 VPWR A a_109_297# VPB sky130_fd_pr__pfet_01v8_hvt ad=0.26 pd=2.52 as=0.105 ps=1.21 w=1 l=0.15
X1 VGND A Y VNB sky130_fd_pr__nfet_01v8 ad=0.169 pd=1.82 as=0.08775 ps=0.92 w=0.65 l=0.15
X2 a_109_297# B Y VPB sky130_fd_pr__pfet_01v8_hvt ad=0.105 pd=1.21 as=0.26 ps=2.52 w=1 l=0.15
X3 Y B VGND VNB sky130_fd_pr__nfet_01v8 ad=0.08775 pd=0.92 as=0.169 ps=1.82 w=0.65 l=0.15
.ends
```

Each line is a transistor: drain, gate, source and body, then the type and the size. `X0` connects `VPWR` to a net called `a_109_297#`, and `X2` connects that net to `Y`. So the two PMOS transistors are in series, as you saw in the picture. The net has no name in the layout, and Magic made one from its position.

## Step 2: compare two circuits

Netgen reads this netlist and the one from Innovus, and tries to find a partner for every device and every net. Names don't have to be the same. A net is recognized by what is connected to it.

The report is `work/lvs/lvs.rpt`. It is long, because every cell gets its own comparison first. Go to the end:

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

The left side is the layout and the right side is the netlist. `VGND` is a single net on both, so the `VGND` messages from the [connectivity report](../03_place_and_route/07_check.md) were not real opens.

As in DRC, the RAM counts as a finished block. LVS checks that every wire goes to the right RAM pin and does not look inside.

## What has to be in the netlist

The script uses `uart_sram_pg.v`. Unlike the netlist for simulation, it has the power pins, and it includes the tap cells and the `decap_3` cells at the ends of the rows. These do nothing in the logic, but `decap_3` contains transistors, so Magic finds them in the layout. When we first left them out, LVS reported two extra devices.

The chip also needs `VPWR` and `VGND` pins of its own. `createPGPin` adds them in the [power guide](../03_place_and_route/03_power.md). Without them Netgen ends with `Top level cell failed pin matching`.

## How to read a mismatch

Start with the two totals:

| Devices | Nets in the layout | Probably |
|---|---|---|
| same | fewer than in the netlist | two nets are shorted |
| same | more than in the netlist | a net is open |
| same | same | wrong connections, or a wrong cell |
| different | | a cell is missing or extra |

![Four mistakes, and what they do to the number of nets](images/lvs_mismatch.svg)

*Fig. 2. Typical mistakes in the layout. The netlist in every case is two separate connections. (a) Open: one net more. (b) Short: one net fewer. (c) Swapped wires: the same number of nets. (d) Wrong cell: the same number of nets.*

Then search for `NET mismatches` and look at the few nets below it. Ignore the rest of the report until these are explained.

## Exercises

1. Extract the inverter `sky130_fd_sc_hd__inv_2` from the same file. It has four transistors, but an inverter only needs two. Why?
2. In which case would DRC be clean and LVS fail? And the other way round?
3. All 32 data wires to the RAM are connected in the wrong order, in the layout and in the netlist. Does LVS find it?

<details>
<summary>Answers</summary>

1. `X0` and `X3` have the same three connections, and so do `X1` and `X2`. They are parallel. The 2 in the name means double strength, and two transistors side by side give that.
2. A wire that ends too early gives an LVS error and no DRC error. Two parallel wires that are a little too close give a DRC error, and LVS still matches.
3. No. LVS only compares the two. If both have the same mistake, they match. Simulation finds this one.

</details>

Next: [find four LVS errors](06_lvs_lab.md)
