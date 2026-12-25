# A first session in PrimeTime

After this guide you can load a finished layout into PrimeTime by hand, and you know what each file is for.

Innovus has already reported its timing. PrimeTime calculates it again from the files that Innovus wrote. Most teams only trust this second result, because the tool that built the layout should not be the only one to judge it. This is called signoff.

![The files PrimeTime needs, and where they come from](images/files.svg)

*Fig. 1. The input files of PrimeTime. The activity file is only needed for the power.*

## Convert the libraries

PrimeTime reads libraries in the `.db` format. SKY130 comes with `.lib` files, so Library Compiler has to convert them once. The start script does this if it has to, and then opens an empty session:

```bash
cd ~/WORKSPACE/ASIC_tutorial          # or wherever your copy is
source scripts/setup/env.sh
scripts/primetime/open.sh
```

The window opens. You can type commands in the terminal, or in the Console tab at the bottom of the window.

## Load the design

Tell PrimeTime where the libraries are, and which ones to use:

```tcl
set_app_var search_path "$env(TUT_ROOT)/work/db"
set_app_var link_path "* sc_ss_100C_1v60.db ram_TT.db"
```

The `*` means "look in the designs I have loaded first". We use the slow corner here.

Read the netlist that came out of Innovus, and connect it to the libraries:

```tcl
set OUT $env(TUT_ROOT)/work/pnr/out
read_verilog $OUT/uart_sram.v
current_design uart_sram
link_design
```

`link_design` finds the library cell for every instance. If it can't find one, it makes an empty box and warns you. Such a box has no delays, and every path through it disappears from the reports. Never go on when a link fails.

Next come the wires:

```tcl
read_parasitics $OUT/uart_sram.spef
```

The SPEF file has the resistance and the capacitance of every wire. Look for a net that you know:

```bash
grep "ram_dout\[6\]" work/pnr/out/uart_sram.spef
```

The number in front of the name is a short form. The rest of the file uses it instead of the name.

The last file has the constraints:

```tcl
read_sdc $env(TUT_ROOT)/design/constraints/uart_sram.sdc
set_propagated_clock [all_clocks]
update_timing
```

It is the same SDC file you gave to Genus. At that time there was no clock tree. Now there is one, and `set_propagated_clock` tells PrimeTime to use the delays of its real buffers.

## The first report

```tcl
report_timing
```

The last line should say:

```
  slack (MET)                                                              7.82
```

It is the path from the RAM to `out_reg[6]` that you know from [synthesis](../02_synthesis/04_read_timing.md). There, Genus had to estimate the wires, and the slack was 7.856 ns.

For the whole path with the clock, use:

```tcl
report_timing -path_type full_clock_expanded -input_pins -nets -transition_time -capacitance -nosplit
```

Find the lines of the clock buffer `CTS_ccl_a_buf_00001`. The clock needs 0.28 ns to reach the RAM, and the RAM starts to read that much later. The clock of `out_reg[6]` goes through a different buffer.

## The RC-005 warnings

Many lines like this one went by during `update_timing`:

```
Warning: Failed to compute the rising RC network delay from the pin 'CTS_ccl_a_buf_00001/X'
to the pin 'u_ram/clk0' in the network 'CTS_5'. (RC-005)
```

Don't ignore a warning that says "failed" before you know the reason. Ask PrimeTime:

```tcl
man RC-005
```

One of the listed reasons is "incompatible voltage swings", and that is our case. All of these nets go to the RAM. Its library was made for 1.8 V, and it measures the end of a rising edge at 90% of that, which is 1.62 V. In the slow corner our cells run at 1.60 V. Their signals never get to 1.62 V, so PrimeTime can't find the end of the edge.

![A signal that ends at 1.60 V never reaches 1.62 V](images/rc005.svg)

*Fig. 2. The rising edge in the slow corner ends at 1.60 V. The RAM library measures its end at 1.62 V, which the signal never reaches. The voltage axis is not to scale.*

It then uses a simpler value for these wires. They are short, so the error is small. The real solution is a RAM library for the slow corner, and nobody has made one. In the fast corner, with 1.95 V, there isn't a single one of these warnings.

In the next guides, `open.sh` hides the two messages RC-005 and RC-008.

## Exercises

1. Leave out `read_parasitics` and run the same commands in a new session. Which slack do you get, and why is it better?
2. What would happen if you used `sc_ff_n40C_1v95.db` and checked only setup?
3. PrimeTime says 7.817 ns, and Innovus said 7.800 ns. Is this a problem?

<details>
<summary>Answers</summary>

1. 7.877 ns. Without the SPEF file PrimeTime only has a rough estimate of the wires from the library, and it is too good.
2. The slack is 8.943 ns, in the corner where everything is fast. A chip from a slow wafer could still fail. Setup has to be checked in the slow corner.
3. No. The two tools calculate delays in slightly different ways, and a few hundredths of a nanosecond are normal. A difference of 0.2 ns would need an explanation.

</details>

Next: [is everything checked?](02_is_everything_checked.md)
