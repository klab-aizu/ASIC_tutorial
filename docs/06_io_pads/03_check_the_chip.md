# Check the chip

The checks are the same as for the core. They don't depend on each other, so you can run them at the same time in separate terminals.

```bash
scripts/chip/run_verify.sh      # DRC and LVS
scripts/chip/run_sim.sh gate    # gate-level simulation
scripts/chip/run_sta.sh         # PrimeTime
```

![The finished layout in KLayout](images/chip_gds.png)

## DRC and LVS

```
DRC_TOTAL 6
Final result: Circuits match uniquely.
```

The pads are finished blocks like the RAM, and Magic reads a simplified view of both.

All six DRC messages are `nwell.4`, a missing well contact, and all six lie on the inner edge of the four 3.3 V supply pads. We loaded these pads into Magic on their own and got the same message, so our layout doesn't cause it. Most likely the simplified view leaves the contacts out. The positions are in `work/chip_verify/drc.rpt`. If you see a seventh message or another rule, look into it.

LVS covers the ring too. It checks that each supply reaches every pad, spacer and corner, and that the 12 chip pins are on the right pads. To test this we swapped the names of one `VCCD` pad and one `VSSD` pad in the netlist, and LVS reported `Top level cell failed pin matching`.

Two analog wires, `AMUXBUS_A` and `AMUXBUS_B`, also run through the ring. Innovus can't attach them to spacer cells, so `join_buses.py` adds them to the netlist before the comparison. We don't use them.

## Simulation with real supply pins

In the gate-level simulation the testbench drives the supply pads, and the pad models pass the power on to the ring and the core. It should pass with 173 reply bytes. Now leave out the 3.3 V supply:

```bash
scripts/chip/run_sim.sh gate +no_vddio
```

This time the result has to be `FAIL`.

## Timing

```
SLACK ff_n40C_1v95 setup 8.578279 hold 0.144110
SLACK ss_100C_1v60 setup 4.127119 hold 0.654204
```

The slowest path is the output again. `work/chip_sta/rpt/setup_ss_100C_1v60.rpt` shows where the time goes: 2.2 ns in the clock pad, 7.2 ns in the output pad, and about 2.2 ns in everything between them.

Innovus reports 3.734 ns for the same path. The library has different delays for each drive mode of the pad. PrimeTime uses the mode we tied it to, and Innovus takes the slowest of all modes. The rest of the path agrees to within 0.03 ns.

PrimeTime lists 138 setup checks as untested. 124 of them are between control pins of the pads, which never change here. The other 14 are the ones explained in [the PrimeTime guide](../05_timing_power/01_primetime.md).

## What is still missing for a real chip

These checks can't tell you whether the chip would survive in the real world. Before sending a layout to a factory you would also need:

- a power-on reset, so the pads stay off until all supplies are up
- an ESD review of the ring. We used the supply pads with built-in clamps, but nothing here tests them.
- a seal ring around the chip, and metal fill
- a DRC run with the factory's own rules, including the inside of the pads and the RAM
- wire resistance and capacitance from a proper extraction. Ours come from the LEF file.

That is the end of the tutorial. To try your own design, start with [the constraints](../02_synthesis/02_constraints.md) and work forward from there.
