# Download the PDK

The PDK (process design kit) is the foundry's description of its process, including the cells you build with and the layout rules. Most foundries make you sign an NDA first. SKY130 is open source, so a script can download it:

```bash
scripts/setup/get_pdk.sh
```

The download is about 280 MB and unpacks to 1.9 GB in `~/WORKSPACE/pdk/sky130`. To keep it on another disk, set `PDK_ROOT` in `site.sh` first. If the script stops because `zstd` is missing, `conda install zstd` works without admin rights.

Source the environment again and list the libraries:

```bash
source scripts/setup/env.sh
ls $PDK/libs.ref
```

```
sky130_fd_io  sky130_fd_pr  sky130_fd_sc_hd  sky130_sram_macros
```

`sky130_fd_sc_hd` holds the standard cells (`hd` is for high density) and `sky130_sram_macros` the RAM blocks. The pads for the last chapter are in `sky130_fd_io`. `sky130_fd_pr` has the transistors that all of these are built from.

## File types

The standard cell folder describes the same NAND gate in several formats, because each tool reads a different one:

| File | What's in it | Who reads it |
|---|---|---|
| `.lib` | delay and power | Genus, Innovus |
| `.lef` | outline and pin positions | Innovus |
| `.v` | what the cell does | ModelSim |
| `.gds` | the actual shapes | DRC, final layout |
| `.spice` | the transistors | LVS |

## Corners

There are many `.lib` files because delay depends on the transistors, the temperature and the supply voltage. Each combination is called a corner, and the file name tells you which one it is. `sky130_fd_sc_hd__ss_100C_1v60.lib` is slow transistors at 100 °C and 1.60 V.

The RAM we use, `sky130_sram_1kbyte_1rw1r_32x256_8`, has only one corner: typical, 1.8 V, 25 °C. When we check the slow corner in a later chapter, the logic will slow down but the RAM timing will stay the same, so the result will be too optimistic. Before a real tape-out you would have to characterize the RAM at the other corners too.

Next: [the design](../01_rtl_simulation/01_design.md)
