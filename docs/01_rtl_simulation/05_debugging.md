# Find a bug

In this lab you get a chip with a bug and find it. The method is the same for any design: reproduce the error, find the first thing that is wrong, and follow it back to its cause.

## The report

The receiver in `design/labs/uart_rx_bug.v` replaces our own. Run the usual test:

```bash
scripts/sim/lab_debug.sh
```

```
# RESULT: PASS (173 reply bytes checked)
```

It passes. But imagine that a user tells you: "With my PC every command returns `?`. With my colleague's PC it works."

Don't open the Verilog file yet. Knowing where to look is what this lab is about.

## Reproduce it

What is different between two PCs? One possibility is the clock. The PC has its own oscillator, so its bits are never exactly 8680 ns long. Our testbench uses exactly 8680 by default, which no real PC does. You can change that:

```bash
scripts/sim/lab_debug.sh +tbit=8800
```

```
# [528203000] ERROR: wrong reply
#    got 3f, expected 4b
...
# RESULT: FAIL (172 errors)
```

Now the bits are 1.4% longer and the test fails. `3f` is `?`, so this is what the user sees. Does our original receiver have the same problem?

```bash
scripts/sim/run_rtl.sh +tbit=8800 | grep RESULT
```

It passes, so the bug is in the new receiver. We tried more values:

| Receiver | Works with bits from | to |
|---|---|---|
| original | 8250 ns (5% short) | 9100 ns (4.8% long) |
| with the bug | at least 4% short | 8675 ns passes, 8685 ns fails |

## Go to the first error

Start with the first error only. The later ones are often just consequences of it.

```bash
scripts/sim/lab_debug.sh gui +tbit=8800
```

```tcl
radix define UartState { 2'd0 "IDLE", 2'd1 "START", 2'd2 "DATA", 2'd3 "STOP", -default unsigned }
view wave
add wave /tb_uart_sram/rxd /tb_uart_sram/dut/u_rx/s2
add wave -radix UartState /tb_uart_sram/dut/u_rx/state
add wave -radix unsigned /tb_uart_sram/dut/u_rx/idx
add wave /tb_uart_sram/dut/u_rx/last
add wave -radix hexadecimal /tb_uart_sram/dut/u_rx/sh /tb_uart_sram/dut/rx_data /tb_uart_sram/dut/rx_valid /tb_uart_sram/dut/rx_err
configure wave -signalnamewidth 1 -timelineunits us
when -label first {/tb_uart_sram/errors == 1} {stop}
run -all
```

The `when` command stops the simulation as soon as the testbench counts an error, at 528 us. That is where the error is noticed. The cause is earlier. The chip answered `?`, and one reason for that is `rx_err`. When was the first one?

```tcl
searchlog -expr {/tb_uart_sram/dut/rx_err == 1} 0ns
wave zoom range 0ns 95us
```

![The first byte with the bug](images/bug_byte.png)

It comes at about 78 us, already in the first byte. The PC sent `57`. Look at `sh`, where the receiver collects the bits. What does it hold at the end, and how is that related to `57`?

Then look at `last`. The receiver samples the line at each of these pulses. Where in the bit do they fall, and where should they fall?

## Stop inside the code

Line 33 of the receiver stores a data bit. Set a breakpoint there and run again:

```tcl
nowhen first
restart -force
bp $env(TUT_ROOT)/design/labs/uart_rx_bug.v 33
run -all
```

![The breakpoint in the source window](images/breakpoint.png)

ModelSim stops at 8930 ns, before the line is executed, and opens the file. Hold the mouse over a signal to see its value, or type:

```tcl
examine /tb_uart_sram/rxd /tb_uart_sram/dut/u_rx/cnt
```

The reset ends at 103 ns, and the start bit begins at 203 ns. Work out when the first data bit begins with a bit time of 8800 ns. Is 8930 ns inside it?

`step` runs one line at a time, and `run -all` continues to the next stop. Remove the breakpoint with `bd` and the same file and line.

Now compare `design/labs/uart_rx_bug.v` with your idea of what the receiver should do, and find the line that is wrong.

<details>
<summary>Solution</summary>

`sh` ends as `ae`, which is `57` shifted left by one. The receiver took the start bit as the first data bit, and bit 7 as the stop bit. Bit 7 of `57` is 0, so it reported a bad stop bit.

The first data bit begins at 203 + 8800 = 9003 ns, but the sample was at 8930 ns, 73 ns too early. The right moment is the middle of the bit, half a bit later at about 13300 ns.

The bug is in the `START` state:

```verilog
START: if (half) begin cnt <= cnt + 1'b1; state <= s2 ? IDLE : DATA; end
```

In the middle of the start bit the counter has to go back to 0, so that the next sample comes one full bit later, in the middle of bit 0. Here it keeps counting and reaches its end after only half a bit. All samples then fall on the edges between two bits:

```verilog
START: if (half) begin cnt <= 0; state <= s2 ? IDLE : DATA; end
```

![Where the receiver samples, with and without the bug](images/sampling_bug.svg)

*Fig. 1. Sampling points of (a) the correct receiver and (b) the receiver with the bug. The points in (b) lie at the borders, so bits that are a little too long give the value of the bit before.*

With exactly 8680 ns the bug was hidden. `s1` and `s2` delay the start of the count by a few clock cycles, so the samples came just after each edge and still caught the right bit. The margin was about 0.06% of a bit time.

</details>

## What this says about our own test

The testbench had this hole all along. A test with perfect timing can't tell a sample in the middle of a bit from one at its edge. After this lab, run the real design with a fast and a slow PC too:

```bash
scripts/sim/run_rtl.sh +tbit=8500 | grep RESULT
scripts/sim/run_rtl.sh +tbit=8860 | grep RESULT
```

Real circuits have one more effect that you will not see here. If `rxd` changes exactly on a clock edge, the first flip-flop can hesitate between 0 and 1 (metastability). A simulator picks one value and moves on. The two flip-flops `s1` and `s2` are there for this, and no RTL simulation will tell you if you forget them.

## Exercises

1. Correct the bug in a copy of the file and find the slowest and fastest PC that still works.
2. Why is the limit near 5%? Think of the last sample of a byte.
3. Put a bug of your own into `uart_tx.v` and give it to another student.

<details>
<summary>Answers</summary>

1. You should get the numbers of the original receiver, 8250 to 9100 ns.
2. The stop bit is sampled 9.5 bits after the start edge. The error adds up over these bits and may not exceed half a bit, so 0.5 / 9.5 = 5.3%. The transmitter and the synchronizer use up a little of that.

</details>

Next: [write your own testbench](06_write_a_testbench.md)
