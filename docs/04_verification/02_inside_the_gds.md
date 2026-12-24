# Look inside the GDS file

After this guide you can find your way around a finished layout, and recognize a transistor in it.

The GDS file is what a factory gets. It contains only shapes on numbered layers. There are no cells called "NOR" in it that do something, and no nets. The next guides check whether these shapes can be manufactured and whether they form the right circuit. First, learn to read them.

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

## Open the chip

```bash
scripts/verify/view.sh
```

KLayout asks whether it should show the full hierarchy. Click Yes.

![The whole chip in KLayout](images/gds_full.png)

| Do this | With |
|---|---|
| fit the chip in the window | `F2` |
| zoom in on an area | drag with the right mouse button |
| zoom | mouse wheel |
| show all levels of the hierarchy | `*` |
| measure a distance | Ruler in the toolbar, then two clicks |
| show or hide a layer | double-click it in the list on the right |
| go to a position | Display > Goto Position |

In Innovus the RAM was an empty box. Now you can see the bit cells in the middle, with the decoders and the read and write circuits around them.

![Standard cells and wires below the RAM](images/gds_zoom.png)

## The layers

Every layer has two numbers. The PDK defines what they mean:

| Layer | Numbers | What it is |
|---|---|---|
| nwell | 64/20 | the area where PMOS transistors go |
| diff | 65/20 | the active silicon |
| poly | 66/20 | the transistor gates |
| li1 | 67/20 | local wires inside a cell |
| met1 | 68/20 | first metal |
| met2 | 69/20 | second metal |
| met3 | 70/20 | third metal |
| met4 | 71/20 | fourth metal |
| met5 | 72/20 | fifth metal |

Two layers are joined by a separate layer of small squares, for example via (68/44) between met1 and met2.

## One cell

Open the cell tree in the top left corner and find `sky130_fd_sc_hd__nor2_1`. Right-click it and choose Show As New Top.

![The NOR gate from top to bottom](images/nor2.png)

The two blue bars are the supply rails on met1, `VPWR` at the top and `VGND` at the bottom. The red vertical lines are poly, one for each input. The green areas are the active silicon.

A transistor is where poly crosses the active silicon. Count the crossings: two in the upper green area and two in the lower one. The upper area lies in the N-well (the thin outline), so these two are PMOS. The lower two are NMOS.

![A transistor from above and from the side](images/transistor.svg)

*Fig. 1. An NMOS transistor: (a) from above, (b) cut along the dashed line.*

Between the two gates in the upper area there is no contact. The two PMOS transistors are in series there. That is how a CMOS NOR works: the output only goes to 1 when both inputs are 0.

![The circuit of the NOR gate](images/nor2_circuit.svg)

*Fig. 2. The circuit of the cell `nor2_1`. `Y` is 1 only if both PMOS transistors conduct. The node between them has no contact in the layout, and Magic calls it `a_109_297#`.*

You saw this same cell in the `.lib` file as a table of delays, and in the LEF file as a box with pins. Now you know all three views of it.

## Exercises

1. Measure the gate length (the width of a poly line) with the ruler. Which number in the name SKY130 did you expect?
2. Measure the height of the cell from the middle of one rail to the middle of the other. Where did you see this number before?
3. Open `sky130_fd_sc_hd__nand2_1`. What is different, and what does it tell you?
4. Press `*` in the full chip and look at a bit cell of the RAM. Compare its size with a flip-flop, `sky130_fd_sc_hd__dfrtp_1`.

<details>
<summary>Answers</summary>

1. It is 0.15 µm, a little more than the 130 nm in the name of the process.
2. 2.72 µm, the height of a row in the [first place and route guide](../03_place_and_route/01_import.md).
3. The missing contact is in the lower area now. The NMOS transistors are in series and the PMOS ones are parallel, which makes it a NAND.
4. The bit cells repeat every 3.12 x 1.97 µm, about 6 µm². The flip-flop takes 9.2 x 2.72 µm, or 25 µm², four times as much, and it would also need gates to select the right word. That is why we use a RAM macro for 1 KB.

</details>

Next: [design rules](03_drc.md)
