# ASIC tutorial: RTL to GDSII on SKY130

We take a small chip from Verilog all the way to a layout file, using the open SkyWater SKY130 PDK.

The chip is a UART with 1 KB of SRAM behind it. You send it a few bytes from a PC and it stores them, or reads them back to you. The logic is small, so the tools run quickly and you can afford to make mistakes and start again. The SRAM is a finished block from OpenRAM, which means we also have to deal with placing a big macro, getting power to it and routing around it.

## Where to start

If this is your first time here, go in order:

0. Setup: [get the tools running](docs/00_setup/01_environment.md), then [download the PDK](docs/00_setup/02_pdk.md)
1. RTL simulation: [the design](docs/01_rtl_simulation/01_design.md), [running it](docs/01_rtl_simulation/02_run_simulation.md), [looking at waveforms](docs/01_rtl_simulation/03_waveforms.md), [breaking it on purpose](docs/01_rtl_simulation/04_test_the_testbench.md)

Still to be written: synthesis, place and route, timing and power, verification (gate-level simulation, DRC, LVS), and a pad ring at the end.

## I just want to see it run

```bash
git clone -b sky130-tutorial https://github.com/klab-aizu/ASIC_tutorial.git
cd ASIC_tutorial
cp scripts/setup/site.example.sh scripts/setup/site.sh   # edit this one, see the setup guide
scripts/setup/get_pdk.sh
source scripts/setup/env.sh
scripts/sim/run_rtl.sh
```

You're looking for `RESULT: PASS` near the end.

The Verilog is in `design/`, the guides are in `docs/`, and `scripts/` has a folder for each tool. Anything the tools produce goes into `work/`, which Git ignores. You can delete `work/` whenever you like.

## If you want to contribute

This repository is public. Please keep PDK files, tool logs and licence settings out of it. `.gitignore` catches most of them, but have a look at `git status` before you commit.
