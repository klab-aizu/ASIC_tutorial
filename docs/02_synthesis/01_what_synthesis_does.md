# What synthesis does

After this guide you can explain what goes into synthesis and what comes out, and you can look up a cell in the library.

Verilog says how a circuit should behave. Synthesis builds that behaviour out of cells that exist in the factory's library. Genus needs four things for it:

| Input | File | Why |
|---|---|---|
| Design | `design/rtl/*.v` | what to build |
| Cell library | `.lib` | the function, delay, area and power of every cell |
| Cell outlines | `.lef` | the real size of the cells, to estimate wire length |
| Constraints | `.sdc` | how fast it must run and what is around it |

![Four inputs, a netlist and reports](images/inputs_outputs.svg)

*Fig. 1. Inputs and outputs of synthesis.*

It writes a netlist: a Verilog file that contains only library cells and the wires between them. Compare the two. This is in `mem_ctrl.v`:

```verilog
is_write <= (rx_data == "W");
```

In the netlist you find lines like this one instead, with a cell name, an instance name and its pins:

```verilog
sky130_fd_sc_hd__nor2_1 g3477__6131(.A (n_..), .B (n_..), .Y (n_..));
```

## Names of the cells

`sky130_fd_sc_hd__nor2_1` has three parts. `sky130_fd_sc_hd` is the library (high density), `nor2` is the function, a NOR with two inputs, and `1` is the drive strength. A `nor2_4` has the same function with larger transistors. It drives a long wire faster, takes more area, and is harder for the previous cell to drive.

## Open the library

The `.lib` file is plain text. Find our NOR gate in it:

```bash
cd ~/WORKSPACE/ASIC_tutorial          # or wherever your copy is
source scripts/setup/env.sh
grep -n 'cell ("sky130_fd_sc_hd__nor2_1")' $SC/lib/sky130_fd_sc_hd__ss_100C_1v60.lib
```

Open the file in `less` and type the line number followed by `G`. Look for these entries:

- `area : 3.7536`, in square microns
- `function : "(!A&!B)"` on pin `Y`
- `cell_rise` and `cell_fall`, the delay when the output goes up or down

The delay is a table. `index_1` is how slowly the input changes (the transition, in ns), and `index_2` is how much the output has to drive (the load, in pF). A slow input or a heavy load gives a longer delay. In [guide 4](04_read_timing.md) you will calculate a delay from this table and compare it with Genus.

## Corners

The name of the file ends in `ss_100C_1v60`: slow transistors, 100 °C, 1.60 V. Chips from the same factory differ, and the temperature and supply change during use. We synthesize with the slow corner, because a design that is fast enough there is fast enough everywhere else.

The RAM comes with a typical corner only, so its delays are too optimistic next to the slow cells. Keep that in mind when you read the reports.

## Exercises

1. Find `sky130_fd_sc_hd__nor2_4` in the library. How does its area compare with `nor2_1`?
2. `sky130_fd_sc_hd__dfrtp_1` is the flip-flop we use most. What do its pins `CLK`, `D`, `RESET_B` and `Q` do, and at what level is the reset active?

<details>
<summary>Answers</summary>

1. 11.26 against 3.75 square microns, so three times the area for four times the drive strength. Part of every cell is overhead that doesn't grow with the transistors.
2. `CLK` is the clock, `D` the input, `Q` the output. `_B` at the end of `RESET_B` means active low, which matches `rst_n` in our Verilog.

</details>

Next: [write the constraints](02_constraints.md)
