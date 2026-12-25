# The PDK

After this guide you have the files of a real manufacturing process on your disk, and you can find the right one for each tool.

PDK stands for process design kit. It is the foundry's description of its process: the transistors, the finished cells, and the rules for the layout. For most processes you have to sign a contract before you may see it. SKY130 is open source, so a script can download it:

```bash
scripts/setup/get_pdk.sh
```

The download is about 280 MB and unpacks to 1.9 GB in `~/WORKSPACE/pdk/sky130`. To keep it on another disk, set `PDK_ROOT` in `site.sh` first. If the script stops because `zstd` is missing, `conda install zstd` works without admin rights.

Source the environment again, and check:

```bash
cd ~/WORKSPACE/ASIC_tutorial          # or wherever your copy is
source scripts/setup/env.sh
scripts/setup/check.sh
```

The four libraries should say `ok` now.

## What is in it

```bash
ls $PDK $PDK/libs.ref $PDK/libs.tech
```

`libs.ref` has the libraries, the things you build with:

| Library | What's in it |
|---|---|
| `sky130_fd_sc_hd` | 428 standard cells. `hd` stands for high density. |
| `sky130_sram_macros` | finished RAM blocks |
| `sky130_fd_io` | the pads for chapter 6 |
| `sky130_fd_pr` | the transistors that all of these are made of |

`libs.tech` has the settings and rules for each tool, for example the DRC rules for Magic and the layer colours for KLayout.

The name `sky130` stands for the company SkyWater and for 130 nm, roughly the length of the smallest transistor. This is an old process, first used around 2001. Many chips are still made with such processes, because they are cheap and well understood.

## The same cell in many files

```bash
ls $PDK/libs.ref/sky130_fd_sc_hd
```

Each folder describes the same 428 cells, but for another tool:

![One cell, six files, and the tools that read them](images/pdk_files.svg)

*Fig. 1. The same cell is described in six files, one for each purpose.*

| Folder | What it says about a cell | Who reads it |
|---|---|---|
| `lib` | delay, power, size | Genus, Innovus, PrimeTime |
| `lef` | outline and pin positions | Genus, Innovus |
| `techlef` | the metal layers and their rules | Genus, Innovus |
| `verilog` | what the cell does | ModelSim |
| `gds` | all shapes | the final layout, DRC |
| `spice` | the transistors | LVS |

The next guide looks at one cell in all of them.

## Corners

```bash
ls $PDK/libs.ref/sky130_fd_sc_hd/lib
```

There are 18 files, all for the same cells. A chip gets faster or slower with the quality of the wafer, the temperature and the supply voltage. One combination of the three is a corner, and the name tells you which:

![The three corners we use](images/corners.svg)

*Fig. 2. The three corners in the temperature-voltage plane. From the upper left to the lower right every cell gets slower.*

`sky130_fd_sc_hd__ss_100C_1v60.lib` is slow transistors, 100 °C, 1.60 V.

| Corner | For |
|---|---|
| `ss_100C_1v60` | setup checks: is it still fast enough? |
| `ff_n40C_1v95` | hold checks: is it too fast? |
| `tt_025C_1v80` | power, and what you measure on your desk |

The minus sign is written as `n`, so `n40C` is -40 °C.

## A gap in our data

The RAM, `sky130_sram_1kbyte_1rw1r_32x256_8`, has only one corner: typical, 1.8 V, 25 °C. (The folder also has files with `FF` and `SS` in the name. They belong to another RAM, `sram_1rw1r_32_256_8_sky130`.) When we check the slow corner, the logic gets slower and the RAM doesn't, so the result is too good. Before a real tape-out, somebody would have to characterize the RAM in the other corners.

You will meet this gap again in chapters 2 and 5. When you start to work with a new library, always check which corners it has.

## Exercises

1. What does `sky130_fd_sc_hd__ff_100C_1v95.lib` stand for? It is the corner with the largest leakage. Why?
2. Which of the folders above does Genus not need, and why?
3. How many standard cells have "nand" in their name? Use `grep -c "^MACRO.*nand"` on the file in `lef`.

<details>
<summary>Answers</summary>

1. Fast transistors, 100 °C, 1.95 V. Fast transistors never turn off completely, and heat makes this worse.
2. `gds`, `spice` and `verilog`. Genus chooses cells by function, delay and size, and all of this is in the `.lib` file. It also reads `lef` and `techlef`, to estimate the length of the wires.
3. 22, with 2, 3 or 4 inputs, in several strengths, and some with an inverted input.

</details>

Next: [one cell in every file](04_one_cell.md)
