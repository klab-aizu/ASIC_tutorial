# Where the power goes

After this guide you can measure the power of your design with real activity, check one number by hand, and say what to improve first.

## Three kinds of power

- Switching power charges and discharges the wires. It is C x V² x f: the capacitance, the square of the supply voltage, and how often the wire goes up and down per second.
- Internal power is used inside the cells when they switch. The clock pin of a flip-flop uses some at every edge, even if the data stays the same.
- Leakage flows all the time, even when nothing switches.

![Three ways for current to flow in an inverter](images/power_kinds.svg)

*Fig. 1. The three kinds of power in an inverter: (a) charging the load, (b) a short current through both transistors while they switch, (c) a small current that never stops.*

The first two depend on how often each wire changes. Genus had to guess that. We can do better, because we have a simulation.

## Record the activity

```bash
scripts/sim/run_gate.sh saif
```

This runs the gate-level simulation of the [verification chapter](../04_verification/01_gate_simulation.md) again. It also writes `work/sim_gate/uart_sram.saif`, which has the number of changes for each net during the 31.8 ms of the test.

The result is only as realistic as the test. Ours sends bytes without a break, so this is a busy UART. A real one waits most of the time.

## Calculate the power

```bash
scripts/primetime/run_power.sh
```

```
POWER 0.001378528133698063 W
```

That is 1.38 mW in the typical corner. Add `gui` to the command if you want to keep PrimeTime open. The reports are in `work/power/rpt`.

Look at `activity.rpt` first. Its `Nets` line should have 100% in the column `From Activity File`. If it doesn't, the names in the SAIF file didn't match, and PrimeTime has guessed the rest.

Then open `power.rpt`:

```
                        Internal  Switching  Leakage    Total
Power Group             Power     Power      Power      Power   (     %)  Attrs
--------------------------------------------------------------------------------
clock_network           3.290e-04 7.299e-05 7.190e-11 4.019e-04 (29.16%)  i
register                2.204e-06 1.731e-06 1.748e-09 3.937e-06 ( 0.29%)
combinational           2.395e-06 1.788e-06 1.315e-09 4.184e-06 ( 0.30%)
memory                  9.589e-04 3.340e-10 9.516e-06 9.685e-04 (70.25%)
```

The flip-flops and the logic that do the work, `register` and `combinational`, take 0.6% together. The rest goes to the clock and the RAM. At 115200 baud, a data wire changes at most once in 434 clock cycles. The clock changes twice in every cycle, whether there is something to do or not.

![The share of the RAM, the clock, and the rest](images/power_share.svg)

*Fig. 2. Power of the normal design, 1379 µW in total. The RAM and the clock take 99.4% of it. The thin black part on the right is the registers and the logic.*

The `i` behind `clock_network` means that the clock pins of the flip-flops are included. That is most of the 329 µW of internal power.

## Check one number by hand

```bash
less work/power/rpt/power_cells.rpt
```

The buffer `CTS_ccl_a_buf_00001` has a switching power of 8.47 µW. In the timing report from the [first guide](01_first_session.md), its net `CTS_5` has a capacitance of 0.05 pF. Our clock has 50 MHz and the supply is 1.8 V:

C x V² x f = 0.05 pF x 3.24 V² x 50 MHz = 8.1 µW

The report rounds the capacitance to two digits. Calculate it backwards from 8.47 µW, and you get 0.0523 pF.

The voltage counts twice. With 1.6 V instead of 1.8 V, the switching power goes down by 21%.

(The percentages in `power_cells.rpt` refer to the cells in that list, not to the whole design. We fell for this ourselves.)

## The RAM number

The RAM uses 70% of the power, and this number needs a warning. Look into its library:

```bash
grep -n -A12 "internal_power" work/lib/*_TT.lib | less
```

There are four cases, for all combinations of `csb0` and `web0`, and all four have the same value: 9.59 pJ for each clock edge. A clock cycle has two edges, so the RAM gets 2 x 9.59 pJ x 50 MHz = 959 µW, exactly the internal power in the report. PrimeTime reports the same power for a RAM that nobody uses. In a real one, an unselected cycle should take less, and the library can't tell us how much.

The report is right about one thing: as long as the clock of the RAM runs, it costs power.

## What to improve first

Rank it by size. The registers and the logic are 0.6%, so even perfect logic would save almost nothing. The clock and the RAM are 99%, and both have the same cause: a clock that runs when nobody needs it. The next guide turns it off.

## Exercises

1. Leave out the SAIF file. The total is then 1.380 mW, almost the same. Does that mean that the activity doesn't matter?
2. How long would a coin cell with 220 mAh last, if it had to supply only this chip at 1.8 V?
3. The UART gets ten times as much data. Which lines of the table change?

<details>
<summary>Answers</summary>

1. No. The total is the same because the clock and the RAM decide it, and PrimeTime knows how often a clock switches. The small lines are quite wrong: the registers get 1.3 µW instead of 3.9, and the logic 5.9 instead of 4.2. In a design with more logic than clock, the total would be wrong too.
2. 1.379 mW at 1.8 V is 0.766 mA. 220 mAh last 287 hours, or 12 days.
3. `register` and `combinational` grow. The clock and the RAM stay the same, so the total changes by a few percent.

</details>

Next: [save power](06_save_power.md)
