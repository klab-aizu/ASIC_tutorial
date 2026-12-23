# Run Genus

```bash
source scripts/setup/env.sh
scripts/genus/run.sh
```

It takes about half a minute and prints the slack of the slowest path in picoseconds:

```
             Slack:=    7856                  
Reports are in work/syn/rpt
```

A positive slack means the design meets its timing.

## What the script does

`scripts/genus/synth.tcl` first loads the libraries:

```tcl
set_db library [list sky130_fd_sc_hd__ss_100C_1v60.lib $env(RAM_LIB)]
```

We synthesize with the slow corner, 100 °C and 1.6 V, because setup timing is worst there. The LEF files are loaded too, so that Genus can estimate wire lengths from the real cell sizes.

It then reads the design and checks it before doing any work:

```tcl
elaborate uart_sram
check_design -unresolved
read_sdc $ROOT/design/constraints/uart_sram.sdc
check_timing_intent
```

`check_design` should say `No unresolved references`. If it lists the RAM, Genus did not load the RAM's `.lib` file. `check_timing_intent` looks for holes in the constraints, such as a flip-flop without a clock. Ours reports one item, `u_ram/clk1`, which is the clock of the RAM port we switched off.

Synthesis runs in three steps. `syn_generic` builds the logic from generic gates, `syn_map` replaces those with SKY130 cells, and `syn_opt` improves the timing and area.

This line comes just before them:

```tcl
set_db use_scan_seqs_for_non_dft false
```

Genus likes to use scan flip-flops as a flip-flop with a built-in multiplexer. We have no scan chain, and Innovus complained about 25 scan flip-flops that belonged to none, so we turned that off.

## Look at the schematic

Run it again with `gui`:

```bash
scripts/genus/run.sh gui
```

When the prompt comes back, type:

```tcl
gui_sv_load [get_db designs uart_sram]
```

![Top level of the design in the Genus schematic viewer](images/genus_schematic.png)

The large orange box is the RAM. The three green ones are our modules, and they should be connected the way you wrote them in `uart_sram.v`. The triangles on the left are the RAM inputs tied to a constant, including the unused second port.

Type `exit` at the prompt when you finish. Genus holds a licence for as long as it is open.

Next: [read the reports](03_read_reports.md)
