# ASIC tutorial: RTL to GDSII on SKY130

How to take a small chip from Verilog to a layout file with the open SkyWater SKY130 PDK.

The chip is a UART with 1 KB of SRAM behind it. A PC sends it a few bytes, and it stores them or reads them back. There isn't much logic, so the tools finish quickly and starting over costs you little. The SRAM is a finished block from OpenRAM. It has to be placed by hand and connected to power, and the routing has to go around it.

## Where to start

0. Setup: [get the tools running](docs/00_setup/01_environment.md), then [download the PDK](docs/00_setup/02_pdk.md)
1. RTL simulation: [the design](docs/01_rtl_simulation/01_design.md), [how a simulator works](docs/01_rtl_simulation/02_how_simulation_works.md), [a first run in ModelSim](docs/01_rtl_simulation/03_first_run.md), [waveforms](docs/01_rtl_simulation/04_waveforms.md), [find a bug](docs/01_rtl_simulation/05_debugging.md), [write a testbench](docs/01_rtl_simulation/06_write_a_testbench.md), [is the test good enough](docs/01_rtl_simulation/07_is_the_test_good_enough.md)
2. Synthesis: [what it does](docs/02_synthesis/01_what_synthesis_does.md), [the constraints](docs/02_synthesis/02_constraints.md), [step by step](docs/02_synthesis/03_step_by_step.md), [reading the timing](docs/02_synthesis/04_read_timing.md), [how fast can it go](docs/02_synthesis/05_clock_speed.md), [common mistakes](docs/02_synthesis/06_mistakes.md)
3. Place and route: [import the design](docs/03_place_and_route/01_import.md), [floorplan](docs/03_place_and_route/02_floorplan.md), [power](docs/03_place_and_route/03_power.md), [placement](docs/03_place_and_route/04_placement.md), [clock tree](docs/03_place_and_route/05_clock_tree.md), [routing](docs/03_place_and_route/06_routing.md), [check the result](docs/03_place_and_route/07_check.md), [experiments](docs/03_place_and_route/08_experiments.md)
4. Verification: [gate-level simulation](docs/04_verification/01_gate_simulation.md), [inside the GDS file](docs/04_verification/02_inside_the_gds.md), [design rules](docs/04_verification/03_drc.md), [lab: DRC errors](docs/04_verification/04_drc_lab.md), [LVS](docs/04_verification/05_lvs.md), [lab: LVS errors](docs/04_verification/06_lvs_lab.md)
5. Timing and power: [PrimeTime](docs/05_timing_power/01_primetime.md), [power with real activity](docs/05_timing_power/02_power.md)
6. I/O pads: [the pads](docs/06_io_pads/01_pads.md), [the pad ring](docs/06_io_pads/02_pad_ring.md), [checking the chip](docs/06_io_pads/03_check_the_chip.md)

## Quick start

```bash
git clone -b sky130-tutorial https://github.com/klab-aizu/ASIC_tutorial.git
cd ASIC_tutorial
cp scripts/setup/site.example.sh scripts/setup/site.sh   # edit this one, see the setup guide
scripts/setup/get_pdk.sh
source scripts/setup/env.sh
scripts/sim/run_rtl.sh
```

`RESULT: PASS` should appear near the end.

The Verilog is in `design/`, the guides are in `docs/`, and `scripts/` has a folder for each tool. The tools write to `work/`, which Git ignores and you can delete at any time.

## Contributing

This repository is public. Keep PDK files, tool logs and licence settings out of it. `.gitignore` catches most of them, but check `git status` before you commit.
