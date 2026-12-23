# Power with real activity

Power depends on how often each wire switches. Genus had to guess that. Here we record it in the gate-level simulation and give it to PrimeTime.

```bash
scripts/sim/run_gate.sh saif
scripts/primetime/run_power.sh
```

The first command runs the same test as before and also writes `work/sim_gate/uart_sram.saif`, which counts how often each net changed during the 31.8 ms of the test. The second one prints the average power in watts:

```
POWER 0.001378528133698063 W
```

This is for the typical corner, 25 °C and 1.8 V. The run needs the `.db` files from the [timing guide](01_primetime.md).

## Where it goes

From `work/sta/rpt/power.rpt`:

```
                        Internal  Switching  Leakage    Total
Power Group             Power     Power      Power      Power   (     %)  Attrs
clock_network           3.290e-04 7.299e-05 7.190e-11 4.019e-04 (29.16%)  i
register                2.204e-06 1.731e-06 1.748e-09 3.937e-06 ( 0.29%)
combinational           2.395e-06 1.788e-06 1.315e-09 4.184e-06 ( 0.30%)
memory                  9.589e-04 3.340e-10 9.516e-06 9.685e-04 (70.25%)
Total Power            = 1.379e-03  (100.00%)
```

Check `activity.rpt` as well. Its `Nets` line should say 100% under `From Activity File`. If it doesn't, PrimeTime has guessed the rest.

The registers and the logic take almost nothing, because a UART at 115200 baud changes its data once every 434 clock cycles. The clock switches all the time whether there is data or not, and it takes far more than the logic.

## The RAM number

The RAM uses about 70% of the total, and this part is not realistic. Look for `internal_power` under `clk0` in its `.lib` file: the energy per clock edge is the same for a read, a write and an unselected RAM. PrimeTime therefore reports the same RAM power even if you never access it.

The controller selects the RAM for one clock cycle per command, so the real power should be lower. The `.lib` file has no data to say by how much.

To save power in this design, you would start by stopping the clock of the RAM when it isn't needed.

Next: [the I/O pads](../06_io_pads/01_pads.md)
