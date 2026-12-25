# Import the design

After this guide you know what the layout tool starts from, and you can read the rules that decide where cells and wires may go.

Synthesis gave us a list of cells and the wires between them. Place and route decides where each cell sits on the chip and draws the metal for each wire. The next guides build the layout step by step in Innovus:

![The six steps of place and route](images/steps.svg)

*Fig. 1. The layout after each step: (a) import, where the cells have no place yet, (b) floorplan with the RAM, (c) power grid, (d) placed cells, (e) clock tree, (f) all wires.*

1. import the design (this guide)
2. [floorplan](02_floorplan.md): the size of the chip and the place of the RAM
3. [power](03_power.md): metal that brings the supply to every cell
4. [placement](04_placement.md): a position for each cell
5. [clock tree](05_clock_tree.md): the same clock for all flip-flops
6. [routing](06_routing.md): the signal wires
7. [checks](07_check.md): find out if the result is right
8. [experiments](08_experiments.md): what happens with other decisions

There is a script that does all of this in three minutes. You will use it in the last guide. Until then, type the commands yourself in one long session, and run the synthesis script first if you haven't:

```bash
cd ~/WORKSPACE/ASIC_tutorial          # or wherever your copy is
source scripts/setup/env.sh
[ -f work/syn/out/uart_sram.v ] || scripts/genus/run.sh
mkdir -p work/pnr_manual/db work/pnr_manual/rpt && cd work/pnr_manual
innovus
```

Innovus opens a window. Type the commands at the prompt in the terminal.

## The input files

| File | Contains |
|---|---|
| netlist (`.v`) | the cells and how they are connected |
| technology LEF | the metal layers and their rules |
| cell LEF | the outline of each cell and the position of its pins |
| `.lib` | the timing of the cells |
| `.sdc` | the constraints |

The full drawing of a cell is in a GDS file, with every transistor. Innovus doesn't need it. It works with the LEF view, which is only a box with pins, and puts in the full drawing at the end.

```tcl
set SC $env(SC); set RAM $env(RAM_NAME); set CELL sky130_fd_sc_hd__
set init_verilog $env(TUT_ROOT)/work/syn/out/uart_sram.v
set init_top_cell uart_sram
set init_lef_file [list $SC/techlef/sky130_fd_sc_hd__nom.tlef $SC/lef/sky130_fd_sc_hd.lef $env(SRAM)/lef/$RAM.lef]
set init_mmmc_file $env(TUT_ROOT)/scripts/innovus/view.tcl
set init_pwr_net VPWR
set init_gnd_net VGND
init_design
setDesignMode -process 130 -bottomRoutingLayer met1 -topRoutingLayer met5
setMultiCpuUsage -localCpu 4
```

Look for lines that start with `**ERROR`. There should be none. Warnings about via resistance and the missing cap table are expected. We have no Cadence extraction file for SKY130, so the wire data comes from the LEF file.

## Two corners

Open `scripts/innovus/view.tcl`. It defines two situations, which Innovus calls analysis views:

| View | Cells | Used for |
|---|---|---|
| `setup_slow` | slow, 100 °C, 1.60 V | setup, where signals may come too late |
| `hold_fast` | fast, -40 °C, 1.95 V | hold, where signals may come too early |

A chip has to work in both.

## The metal layers

Look at the technology LEF:

```bash
less $SC/techlef/sky130_fd_sc_hd__nom.tlef
```

| Layer | Direction | Pitch (um) | Smallest width (um) | Resistance (ohm per square) | Used for |
|---|---|---|---|---|---|
| li1 | vertical | 0.46 | 0.17 | 12.8 | inside the cells |
| met1 | horizontal | 0.34 | 0.14 | 0.125 | short wires, cell supply |
| met2 | vertical | 0.46 | 0.14 | 0.125 | short wires |
| met3 | horizontal | 0.68 | 0.30 | 0.047 | longer wires |
| met4 | vertical | 0.92 | 0.30 | 0.047 | longer wires, power |
| met5 | horizontal | 3.40 | 1.60 | 0.0285 | power |

The directions alternate. A wire that has to turn a corner changes to the next layer through a via, so wires on the same layer rarely get in each other's way.

![The metal layers from the side and from above](images/metal_stack.svg)

*Fig. 2. (a) Cross-section of the wiring, not to scale. (b) Preferred directions: `met1`, `met3` and `met5` run horizontally, `met2` and `met4` vertically.*

The pitch is the distance between two neighbouring wires. The low layers are fine and hold many wires. The high layers are thick and wide, so they have a low resistance and are good for power.

## Rows and sites

Cells can't go anywhere they like. The core is filled with rows, 2.72 um high, and each row is divided into sites, 0.46 um wide. Every standard cell is one row high and a whole number of sites wide. This is why the supply rails of neighbouring cells meet.

![Three rows with cells of different widths](images/rows_sites.svg)

*Fig. 3. Part of the core. Every cell is one row high and a whole number of sites wide. Every second row is upside down, so two rows share one supply rail.*

Check it with the NOR gate from the synthesis chapter:

```tcl
dbGet [dbGet head.libCells.name sky130_fd_sc_hd__nor2_1 -p].size
```

It is 1.38 um wide and 2.72 um high, so it takes 3 sites. The area is 1.38 x 2.72 = 3.75 square microns, the same number as in the `.lib` file.

## Exercises

1. How many sites wide is the flip-flop `dfrtp_1`, and how many NOR gates would fit into the same space?
2. A wire on met2 is 100 um long and 0.14 um wide. What is its resistance? How much would it be on met4 with 0.30 um?
3. Why does the clock get checked in two corners, when the RAM has only one `.lib` file? What does this mean for paths through the RAM?

<details>
<summary>Answers</summary>

1. Ask with the same `dbGet` command and divide the width by 0.46. It is 9.2 um wide, so 20 sites, or 6 NOR gates.
2. The resistance is the length divided by the width, times the resistance per square. On met2: 100 / 0.14 x 0.125 = 89 ohm. On met4: 100 / 0.30 x 0.047 = 16 ohm.
3. The cells differ between the corners, and the clock must work with both. The RAM uses its typical delay in both views, so for paths through the RAM the real limits are a little worse than the reports say.

</details>

Next: [the floorplan](02_floorplan.md)
