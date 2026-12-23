# DRC with Magic

DRC checks the drawn shapes against the rules of the process, such as the minimum width of a wire. Innovus already checked its own wiring. Here we check the GDS file, with the transistors inside the cells included.

## Install the open source tools

SKY130 comes with rule files for Magic, Netgen and KLayout. You can install all three with conda, without admin rights:

```bash
conda create -p ~/WORKSPACE/eda_tools/sky130 --override-channels -c litex-hub -c conda-forge magic netgen klayout
```

Then add them to the end of `PATH` in `scripts/setup/site.sh`, and source `env.sh` again:

```bash
export PATH=$PATH:~/WORKSPACE/eda_tools/sky130/bin
```

At the end of `PATH`, the Python that conda installs with them does not replace the one your other tools use.

## Look at the layout

```bash
klayout -l $PDK/libs.tech/klayout/tech/sky130A.lyp work/pnr/out/uart_sram.gds
```

![The whole chip in KLayout](images/gds_full.png)

Press `*` to show all levels of the hierarchy and `F2` to fit the window. In Innovus the RAM was an empty box. Now you can see the bit cells in the middle, with the decoders and the read and write circuits around them.

![Standard cells and wires below the RAM](images/gds_zoom.png)

## Run it

```bash
scripts/verify/run_drc.sh
```

```
DRC_TOTAL 0
```

If there are errors, `work/drc/drc.rpt` lists each rule with the number of violations and the first few positions.

## Why the RAM is left out

Before the check, `strip_ram.py` empties the RAM cell in a copy of the GDS. With the RAM included, Magic reports about 2.8 million errors. SRAM bit cells are drawn tighter than the normal rules allow, and the foundry has separate rules for them.

This means the result says nothing about the inside of the RAM. We rely on the people who made it for that.

## Check that it finds errors

A DRC that reads the wrong file also reports 0 errors. To test ours, save this as `work/bad.py`. It adds a met1 wire that is 0.10 µm wide, where the rule asks for 0.14 µm:

```python
import pya
ly = pya.Layout()
ly.read("work/pnr/out/uart_sram.gds")
met1 = ly.layer(68, 20)
ly.cell("uart_sram").shapes(met1).insert(pya.DBox(1.0, 1.0, 3.0, 1.1))
ly.write("work/bad.gds")
```

```bash
klayout -b -r work/bad.py
GDS=$PWD/work/bad.gds scripts/verify/run_drc.sh
cat work/drc/drc.rpt
```

The report should have one error, `Metal1 width < 0.14um (met1.1)`. Run `scripts/verify/run_drc.sh` again afterwards so that the report belongs to the real layout.

Next: [LVS](03_lvs.md)
