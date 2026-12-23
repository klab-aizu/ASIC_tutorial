# The PDK

A PDK (process design kit) describes one manufacturing process. It contains the cells you build with and the rules the layout must follow. SKY130 is SkyWater's 130 nm process, and its PDK is open source, so you can download it without signing anything.

## 1. Download it

```bash
scripts/setup/get_pdk.sh
```

The script downloads about 280 MB of prebuilt files and unpacks them into `~/WORKSPACE/pdk/sky130`, which takes 1.9 GB. To put them somewhere else, set `PDK_ROOT` in `site.sh` first.

It needs `zstd` to unpack. If you use conda, `conda install zstd` works without admin rights.

## 2. Check it

```bash
source scripts/setup/env.sh
ls $PDK/libs.ref
```

You should see:

```
sky130_fd_io  sky130_fd_pr  sky130_fd_sc_hd  sky130_sram_macros
```

## What is inside

| Folder | Contents |
|---|---|
| `sky130_fd_sc_hd` | Standard cells, the "high density" set: gates, flip-flops, buffers |
| `sky130_sram_macros` | Finished RAM blocks made with OpenRAM |
| `sky130_fd_io` | I/O pads: signal, power, ground and corners |
| `sky130_fd_pr` | Transistors and other basic devices |

The same cell appears in several file types because each tool needs a different view of it:

| File | What it describes | Used by |
|---|---|---|
| `.lib` | Delay and power | Synthesis, timing |
| `.lef` | Outline and pin positions | Place and route |
| `.v` | Behaviour | Simulation |
| `.gds` | Every shape in the layout | Final layout, DRC |
| `.spice` | Transistors | LVS |

## Corners

A chip gets slower when it is hot and the supply is low, and faster when it is cold and the supply is high. Each condition has its own `.lib` file, and the name tells you which one. For example, `sky130_fd_sc_hd__ss_100C_1v60.lib` means slow transistors, 100 °C, 1.60 V.

The RAM is the weak spot. The macro used here, `sky130_sram_1kbyte_1rw1r_32x256_8`, only comes with a typical corner (`TT_1p8V_25C`). When later chapters check the slow and fast corners, the standard cells change but the RAM timing stays typical. That is acceptable for learning. A real tape-out would need the RAM characterized at every corner.

Next: [the design](../01_rtl_simulation/01_design.md)
