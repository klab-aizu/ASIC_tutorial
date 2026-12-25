# Check the chip

After this guide you can judge the results for a whole chip, including the messages that stay.

The checks are the same as for the core. They don't depend on each other, so you can run them at the same time in separate terminals.

```bash
scripts/chip/run_verify.sh      # DRC and LVS
scripts/chip/run_sim.sh gate    # gate-level simulation
scripts/chip/run_sta.sh         # PrimeTime
```

![The finished layout in KLayout](images/chip_gds.png)

## DRC: six messages

```
DRC_TOTAL 6
Final result: Circuits match uniquely.
```

The pads are finished blocks like the RAM, and Magic reads a simplified view of both.

Six messages are not zero, so you have to explain them. This is how we did it:

1. Which rule? All six are `nwell.4`, a missing contact in an N-well.
2. Where? The positions are in `work/chip_verify/drc.rpt`. All six lie on the inner edge of the four 3.3 V supply pads.
3. Is it ours? We loaded one of these pads into Magic on its own, without our chip. The same message appeared.

So our layout doesn't cause it. Most likely the simplified view leaves the contacts out. If you see a seventh message, or another rule, start again with question 1.

## LVS covers the ring

LVS checks that each supply reaches every pad, spacer and corner, and that the 12 chip pins are on the right pads. You saw it find a gap in the [ring lab](04_close_the_ring.md). To test the pins, we swapped the names of one `VCCD` pad and one `VSSD` pad in the netlist, and LVS reported `Top level cell failed pin matching`.

Two analog wires, `AMUXBUS_A` and `AMUXBUS_B`, also run through the ring. Innovus can't attach them to spacer cells, so `join_buses.py` adds them to the netlist before the comparison. We don't use them.

## Simulation with supply pins

In the gate-level simulation, the testbench drives the supply pads, and the models pass the power on to the ring and the core. It should pass with 173 reply bytes. Now leave out the 3.3 V:

```bash
scripts/chip/run_sim.sh gate +no_vddio
```

This time the result has to be `FAIL`. If it passed, the simulation would not check the supplies at all.

## Timing

```
SLACK ff_n40C_1v95 setup 8.578279 hold 0.144110
SLACK ss_100C_1v60 setup 4.127119 hold 0.654204
```

The slowest path in the slow corner is in `work/chip_sta/rpt/setup_ss_100C_1v60.rpt`. It goes from the clock pin to `txd`:

| Part | Time (ns) |
|---|---|
| clock pad | 2.18 |
| clock tree | 0.44 |
| register `txd_reg` | 1.75 |
| output pad, with 10 pF | 7.25 |
| **total** | **11.62** |

The two pads take 81% of the time. A faster core wouldn't help this path.

![The path from the clock pin to txd](images/chip_path.svg)

*Fig. 1. The path from the clock pin to `txd`, in nanoseconds. The two shaded parts are pads and take 9.43 ns, or 81%.*

The clock pad delays the clock of all registers by the same amount, so the paths between them keep their slack. The path from the RAM is an exception. It starts at the falling edge, which takes 2.48 ns through the pad, and ends at the rising edge, which takes 2.18 ns. It loses these 0.30 ns, and its slack is 7.53 ns.

Innovus reports 3.734 ns for the same path. The library has different delays for each drive mode. PrimeTime uses the mode we tied the pad to, and Innovus takes the slowest of all modes. The rest of the path agrees to within 0.03 ns.

PrimeTime lists 138 setup checks as untested. 124 of them are between control pins of the pads, which never change here. The other 14 are the ones you know from [the coverage guide](../05_timing_power/02_is_everything_checked.md).

## What is still missing for a real chip

- a power-on reset, so that the pads stay off until all supplies are up
- an ESD review of the ring. We used the supply pads with built-in clamps, but nothing here tests them.
- an IR drop analysis of the supplies
- a seal ring around the chip, and metal fill
- a DRC run with the factory's own rules, including the inside of the pads and the RAM
- wire data from a proper extraction. Ours come from the LEF file.
- timing libraries for the RAM in the slow and the fast corner

## Exercises

1. A longer wire on the board makes `txd` slower. Change the load in `design/constraints/uart_sram_chip.sdc` from 10 to 30 pF and run `scripts/chip/run_sta.sh`. How much slack is left? Afterwards, go back to the original with `git checkout design/constraints`.
2. The output delay of 4 ns stands for the receiver on the board. A PC reads `txd` at 115200 baud. How important is this path?
3. You now have the whole flow. Write down, without looking, which tool finds each of these: a short between two wires, a path that is too slow, a wrong gate, a missing spacer, a wrong algorithm.

<details>
<summary>Answers</summary>

1. 2.063 ns instead of 4.127 ns. 20 pF more cost about 2 ns.
2. Not at all. A bit takes 8680 ns, so a few nanoseconds more on `txd` don't matter. We keep the constraint, because a chip with a faster interface would need it.
3. DRC or LVS for the short (LVS always, DRC only if the wires break a rule on the way), PrimeTime, LVS or the gate-level simulation, LVS, and the RTL simulation.

</details>

That is the end of the tutorial. To try your own design, start with [the constraints](../02_synthesis/02_constraints.md) and work forward from there.
