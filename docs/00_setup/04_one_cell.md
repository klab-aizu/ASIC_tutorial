# One cell in every file

After this guide you can open a library file and find what you need. You use this in every later chapter.

We take the simplest cell, the inverter `sky130_fd_sc_hd__inv_1`. Its name has three parts: the library, the function, and the strength.

## Verilog: what it does

```bash
sed -n '/^module sky130_fd_sc_hd__inv_1 /,/^endmodule/p' $SC/verilog/sky130_fd_sc_hd.v | less
```

There are several versions, with and without power pins. The one with power pins has a `not`, and behind it a check that `VPWR` is 1 and `VGND` is 0. Without power, the output is X. There are no delays in it. ModelSim gets those from another file later.

## SPICE: the transistors

```bash
sed -n '/^.subckt sky130_fd_sc_hd__inv_1 /,/^.ends/p' $SC/spice/sky130_fd_sc_hd.spice
```

```
.subckt sky130_fd_sc_hd__inv_1 A VGND VNB VPB VPWR Y
X0 VGND A Y VNB sky130_fd_pr__nfet_01v8 w=650000u l=150000u
X1 VPWR A Y VPB sky130_fd_pr__pfet_01v8_hvt w=1e+06u l=150000u
.ends
```

Two transistors, one NMOS to ground and one PMOS to the supply. This is the whole inverter. The PMOS is wider, 1 µm instead of 0.65 µm, because it conducts less for the same width.

![The two transistors of the inverter, and how it switches](images/inverter.svg)

*Fig. 1. (a) Circuit of the inverter. (b) The delay is measured between the 50% points of both edges. The input transition is the duration of the input edge. A larger load makes the output edge slower.*

When `A` goes down, the PMOS conducts and pulls `Y` up. The other way round, the NMOS pulls it down. The delay is the time between the two edges, measured at half the supply voltage.

## LEF: the box and the pins

```bash
sed -n '/^MACRO sky130_fd_sc_hd__inv_1$/,/^END sky130_fd_sc_hd__inv_1$/p' $SC/lef/sky130_fd_sc_hd.lef | less
```

```
  SIZE 1.380 BY 2.720 ;
  SITE unithd ;
  PIN A
    DIRECTION INPUT ;
    PORT
      LAYER li1 ;
        RECT 0.320 1.075 0.650 1.315 ;
```

The cell is 1.38 µm wide and 2.72 µm high. All cells have this height, so that they fit into rows. Pin `A` is a rectangle on the layer `li1`, and the router has to hit it. The transistors aren't mentioned.

## Liberty: how fast it is

```bash
grep -n 'inv_1"' $SC/lib/sky130_fd_sc_hd__tt_025C_1v80.lib | head -3
```

Open the file with `less`, type the line number and then `G`, and you are there. Look for these lines:

| Line | Meaning |
|---|---|
| `area : 3.7536` | 1.38 x 2.72 µm² |
| `capacitance : 0.0023020` | the load of input `A`, 2.3 fF |
| `function : "(!A)"` | the output is the inverse of `A` |
| `max_capacitance : 0.1812840` | the largest load it can drive, 181 fF |

Then come the tables. This is a part of `cell_rise`, the delay until the output has risen, in ns:

| Input edge | Load 3.6 fF | 9.5 fF | 25.4 fF | 67.9 fF |
|---|---|---|---|---|
| 0.023 ns | 0.044 | 0.078 | 0.168 | 0.409 |
| 0.053 ns | 0.057 | 0.090 | 0.181 | 0.419 |
| 0.122 ns | 0.085 | 0.121 | 0.211 | 0.450 |

More load means more delay. A slow edge at the input also means more delay. Every timing number in this tutorial comes from tables like this one.

## Strength

`inv_1`, `inv_2`, `inv_4` and `inv_8` do the same thing:

![Four inverters with 1, 2, 4 and 8 pairs of transistors](images/inverters.png)

Each red line is a gate. The larger cells simply have more transistors in parallel. The delays are for a load of 25.4 fF and an input edge of 0.053 ns:

| Cell | Area (µm²) | Input load (fF) | Rise delay (ns) | Fall delay (ns) |
|---|---|---|---|---|
| `inv_1` | 3.75 | 2.3 | 0.181 | 0.114 |
| `inv_2` | 3.75 | 4.5 | 0.115 | 0.069 |
| `inv_4` | 6.26 | 9.0 | 0.085 | 0.050 |
| `inv_8` | 11.26 | 17.7 | 0.066 | 0.039 |

A larger cell is faster, but the cell in front of it has to drive a larger input. That is why the tools don't use the largest one everywhere.

## Corners in numbers

The same `inv_1`, the same edge and load, in three files:

| Corner | Rise delay (ns) | Fall delay (ns) | Leakage (nW) |
|---|---|---|---|
| `ff_n40C_1v95` | 0.140 | 0.080 | 0.003 |
| `tt_025C_1v80` | 0.181 | 0.114 | 0.005 |
| `ss_100C_1v60` | 0.263 | 0.202 | 4.026 |

From the fast to the slow corner, the delay almost doubles. The leakage depends mostly on the temperature. Between the last two lines it grows about 750 times. In the file `tt_100C_1v80`, where only the temperature is different from `tt_025C_1v80`, it is 1.158 nW, still about 220 times as much.

## GDS: the shapes

The picture above is made from the GDS file. In [chapter 4](../04_verification/02_inside_the_gds.md) you open such a cell yourself, and find the two transistors in it.

## Exercises

1. `inv_1` and `inv_2` have the same area. Why would you ever use `inv_1`?
2. In `tt_025C_1v80`, with the same edge and load, `nand2_1` has a rise delay of 0.197 ns and `nor2_1` one of 0.377 ns. Look at their transistors in the SPICE file. Where does the difference come from?
3. An `inv_1` drives four `inv_4`. How large is the load without the wires, and roughly how long is the rise delay for an edge of 0.053 ns?

<details>
<summary>Answers</summary>

1. Its input has only half the load. If the output has little to drive, `inv_1` makes the cell in front of it faster, and it uses less power.
2. In the NOR gate, two PMOS transistors are in series, so the output rises through two of them. In the NAND gate they are parallel, and one is enough. That is why synthesis prefers NAND gates on slow paths.
3. 4 x 9.0 = 36 fF. In the table this lies between 25.4 fF (0.181 ns) and 67.9 fF (0.419 ns). A quarter of the way gives about 0.24 ns.

</details>

Next: [the design](../01_rtl_simulation/01_design.md)
