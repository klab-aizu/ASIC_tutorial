# Lab: save power

In this lab you stop the clock where it isn't needed, and measure what each step saves. In the end the chip uses a tenth of the power.

## A clock gate

A register that keeps its value still gets a clock edge in every cycle. Usually Genus builds this with a multiplexer in front of the register, which feeds the old value back in. Nothing changes, but the clock pin uses its power anyway.

A clock gate stops the edge itself. An AND gate alone would not be safe: if the enable signal changed while the clock is high, the register would see a short extra pulse. So SKY130 has a cell for it, `sky130_fd_sc_hd__dlclkp`. It contains a latch that only lets the enable signal through while the clock is low, and an AND gate behind it.

![The same register with a multiplexer and with a clock gate](images/clock_gate.svg)

*Fig. 1. A register that keeps its value (a) with a multiplexer, where the clock runs in every cycle, and (b) with a clock gate, which is a latch and an AND gate in one cell.*

![An AND gate alone makes short pulses, the clock gate does not](images/gate_glitch.svg)

*Fig. 2. The enable signal changes while the clock is high. An AND gate alone makes two short pulses (circles). The clock gate gives one complete pulse.*

## Step 1: let Genus do it

One extra line before `elaborate` is enough for the registers:

```tcl
set_db lp_insert_clock_gating true
```

Genus looks for registers that share an enable signal and puts one gate in front of each group.

## Step 2: the RAM

Genus can't do this for the RAM, because it doesn't know what is inside. The controller sets `ram_csb` to 0 when it needs the RAM, so we use that as the enable signal. Compare the two files:

```bash
diff design/rtl/uart_sram.v design/low_power/uart_sram.v
```

```verilog
  wire ram_clk;
  sky130_fd_sc_hd__dlclkp_4 u_ram_cg (.CLK(clk), .GATE(!ram_csb), .GCLK(ram_clk));
```

`ram_clk` goes to the RAM instead of `clk`.

## Build and measure

The script takes three versions through the whole flow: synthesis, place and route, simulation, and power.

| Name | What is gated |
|---|---|
| `regs` | the registers |
| `ram` | the RAM |
| `both` | both |

```bash
scripts/low_power/run.sh regs ram both
```

They run at the same time and take a bit more than five minutes. This needs three licences for Genus and Innovus at once. If you share a server with others, run them one after the other: `scripts/low_power/run.sh regs`, and so on. Write down your guess before you look at the result.

```
                              power in uW
version  setup ns hold ns    clock register      logic      RAM    total
normal      7.800   0.158    401.9      3.9        4.2    968.5   1379.0
regs        8.776   0.120    120.8      3.9        4.7    968.5   1098.0
ram         7.862   0.133    386.3      4.1        4.2      9.6    404.2
both        8.788   0.159    118.8      3.9        4.2      9.6    136.4
```

The line `normal` only appears if you have done the [last guide](05_power.md).

![Power of the four versions](images/power_results.svg)

*Fig. 3. Power of the four versions, from the table above.*

Remember the warning about the RAM library when you read the RAM column. A real unselected RAM uses less than 968 µW, so the real saving is smaller. The saving in the clock column doesn't depend on that.

## See it work

All three versions pass the simulation, and you can watch the gate in the waveform:

```bash
scripts/low_power/run.sh wave both
```

The script adds the signals of the clock gate and zooms in on the first read:

![The RAM gets one clock pulse](images/gated_clock.png)

`ram_csb` goes low for one cycle. While `clk` is still high, `gate` changes and nothing happens, which is the work of the latch. The next clock pulse goes through to `ram_clk`, and the RAM reads. During the rest of the picture `ram_clk` stands still.

## What Genus did

```bash
less work/low_power/regs/syn/rpt/clock_gating.rpt
```

10 gates now control 108 of the 140 flip-flops. The other 32 have their reasons in the report:

- 24 are in groups that are too small. A clock gate uses power itself, and for one or two registers it isn't worth it.
- 8 have an enable signal that is always on. They change in every cycle, or could.

There are two effects you may not have expected. The cells of the logic take 5202 µm² instead of 6028, because the multiplexers in front of the registers are gone. And the setup slack is 1 ns better: the slowest path, from the RAM to `out_reg`, now has two gates instead of four.

## The price

- The clock tree is harder to build, since the gates sit in the middle of it. Look at `rpt/skew.rpt`: the skew is now 0.31 ns, and it was 0.04 ns before.
- The enable signal has to arrive before the clock goes up. PrimeTime checks this in a group of its own, `clock_gating_default`.
- For the test after production, a chip needs a way to switch all gates on. The cells `sdlclkp` that Genus chose have an extra pin for this, and we don't use it.

## Exercises

1. The RAM still uses 9.6 µW, although it gets almost no clock. What is that?
2. In `both`, which group would you look at next, and what could you do?
3. How long does the coin cell from the last guide last now?
4. A changed netlist needs all checks again. Run LVS on `both`. `NETLIST`, `GDS` and `DIR` tell `run_lvs.sh` what to compare and where to write.

<details>
<summary>Answers</summary>

1. Leakage. It is 9.5 µW, and a clock gate can't stop it. You would have to switch off the supply, and then the RAM forgets its contents.
2. The clock, with 119 µW of 136. The counters in `u_rx` and `u_tx` run all the time while a byte is on its way. You could slow down the clock for them, since a UART at 115200 baud doesn't need 50 MHz.
3. 136.4 µW is 0.0758 mA, which gives 2900 hours, or about 4 months instead of 12 days.
4. It should end with `Circuits match uniquely`:

   ```bash
   P=$PWD/work/low_power/both
   NETLIST=$P/pnr/out/uart_sram_pg.v GDS=$P/pnr/out/uart_sram.gds DIR=$P/lvs scripts/verify/run_lvs.sh
   ```

</details>

Next: [the I/O pads](../06_io_pads/01_what_a_pad_does.md)
