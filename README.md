# ASIC tutorial

Tutorials about chip design. Each one has its own branch with its own guides, scripts and design files, so you only download the one you want to work with. This `main` branch is the list.

## The tutorials

| Branch | What it is | Tools |
|---|---|---|
| [`sky130-in-depth`](https://github.com/klab-aizu/ASIC_tutorial/tree/sky130-in-depth) | From Verilog to GDSII on SKY130, with an SRAM macro and a pad ring. 43 guides with labs and exercises. Start here if you are new. | ModelSim, Genus, Innovus, PrimeTime, Magic, Netgen, KLayout |
| [`sky130-tutorial`](https://github.com/klab-aizu/ASIC_tutorial/tree/sky130-tutorial) | The first, shorter version with the same chip and the same steps. It has fewer explanations and is useful if you know the flow and only need the commands. | the same |

An FPGA tutorial is planned.

You can read the guides on GitHub: click on a branch name above, and its README has the list of chapters. To run them, you need the files on your computer.

## Get one tutorial

Put the name of the branch behind `-b`:

```bash
git clone -b sky130-in-depth --single-branch https://github.com/klab-aizu/ASIC_tutorial.git sky130-in-depth
cd sky130-in-depth
```

```bash
git clone -b sky130-tutorial --single-branch https://github.com/klab-aizu/ASIC_tutorial.git sky130-tutorial
cd sky130-tutorial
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

## Add a tutorial

A new tutorial starts on an empty branch. This example makes one with the name `fpga-tutorial`:

```bash
git clone https://github.com/klab-aizu/ASIC_tutorial.git fpga-tutorial
cd fpga-tutorial
git checkout --orphan fpga-tutorial
git rm -rf .
```

Write a `README.md` and a `.gitignore`, then:

```bash
git add README.md .gitignore
git commit -m "Start the FPGA tutorial"
git push -u origin fpga-tutorial
```

After that, add a line to the table on `main`. The tutorial branches are not merged into `main` or into each other.

This repository is public. Keep PDK files, tool logs, passwords and licence settings out of every branch.
