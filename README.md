# ASIC tutorial

Tutorials about chip design. Each one has its own branch with its own guides, scripts and design files, so you only download the one you want to work with. This `main` branch is the list.

## The tutorials

| Branch | What it is | Tools |
|---|---|---|
| [`sky130-in-depth`](https://github.com/klab-aizu/ASIC_tutorial/tree/sky130-in-depth) | From Verilog to GDSII on SKY130, with an SRAM macro and a pad ring. 43 guides with labs and exercises. Also in Vietnamese: [bản tiếng Việt](https://github.com/klab-aizu/ASIC_tutorial/blob/sky130-in-depth/README.vi.md). | ModelSim, Genus, Innovus, PrimeTime, Magic, Netgen, KLayout |
| [`rtl-design-in-depth`](https://github.com/klab-aizu/ASIC_tutorial/tree/rtl-design-in-depth) | Digital design from zero: from the first gate to your own accelerator, with exercises and solutions. Five guides for total beginners, then 28 sessions. Also in Vietnamese: [bản tiếng Việt](https://github.com/klab-aizu/ASIC_tutorial/blob/rtl-design-in-depth/README.vi.md). | ModelSim, Genus and PrimeTime, or Icarus Verilog and Yosys (without the power measurements) |
| [`backend-in-depth`](https://github.com/klab-aizu/ASIC_tutorial/tree/backend-in-depth) | From a netlist to a checked layout on SKY130: floorplan, power, placement, clock tree, routing, DRC and LVS. You also draw cells by hand and repair broken layouts. 28 sessions with exercises and solutions, a good next step after `rtl-design-in-depth`. Also in Vietnamese: [bản tiếng Việt](https://github.com/klab-aizu/ASIC_tutorial/blob/backend-in-depth/README.vi.md). | Innovus, Magic, Netgen, KLayout, PrimeTime |
| [`fpga-kv260`](https://github.com/klab-aizu/ASIC_tutorial/tree/fpga-kv260) | FPGA design on the Kria KV260 board, step by step in the Vivado window: from a blinking LED to a neural network that reads handwritten digits, controlled from Python. 20 sessions for people who can write simple RTL. Ten of them need no board. Also in Vietnamese: [bản tiếng Việt](https://github.com/klab-aizu/ASIC_tutorial/blob/fpga-kv260/README.vi.md). | Vivado 2022.1, KV260 board with Ubuntu and PYNQ |

You can read the guides on GitHub: click on the branch name above, and its README has the list of chapters. To run them, you need the files on your computer.

## Get one tutorial

Put the name of the branch behind `-b`:

```bash
git clone -b sky130-in-depth --single-branch https://github.com/klab-aizu/ASIC_tutorial.git sky130-in-depth
cd sky130-in-depth
```

The last word is the name of the new folder. Then open `README.md` in it and follow the quick start.

Later, `git pull` in this folder gets the newest version of the tutorial.

## Get all of them

Clone without `-b`, and change between the tutorials with `git checkout`:

```bash
git clone https://github.com/klab-aizu/ASIC_tutorial.git
cd ASIC_tutorial
git branch -r                   # list the branches
git checkout sky130-in-depth    # open a tutorial
git checkout main               # back to this page
```

Commit your own changes before you change the branch. The results of the tools in `work/` are not part of Git and stay in the folder, so the results of two tutorials can get mixed. If you want to work on two of them, use a separate folder for each, as in the section above.

This repository is public. Keep PDK files, tool logs, passwords and licence settings out of every branch.
