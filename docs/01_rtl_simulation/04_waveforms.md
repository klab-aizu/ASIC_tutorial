# Work with waveforms

After this guide you can find a moment in a long simulation, measure time, and follow one transaction through the chip.

Continue in the session from [the last guide](03_first_run.md), or load the design again.

## Names for the states

`mem_ctrl` has eight states. In a waveform they are just numbers, so give them names:

```tcl
radix define CtrlState { 3'd0 "IDLE", 3'd1 "ADDR", 3'd2 "WDATA", 3'd3 "ACCESS", 3'd4 "WAIT", 3'd5 "CAPTURE", 3'd6 "SEND", 3'd7 "SENDING", -default unsigned }
add wave -radix CtrlState /tb_uart_sram/dut/u_ctrl/state
add wave /tb_uart_sram/dut/ram_csb /tb_uart_sram/dut/ram_web
add wave -radix hexadecimal /tb_uart_sram/dut/ram_addr /tb_uart_sram/dut/ram_din /tb_uart_sram/dut/ram_dout
restart -force
run 1160 us
view wave
wave zoom full
```

![The eight states of mem_ctrl](images/fsm.svg)

*Fig. 1. States of the controller. The shaded states last one clock cycle each and access the RAM. A damaged byte leads from every state to `SEND`, which is not drawn.*

Keep this drawing next to the waveform.

![One write and one read](images/write_read.png)

This is one write followed by one read. Follow it from left to right:

1. `57` (`W`) arrives, and the state goes from `IDLE` to `ADDR`.
2. `00` is the address. In `WDATA` the four data bytes arrive, and `ram_din` fills up to `deadbeef`.
3. The state goes to `SEND` and `SENDING`, and `txd` sends the answer `K`. You can't see `ACCESS`, because it lasts only one clock cycle.
4. `52` (`R`) and the address arrive, and `txd` returns four bytes.

`ram_dout` is red, which means `x`. The RAM model gives a valid output only for a short time after a read.

## Find a moment

The write to the RAM lasts 20 ns in a simulation of more than a million. Let ModelSim search for it:

```tcl
searchlog -expr {/tb_uart_sram/dut/ram_csb == 0} 0ns
```

It answers `{516750 ns} 1`. Search again from a later time to find the read:

```tcl
searchlog -expr {/tb_uart_sram/dut/ram_csb == 0} 600us
wave zoom range 777126ns 777226ns
```

![One read from the RAM](images/ram_read.png)

You can also select `ram_csb` in the Wave window and press Tab to jump to its next change, or Shift+Tab to go back.

## Read it edge by edge

| Time (ns) | What happens |
|---|---|
| 777150 | rising edge. The controller leaves `ACCESS` and pulls `ram_csb` low |
| 777170 | rising edge. The RAM sees `ram_csb` low and takes the address |
| 777180 | falling edge. The RAM starts to put the data out |
| 777183 | `ram_dout` shows `deadbeef` |
| 777190 | rising edge. The controller stores it (`CAPTURE`) |

`ram_csb` goes low at an edge, but the RAM reacts to it one edge later. That is the rule from [guide 2](02_how_simulation_works.md): everything that listens to the clock sees the values from before the edge.

The 3 ns between 777180 and 777183 mean nothing. A comment in the RAM model calls this delay arbitrary. The real one is in the `.lib` file, and synthesis uses that.

At 777191 the model sets `ram_dout` back to `x`. This is useful. If the controller read one cycle too late, it would store `x` and the test would fail.

## Measure time

Put one cursor at each end of what you want to measure:

```tcl
wave zoom range 0ns 30us
wave cursor time -time 8883ns 1
wave cursor add -time 34923ns
```

ModelSim shows the difference between two cursors at the bottom of the Wave window. Here it is 26040 ns. The line is high between the cursors for the three 1 bits of `57`, and 3 x 8680 = 26040.

With the mouse, click in the waveform to move the active cursor, and drag it to snap to an edge.

## Look into the RAM

```tcl
examine -radix hexadecimal /tb_uart_sram/dut/u_ram/mem(0)
view memory list
add memory /tb_uart_sram/dut/u_ram/mem
```

![The contents of the RAM](images/memory.png)

Word 0 is `deadbeef`. All other words are `x` because nobody has written them. In the Memory window you can check a write directly, without a read.

## Save your view

```tcl
write format wave my_view.do
```

Next time, type `do my_view.do` after loading the design, and the signals, colours and names are back.

## Exercises

1. How long is it from the `rx_valid` pulse of the last data byte until `txd` starts to send `K`? First count the clock cycles in `mem_ctrl.v`, then measure.
2. In `mem_ctrl.v`, what would go wrong if `CAPTURE` came one cycle earlier?
3. Find the first write to address `FF` with `searchlog`. (You can combine conditions with `&&`, and you have to run the simulation further first.)

<details>
<summary>Answers</summary>

1. 120 ns, from 516710 to 516830 ns. That is six clock cycles: into `ACCESS`, `WAIT`, `CAPTURE` and `SEND`, then `tx_start` goes high, then `txd` drops. `txd` starts before the PC has finished its stop bit, because the receiver accepts the byte in the middle of it.
2. At the edge at 777170 the RAM only takes the address. Its output is still the old value or `x`, so the controller would store garbage.
3. `run 2 ms`, then `searchlog -expr {/tb_uart_sram/dut/ram_csb == 0 && /tb_uart_sram/dut/ram_web == 0 && /tb_uart_sram/dut/ram_addr == 8'hFF} 0ns`.

</details>

Next: [find a bug](05_debugging.md)
