# Timing with PrimeTime

Innovus has already reported its own timing. PrimeTime calculates it again from the finished netlist, and most teams trust its result over that of the tool that built the layout.

```bash
source scripts/setup/env.sh
scripts/primetime/run_sta.sh
```

```
SLACK ff_n40C_1v95 setup 8.942687 hold 0.165034
SLACK ss_100C_1v60 setup 7.816523 hold 0.714839
```

The numbers are in nanoseconds. Setup is tightest in the slow corner (`ss`) and hold in the fast one (`ff`).

## What it reads

PrimeTime can't read `.lib` files, so the first run converts them to `.db` with Library Compiler and keeps them in `work/db`.

The rest is in `scripts/primetime/load.tcl`:

```tcl
read_verilog $PNR/uart_sram.v
link_design
read_parasitics $PNR/uart_sram.spef
read_sdc $ROOT/design/constraints/uart_sram.sdc
set_propagated_clock [all_clocks]
```

The SPEF file has the resistance and capacitance of every wire Innovus drew. `set_propagated_clock` makes PrimeTime follow the real clock buffers instead of assuming an ideal clock.

We use one SPEF file for both corners. With only the LEF data to work from, Innovus writes the same values for each.

## Check the setup before the slack

A good slack means little if some paths were never checked. Three reports in `work/sta/rpt` show whether they were.

`spef_ss_100C_1v60.rpt` should have 0 in the `Not Annotated` column for the pin to pin nets. The driverless and loadless nets listed there have no wire, for example the unused RAM outputs.

`check_ss_100C_1v60.rpt` should name only one clock pin without a clock, `u_ram/clk1`.

`coverage_ss_100C_1v60.rpt` counts the checks. We have 14 untested setup checks. One is `rxd`, because of the false path in the constraints, and the other 13 are RAM inputs tied to a constant.

## Compare it with Innovus

The setup slack from Innovus is 7.800 ns and from PrimeTime 7.817 ns, on the same path from the RAM. Differences of a few hundredths are normal, since the tools calculate delays in slightly different ways.

In our first version they were 0.26 ns apart. While building the clock tree, Innovus had moved the start of the clock by -0.27 ns. In the setup report this applied to the clock of the RAM but not to the clock of the flip-flop at the end of the path, so the slack looked better than it was. This line in `pnr.tcl` turns that off:

```tcl
set_ccopt_property update_io_latency false
```

Next: [power](02_power.md)
