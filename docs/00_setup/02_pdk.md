# Download the PDK

The PDK is everything the foundry gives you about its process: the cells, the layer definitions, the rules. Usually you sign an NDA before you see any of it. SKY130 is open, so we can just download it.

```bash
scripts/setup/get_pdk.sh
```

That fetches about 280 MB and unpacks it to 1.9 GB in `~/WORKSPACE/pdk/sky130`. If you'd rather keep it on another disk, set `PDK_ROOT` in `site.sh` before running the script. If it stops because `zstd` is missing, `conda install zstd` does the job without admin rights.

Source the environment again and check that the libraries are there:

```bash
source scripts/setup/env.sh
ls $PDK/libs.ref
```

```
sky130_fd_io  sky130_fd_pr  sky130_fd_sc_hd  sky130_sram_macros
```

The one you'll use most is `sky130_fd_sc_hd`, the standard cells. The `hd` stands for high density. `sky130_sram_macros` has the RAM blocks, `sky130_fd_io` has the pads for the last chapter, and `sky130_fd_pr` has the transistors everything else is built from.

## Why there are so many files for one cell

Open the standard cell folder and you'll find the same NAND gate described five times. Each tool only cares about one side of it:

| File | What's in it | Who reads it |
|---|---|---|
| `.lib` | delay and power | Genus, Innovus |
| `.lef` | outline and pin positions | Innovus |
| `.v` | what the cell does | ModelSim |
| `.gds` | the actual shapes | DRC, final layout |
| `.spice` | the transistors | LVS |

The `.lib` files come in many versions, because the same gate is slower on a hot chip with a low supply than on a cold one with a high supply. The file name says which case it covers. `sky130_fd_sc_hd__ss_100C_1v60.lib` is slow transistors at 100 °C and 1.60 V.

Unfortunately our RAM, `sky130_sram_1kbyte_1rw1r_32x256_8`, has only one: typical, 1.8 V, 25 °C. So when we check the slow corner later on, the logic will slow down and the RAM won't. We can live with that in a tutorial. If you were paying for silicon, you'd get the RAM characterized properly first.

Next, [the design itself](../01_rtl_simulation/01_design.md).
