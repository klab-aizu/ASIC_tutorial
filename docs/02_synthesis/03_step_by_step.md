# Run synthesis step by step

In this guide you type the commands yourself and look at the circuit after each stage. At the end you know what Genus does in each one.

There is also a script, `scripts/genus/run.sh`, that does everything in half a minute. Use it later, when you know what is in it.

## Start Genus

```bash
cd ~/WORKSPACE/ASIC_tutorial          # or wherever your copy is
source scripts/setup/env.sh
[ -f "$RAM_LIB" ] || scripts/setup/make_ram_lib.sh
mkdir -p work/syn_manual && cd work/syn_manual
genus -gui
```

A window opens, and the terminal shows the prompt `genus:root: 1>`. Type the commands below at the prompt and watch the window.

## 1. Load the libraries

```tcl
set SC $env(SC)
set ROOT $env(TUT_ROOT)
set_db init_lib_search_path $SC/lib
set_db library [list sky130_fd_sc_hd__ss_100C_1v60.lib $env(RAM_LIB)]
set_db lef_library [list $SC/techlef/sky130_fd_sc_hd__nom.tlef $SC/lef/sky130_fd_sc_hd.lef $env(SRAM)/lef/$env(RAM_NAME).lef]
```

Genus prints many warnings here, such as `Library cell has no output pins defined`. Those are fillers and similar cells that really have no output.

## 2. Read the design

```tcl
set_db init_hdl_search_path $ROOT/design/rtl
read_hdl {uart_tx.v uart_rx.v mem_ctrl.v uart_sram.v}
elaborate uart_sram
check_design -unresolved
```

`read_hdl` checks the syntax. `elaborate` builds the circuit: it fills in the parameters, connects the modules and turns every `always` block into flip-flops and logic. `check_design` should say `No unresolved references`. If it lists the RAM, its `.lib` file is missing.

Look at the top level in the schematic viewer:

```tcl
gui_sv_load [get_db designs uart_sram]
```

![The top level: the RAM and our three modules](images/genus_schematic.png)

The large orange box is the RAM, and the three green ones are our modules. They should be connected the way `uart_sram.v` says. The triangles on the left are RAM inputs tied to a constant.

Now open the receiver:

```tcl
gui_sv_load [get_db hinsts u_rx]
```

![The receiver after elaborate](images/rx_elaborated.png)

You can still recognise the Verilog. The orange boxes are flip-flops, and the green shapes are operations such as comparisons and multiplexers. None of them is a real cell yet, so they have no area and no delay. Click a flip-flop to see its name, and find `s1` and `s2`, the two that catch `rxd`.

Count what you have:

```tcl
puts "[llength [get_db insts]] instances, [llength [get_db insts -if {.is_flop}]] flip-flops"
```

It should print 568 instances and 140 flip-flops. The number of flip-flops comes from your Verilog alone, so you can check it by hand (exercise 1).

## 3. Read the constraints

```tcl
read_sdc $ROOT/design/constraints/uart_sram.sdc
check_timing_intent
```

Always run this check. It finds flip-flops without a clock and pins without a delay. Ours reports one item, `u_ram/clk1`, the clock of the RAM port we don't use.

## 4. Generic synthesis

```tcl
set_db use_scan_seqs_for_non_dft false
syn_generic
```

The first line keeps scan flip-flops out of the design. Those are for production tests, which we don't have here, but Genus likes to borrow their built-in multiplexer.

`syn_generic` simplifies the logic without looking at the library. It shares equal parts and removes what has no effect. The count goes down to 526 instances, still with 140 flip-flops.

## 5. Mapping

```tcl
syn_map
```

Now Genus chooses real cells. For each piece of logic it tries different cells and compares their delay and area, using the tables from the `.lib` file. There are 450 instances now, and they have an area:

```tcl
report_gates
```

Load the receiver again and compare it with the first picture:

```tcl
gui_sv_load [get_db hinsts u_rx]
```

![The receiver after mapping](images/rx_mapped.png)

The function is the same, but you can't see the Verilog in it any more. Zoom in and click a few gates. They all have names from the library now.

## 6. Optimization

```tcl
syn_opt
```

This step repairs what is left: paths that are too slow, outputs with too much load, and cells that are larger than they need to be. Our clock is slow, so there is little to do, and the count only goes from 450 to 448.

| After | Instances | Flip-flops | Uses real cells |
|---|---|---|---|
| `elaborate` | 568 | 140 | no |
| `syn_generic` | 526 | 140 | no |
| `syn_map` | 450 | 140 | yes |
| `syn_opt` | 448 | 140 | yes |

![The circuit after each stage](images/stages.svg)

*Fig. 1. The circuit after each command of Genus, with the number of instances.*

## 7. Save the result

```tcl
report_timing > timing.rpt
write_hdl > uart_sram.v
write_sdc > uart_sram.sdc
```

Stay in Genus for the next guide. When you are done, type `exit`, because Genus holds a licence for as long as it is open.

## Exercises

1. Count the flip-flops of `uart_rx.v` by hand: add up the bits of every `reg` that is assigned in a clocked block. Then check with `llength [get_db insts *u_rx/* -if {.is_flop}]`.
2. Type `get_db [get_db insts *u_rx/s1_reg*] .base_cell.base_name`. Which cell did Genus choose for `s1`? Why isn't it the same as for the data register `rx_data`? (Look at the reset values.)
3. Change `CLKS_PER_BIT` to 868 in a copy of the design and count the flip-flops again. Did the number change, and what would happen with 2000?

<details>
<summary>Answers</summary>

1. `state` 2, `cnt` 10, `idx` 3, `sh` 8, `s1` and `s2` 2, `rx_data` 8, `rx_valid` and `rx_err` 2. That makes 35.
2. `s1` is set to 1 by the reset and `rx_data` is cleared to 0. SKY130 has different flip-flops for this: names with `dfs` have a set input, and names with `dfr` have a reset input.
3. No. `cnt` is declared with 10 bits, which reaches 1023. With 2000 the counter would never get to its last value and the receiver would hang. Genus can't warn you about that. A simulation finds it.

</details>

Next: [read the timing report](04_read_timing.md)
