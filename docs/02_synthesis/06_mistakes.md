# Common mistakes

After this guide you can find the most common Verilog and constraint mistakes in the output of Genus.

`design/labs/mistakes.v` is a small module that compiles without an error and is still wrong. Read it first and try to find the three mistakes. Then load it:

```bash
scripts/genus/mistakes.sh
```

```
LATCHES y_reg
Reports are in work/syn_mistakes
```

![Three mistakes and the circuits they make](images/mistakes.svg)

*Fig. 1. The circuits behind three mistakes: (a) a latch that stores `y` when `sel` is 3, (b) two drivers on one net, (c) an input that nobody drives.*

Each of them has a section below.

## 1. A latch you didn't ask for

```verilog
always @*
  case (sel)
    2'd0: y = a;
    2'd1: y = b;
    2'd2: y = c;
  endcase
```

Nothing says what `y` is when `sel` is 3. Verilog then keeps the old value, and keeping a value takes memory, so Genus builds a latch. Look at it:

```bash
scripts/genus/mistakes.sh gui
```

```tcl
gui_sv_load [get_db designs mistakes]
```

![The latch y_reg in the schematic](images/latch.png)

The box `y_reg` at the top is the latch. The logic to its left opens it when `sel` is 0, 1 or 2. The block was meant to have no memory at all. The box `q_reg` below it is a flip-flop, and that one is intended.

A latch is open for as long as its enable is active, so a glitch on `sel` can get stored. To fix it, add a `default` line, or give `y` a value before the `case`.

## 2. Two drivers on one net

```verilog
assign z = a;
assign z = b;
```

If `a` is 1 and `b` is 0, one gate pulls `z` up while another pulls it down. Search for `ultidriven` in `check_design.rpt`:

```
The following ports in design 'mistakes' are multidriven
port:mistakes/z
```

This often happens when two `always` blocks assign the same register.

## 3. A wire nobody drives

```verilog
wire unused;
assign w = unused & a;
```

The report lists an undriven pin, `mistakes/g3/in_0`. That is the input of the AND gate, because the name `unused` is gone. In simulation `w` would be `x`. Genus has to choose something, so the chip could behave differently from the simulation. The cause is usually a typing error in a net name. Put `` `default_nettype none `` at the top of your files, and Verilog reports the typing error itself.

## 4. No constraints

The file `check_timing.rpt` starts with this:

```
Sequential clock pins without clock waveform
```

We never defined a clock for this module, so Genus checks no timing at all. If you ran `report_timing` now, you would see no violation. A clean timing report is only worth something after `check_timing_intent` is clean.

## A checklist for every design

Run through this after each synthesis:

1. `check_design -unresolved`: nothing missing
2. `check_design -all`: no multidriven and no undriven pins
3. No latches: `get_db insts -if {.is_latch}` returns nothing
4. `check_timing_intent`: every flip-flop has a clock, and you can explain every item that is left
5. The number of flip-flops is what you counted
6. Slack is positive, with some room for the wires
7. `report_design_rules`: no violations

## Exercises

1. Repair `mistakes.v` in a copy until the latch, the multidriven port and the undriven pin are gone. The script takes your file as an argument:

   ```bash
   cp design/labs/mistakes.v work/fixed.v
   gedit work/fixed.v
   scripts/genus/mistakes.sh work/fixed.v
   ```

   You are finished when no name follows after `LATCHES`, and `work/syn_mistakes/check_design.rpt` has no multidriven port and no undriven pin.
2. Write the constraints that this module needs into `work/fixed.sdc`, and get `check_timing_intent` clean. Give the script both files, `scripts/genus/mistakes.sh work/fixed.v work/fixed.sdc`, and read the summary at the end of `work/syn_mistakes/check_timing.rpt`. Every line should have a 0.
3. Go through the checklist with `uart_sram`. Which item is left in `check_timing_intent`, and why is it acceptable?

<details>
<summary>Answers</summary>

1. Add `default: y = 1'b0;`, remove one of the two `assign z` lines, and connect `unused` to a real signal or remove it.
2. You need `create_clock` on `clk`, an input delay and a driving cell for the inputs, and an output delay and a load for the outputs. Use `uart_sram.sdc` as a model:

   ```tcl
   create_clock -name clk -period 20.0 [get_ports clk]
   set inputs [remove_from_collection [all_inputs] [get_ports clk]]
   set_input_delay  4.0 -clock clk $inputs
   set_driving_cell -lib_cell sky130_fd_sc_hd__buf_2 -pin X $inputs
   set_output_delay 4.0 -clock clk [all_outputs]
   set_load 0.05 [all_outputs]
   ```
3. `u_ram/clk1`. It belongs to the second port of the RAM, which is switched off.

</details>

Next: [import the design for place and route](../03_place_and_route/01_import.md)
