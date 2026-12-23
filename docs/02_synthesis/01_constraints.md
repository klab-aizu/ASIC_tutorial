# Write the constraints

Genus turns the Verilog into gates from the standard cell library. It also needs to know how fast the clock is and what surrounds the chip. That goes into `design/constraints/uart_sram.sdc`, and Innovus uses the same constraints later.

## The clock

```tcl
create_clock -name clk -period 20.0 [get_ports clk]          ;# 50 MHz
set_clock_uncertainty -setup 0.25 [get_clocks clk]
set_clock_uncertainty -hold  0.10 [get_clocks clk]
set_clock_transition 0.15 [get_clocks clk]
```

There is no clock tree yet, so the clock reaches every flip-flop at the same moment. The uncertainty takes 0.25 ns off each cycle to leave room for the skew and jitter of a real clock.

## Inputs and outputs

```tcl
set_input_delay  4.0 -clock clk [get_ports {rst_n rxd}]
set_output_delay 4.0 -clock clk [get_ports txd]
set_driving_cell -lib_cell sky130_fd_sc_hd__buf_2 -pin X [get_ports {rst_n rxd}]
set_load 0.05 [get_ports txd]
```

The two delays reserve 4 ns of the cycle for whatever is outside the chip. The other lines say that a `buf_2` drives our inputs and that `txd` drives 0.05 pF. We chose these numbers for the tutorial. In a real project they come from the board or from the block next to yours.

## The asynchronous input

```tcl
set_false_path -from [get_ports rxd]
```

`rxd` has no fixed relation to our clock, so a setup check on it means nothing. The two flip-flops in `uart_rx.v` deal with it instead.

Use `set_false_path` carefully. Genus and Innovus stop checking the path, and neither will tell you if you excluded the wrong one.

## The RAM's input limit

The RAM's `.lib` file only allows input edges up to 0.04 ns. With the original file, Genus ended with 0.044 ns on the eight address pins and reported them as violations. Longer wires after placement would make that worse.

`scripts/setup/make_ram_lib.sh` writes a copy of the file to `work/lib` with the limit raised to 0.5 ns. The Genus script runs it for you. The RAM's delay tables stop at 0.04 ns, so for slower edges we are assuming that the delay and setup time stay the same. In the tables they don't change with the input edge at all, but nobody measured them beyond that point.

Next: [run Genus](02_run_genus.md)
