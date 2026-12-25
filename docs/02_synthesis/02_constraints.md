# Write the constraints

After this guide you can calculate how much time a path has, and you know what each line in the constraint file changes.

Genus doesn't know that we want 50 MHz, or what is connected to the pins. We tell it in `design/constraints/uart_sram.sdc`. Innovus and PrimeTime read the same constraints later, so a mistake here follows you to the end.

## Setup and hold

A flip-flop copies `D` to `Q` at the rising clock edge. For this to work, `D` must be stable for a short time before the edge (setup) and after it (hold).

![Two flip-flops with gates between them, and the clock edges that count](images/setup_hold.svg)

*Fig. 1. A path between two flip-flops and its timing. The data at `D` of the second flip-flop must not change in the setup and hold windows (hatched). The uncertainty isn't drawn.*

The first flip-flop sends new data at the launch edge. It has to pass the gates and arrive before the capture edge, minus the setup time. What is left over is the slack:

```
slack = period - uncertainty - setup time - path delay
```

With negative slack the data arrives too late. You can fix that with a slower clock or a shorter path.

Hold is about the same edge at both flip-flops: new data must not arrive so quickly that it overwrites the old value. The period isn't in that calculation, so a slower clock doesn't help. Hold depends on the real clock tree, so we leave it to Innovus.

## The clock

```tcl
create_clock -name clk -period 20.0 [get_ports clk]          ;# 50 MHz
set_clock_uncertainty -setup 0.25 [get_clocks clk]
set_clock_uncertainty -hold  0.10 [get_clocks clk]
set_clock_transition 0.15 [get_clocks clk]
```

There is no clock tree yet, so in this step the clock reaches all flip-flops at the same moment. A real one doesn't. The uncertainty takes 0.25 ns off each cycle to leave room for that. The transition says how long the clock edge takes, because the delay of a flip-flop depends on it.

## Inputs and outputs

```tcl
set_input_delay  4.0 -clock clk [get_ports {rst_n rxd}]
set_output_delay 4.0 -clock clk [get_ports txd]
set_driving_cell -lib_cell sky130_fd_sc_hd__buf_2 -pin X [get_ports {rst_n rxd}]
set_load 0.05 [get_ports txd]
```

A path that starts or ends at a pin is only partly inside our chip. `set_input_delay 4.0` says that the signal arrives 4 ns after the clock edge, because something outside needed that time. `set_output_delay 4.0` says that whatever comes after `txd` needs 4 ns. For the path to `txd`, our side therefore has 20 - 4 - 0.25 = 15.75 ns.

![The input delay and the output delay belong to other chips](images/io_delay.svg)

*Fig. 2. Input and output delay. The hatched parts lie outside the chip and are used up before our logic gets its share. (For `rxd` the next section switches this check off.)*

The other two lines describe the electrical side: a `buf_2` drives our inputs, and `txd` drives 0.05 pF. We chose these numbers for the tutorial. In a real project they come from the board or from the block next to yours.

## The asynchronous input

```tcl
set_false_path -from [get_ports rxd]
```

`rxd` comes from a PC with a clock of its own, so it can change at any moment, including the moment our flip-flop samples it. No constraint can prevent this. `uart_rx.v` handles it with two flip-flops in a row (`s1` and `s2`), which gives the first one a full cycle to settle.

![Two flip-flops in a row catch rxd](images/synchronizer.svg)

*Fig. 3. Two flip-flops in a row. If `rxd` changes at the clock edge, `s1` may need some time to settle. `s2` samples it one cycle later.*

A setup check on this path means nothing, so we switch it off. Be careful with `set_false_path`: the tools stop looking at the path, and nothing warns you if you excluded the wrong one.

## The RAM's input limit

The RAM's `.lib` file allows input edges up to 0.04 ns. With the original file, Genus ended with 0.044 ns on the eight address pins and reported them as violations, and longer wires would make it worse.

`scripts/setup/make_ram_lib.sh` writes a copy to `work/lib` with the limit raised to 0.5 ns. The RAM's delay tables stop at 0.04 ns, so for slower edges we assume the same delay. In the tables the delay doesn't change with the input edge, but nobody measured it beyond that point.

## Exercises

1. A path has a delay of 6.0 ns and ends at a flip-flop with a setup time of 0.3 ns. What is the slack with our constraints? What is the shortest period that works?
2. The output delay is 4 ns. What would you change if the chip after ours needs 9 ns, and how much is left for our side?
3. What happens if you forget `create_clock`?

<details>
<summary>Answers</summary>

1. 20 - 0.25 - 0.3 - 6.0 = 13.45 ns. The shortest period is 6.0 + 0.3 + 0.25 = 6.55 ns, about 153 MHz.
2. `set_output_delay 9.0`. That leaves 20 - 9 - 0.25 = 10.75 ns.
3. Without a clock there is nothing to compare the paths with. Genus reports no violations at all, which is easy to mistake for success. `check_timing_intent` finds it, as you will see in [guide 6](06_mistakes.md).

</details>

Next: [run synthesis step by step](03_step_by_step.md)
