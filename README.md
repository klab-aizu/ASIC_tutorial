# ASIC tutorial: RTL to GDSII on SKY130

This tutorial takes one small chip from Verilog to a layout file. The chip is a UART connected to a 1 KB SRAM: a PC sends a few bytes over the serial line and the chip writes or reads its memory.

The process is the open SkyWater SKY130 PDK. The memory is a ready-made OpenRAM macro, so you also learn how to place a block, power it and route around it.

## Guides

| Chapter | Guides | Status |
|---|---|---|
| 0. Setup | [Tools and environment](docs/00_setup/01_environment.md), [The PDK](docs/00_setup/02_pdk.md) | Ready |
| 1. RTL simulation | [The design](docs/01_rtl_simulation/01_design.md), [Run the simulation](docs/01_rtl_simulation/02_run_simulation.md), [Read the waveforms](docs/01_rtl_simulation/03_waveforms.md), [Test the testbench](docs/01_rtl_simulation/04_test_the_testbench.md) | Ready |
| 2. Synthesis | Constraints, Genus, reports, using a RAM macro | Planned |
| 3. Place and route | Import, floorplan, power, placement, clock tree, routing, export | Planned |
| 4. Timing and power | Corners, reading a path, fixing violations | Planned |
| 5. Verification | Gate-level simulation, DRC, LVS | Planned |
| 6. I/O pads | A pad ring with the SKY130 pads | Planned |

## Quick start

```bash
git clone -b sky130-tutorial https://github.com/klab-aizu/ASIC_tutorial.git
cd ASIC_tutorial
cp scripts/setup/site.example.sh scripts/setup/site.sh   # then edit it
scripts/setup/get_pdk.sh
source scripts/setup/env.sh
scripts/sim/run_rtl.sh
```

The last line of the simulation should say `RESULT: PASS`.

## Folders

```
design/    Verilog and testbench
docs/      the guides, one folder per chapter
scripts/   one folder per tool
work/      created when you run something, ignored by Git
```

## Before you push

This repository is public. Keep PDK files, tool logs and licence settings out of it. `.gitignore` covers the usual ones, but check `git status` before each commit.
