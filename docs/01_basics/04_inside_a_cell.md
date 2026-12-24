# Session 4: Inside a cell

After this session you recognize a transistor when you see one in a layout, and you know what the colours in the layout programs mean. You need this for the DRC and the LVS later.

> **Before you start:** in a new terminal, type `cd ~/WORKSPACE/backend_design` and `source scripts/setup/env.sh`. This session needs only KLayout.

## 1. A transistor from above

An *NMOS* transistor is a switch. If its gate is at 1, a current can flow between its two other pins, source and drain. A *PMOS* transistor is the opposite: it conducts when the gate is at 0. All logic gates in this course are made of these two.

![A transistor from above and from the side](images/transistor.svg)

*Fig. 1. (a) From above, a transistor is a strip of poly across a piece of diffusion. (b) The cut along the dashed line.*

In a layout there is no symbol for a transistor. There are only two shapes that cross each other:

- *Diffusion* is a piece of silicon that conducts.
- *Poly* is a wire of silicon on top of it, separated by a very thin layer of glass (the oxide).

Where they cross, the poly switches the current in the diffusion below. The transistor has a *length* L, which is the width of the poly strip, here 0.15 um. Its *width* W is the height of the diffusion. A wide transistor carries more current.

The two kinds need different ground to stand on. An NMOS stands in the p-type silicon of the wafer. A PMOS needs n-type silicon, so the factory first makes a large area of it, the *N-well*.

![An inverter as a circuit and as a cut through the chip](images/inverter.svg)

*Fig. 2. An inverter. If A is 1, the NMOS connects Y to `VGND`. If A is 0, the PMOS connects Y to `VPWR`. The two taps connect the wafer and the N-well to the supply.*

## 2. Open the cells

1. Start KLayout with the layouts of all standard cells:

   ```bash
   klayout -nn $PDK/libs.tech/klayout/tech/sky130A.lyt -l $PDK/libs.tech/klayout/tech/sky130A.lyp $SC/gds/sky130_fd_sc_hd.gds
   ```

2. On the left is the list of cells. Click into it, press `Ctrl+F`, and type `inv_1`. Go to `sky130_fd_sc_hd__inv_1`.
3. Right-click the cell and choose `Show As New Top`.
4. Press `F2` to fit it in the window, then `*` to see all levels.

![The smallest inverter in KLayout](images/inv_kl.png)

*Fig. 3. The cell `inv_1`. The PMOS is in the upper half, inside the N-well.*

| Do this | With |
|---|---|
| fit the cell in the window | `F2` |
| zoom in on an area | drag with the right mouse button |
| zoom | mouse wheel |
| show or hide a layer | double-click it in the list on the right |
| measure a distance | `Ruler` in the toolbar, then two clicks |

## 3. Find the parts

There are many layers. Hide them all (right-click in the layer list, `Hide All`), and then show them one after the other with a double click. Look at each before you add the next:

| Step | Show | What you see |
|---|---|---|
| 1 | `nwell` | the upper half of the cell |
| 2 | `diff` | two rectangles, one for each transistor |
| 3 | `poly` | the gate. It crosses both rectangles, so there are two transistors with the same gate. |
| 4 | `licon1` | small squares, the contacts down to diffusion and poly |
| 5 | `li1` | the first wires: Y connects both transistors on the right |
| 6 | `mcon` and `met1` | the supply rails at the upper and lower edge |

Now measure the two transistors with the ruler. Measure L across the poly, and W along the poly, only where it is above the diffusion.

> **Guess first:** will the PMOS and the NMOS have the same width?

<details>
<summary>Answer</summary>

No. The PMOS has W = 1.00 um and the NMOS 0.65 um. The charges in a PMOS move more slowly, so it needs more width for a similar current. Both have L = 0.15 um.

</details>

## 4. Where is the tap?

Look at Fig. 2 again. The wafer and the N-well have to be connected to the supply, or the transistors don't work properly. Search for a piece of `tap` in `inv_1`. There is none.

The library leaves it out to save space. Instead, it has a cell which contains only the two taps: `sky130_fd_sc_hd__tapvpwrvgnd_1`. Open it in the same way. In a real chip, there must be one of these cells near every transistor, and we have to add them ourselves (session 7). If you forget them, Innovus won't complain. The LVS will.

## 5. A cell with two inputs

Open `sky130_fd_sc_hd__nand2_1`, hide everything and show the same layers. This time two poly strips cross the diffusion.

- In the lower half, the two NMOS stand in a row: `VGND`, gate, gate, Y. The current has to go through both. There's no contact between them, because nobody needs to reach this point.
- In the upper half, there are contacts on both sides of each gate. Either of the two PMOS can connect Y to `VPWR`.

This is the pattern in all CMOS gates: what is in series below is in parallel above.

## Exercise 1: read a circuit from a layout

**What to do.** Open the cell `sky130_fd_sc_hd__nor2_1`. Draw its circuit on paper, with four transistors.

**Rules.** Don't look up the netlist before you're done. Follow the contacts and `li1`.

**Before you write:** which half has the transistors in series this time?

**Done when** your drawing explains this table:

| A | B | Y |
|---|---|---|
| 0 | 0 | 1 |
| 0 | 1 | 0 |
| 1 | 0 | 0 |
| 1 | 1 | 0 |

<details>
<summary>Hint</summary>

Start at `VPWR` in the upper half and go to Y. How many poly strips do you cross?

</details>

<details>
<summary>Solution</summary>

![The circuit of the NOR gate](images/nor2_circuit.svg)

*Fig. 4. The two PMOS are in series. Only if both inputs are 0, Y is connected to `VPWR`. Each NMOS alone can pull Y down.*

You can compare it with the netlist of the factory:

```bash
grep -A6 "subckt sky130_fd_sc_hd__nor2_1 " $SC/spice/sky130_fd_sc_hd.spice
```

`pfet` is the PMOS and `nfet` the NMOS. The first three names after each `X` are drain, gate and source, the fourth is the well or the wafer below.

</details>

## Exercise 2: what does the strength mean?

**What to do.** Compare `inv_1`, `inv_2` and `inv_4`. For each, count the gates, and add up the width of all PMOS.

**Done when** you can explain the number at the end of the name.

<details>
<summary>Solution</summary>

`inv_1` has one gate and 1.00 um of PMOS, `inv_2` two gates and 2.00 um, `inv_4` four gates and 4.00 um. The gates of one cell are connected and work together like one wide transistor. Nobody makes a single one with W = 4 um, because it would not fit into the height of a row.

</details>

## What to remember

- Poly across diffusion is a transistor. L is the width of the poly, W the length of the crossing.
- PMOS in the N-well at the top, NMOS at the bottom, shared supply rails at the edges.
- The standard cells have no taps. Somebody has to add them.

Next: [Session 5, the size of the chip](../02_floorplan/01_size.md)
