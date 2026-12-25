# Session 19: Draw an inverter by hand

After this session you have drawn a layout yourself, rectangle by rectangle, and you have proof that it's correct.

> **Before you start:** in a new terminal, type `cd ~/WORKSPACE/backend_design` and `source scripts/setup/env.sh`. This session needs only the free tools. If you haven't seen the inside of a cell yet, read [session 4](../01_basics/04_inside_a_cell.md) first.

Innovus never draws a transistor. It uses cells that somebody else has drawn. When a check in the next sessions finds an error in such a drawing, you have to know what you're looking at, and the best way to learn that is to draw one.

## 1. The plan

We draw an inverter. It has an NMOS transistor at the bottom, a PMOS at the top, and one strip of poly that is the gate of both.

![The plan of the inverter](images/inv_plan.svg)

*Fig. 1. The parts of the inverter before the wires. Lengths are in um.*

Always make such a sketch first. Four things have to be connected at the end:

| Net | Connects |
|---|---|
| `VGND` | the lower tap and the left side of the NMOS |
| `VPWR` | the upper tap and the left side of the PMOS |
| `Y` | the right sides of both transistors |
| `A` | the poly strip |

## 2. Start Magic

Magic is a layout editor from the 1980s that is still in use. It checks the design rules while you draw. Start it with a new cell:

```bash
draw.sh inverter
```

![Magic with the first transistor](images/magic_nmos.png)

*Fig. 2. Magic after step 3.*

Two windows open. The large one shows the layout. The small one below it is the *console*, where you type commands. The box with the white frame is your cursor. Everything you do happens inside this box.

| Do this | With |
|---|---|
| set the lower left corner of the box | left mouse button |
| set the upper right corner | right mouse button |
| zoom to the box | `Ctrl` + `z` |
| zoom out | `Shift` + `z` |
| see everything | `v` |
| undo | `u` |
| delete all layers in the box | type `erase` in the console |

You can draw with the mouse: set the box, then click with the middle button on a colour in the list on the right. For exact sizes it's easier to type. These two lines in the console make a box and fill it with n-type diffusion:

```tcl
box 0.35um 1.00um 1.40um 1.65um
paint ndiff
```

The four numbers are the left, lower, right and upper edge.

## 3. The NMOS

You have the diffusion. Now add the gate:

```tcl
box 0.80um 0.85um 0.95um 3.95um
paint poly
```

Press `v` in the layout window. The place where the two cross has changed its colour. Put the box there with the mouse, type `select area`, and then `what`. Magic says `nmos`. You never drew a transistor. It's there because poly crosses diffusion.

> **Guess first:** the box of the diffusion is 0.65 um high and the poly is 0.15 um wide. What are W and L of this transistor?

<details>
<summary>Answer</summary>

W = 0.65 um, L = 0.15 um. L is the width of the poly, because the current flows across it, from the left side to the right side.

</details>

Look at the button `DRC` in the menu bar. It should be yellow, which means that there's no error at the moment. Now make one on purpose. Draw a second strip of poly, too narrow and too close:

```tcl
box 1.05um 0.85um 1.15um 1.80um
paint poly
```

![A drawing with two errors](images/magic_error.png)

*Fig. 3. White dots mark the errors, and the button shows how many there are.*

Leave the box where it is, and ask why:

```tcl
drc why
```

```
poly spacing < 0.21um (poly.2)
poly width < 0.15um (poly.1a)
```

This command is all you need to repair a layout. It says which rule is broken and what the number should be. Press `u` in the layout window to undo the strip, and check that the button is yellow again.

## 4. The PMOS

A PMOS is the same with p-type diffusion, and it stands in an N-well. The poly is already there.

```tcl
box 0.00um 2.55um 1.75um 4.75um
paint nwell
box 0.35um 2.80um 1.40um 3.80um
paint pdiff
```

The well is much larger than the diffusion. It has to reach at least 0.18 um beyond it on every side, and it also has to hold the tap.

## 5. Contacts

A contact is a hole in the glass with metal in it. In Magic, a contact has its own name for each thing it stands on:

```tcl
box 0.47um 1.20um 0.64um 1.45um
paint ndiffc
box 1.11um 1.20um 1.28um 1.45um
paint ndiffc
box 0.47um 3.05um 0.64um 3.55um
paint pdiffc
box 1.11um 3.05um 1.28um 3.55um
paint pdiffc
```

You draw one area, and Magic later fills it with as many small squares as fit.

The poly strip is too narrow for a contact. Make it wider in the middle, between the two transistors, and put the contact there:

```tcl
box 0.42um 2.05um 0.95um 2.35um
paint poly
box 0.50um 2.115um 0.67um 2.285um
paint polycont
```

## 6. The taps

The wafer has to be connected to `VGND` and the N-well to `VPWR` (session 4). For this, draw a strip of p-type diffusion outside of the well, and a strip of n-type inside, each with a long contact:

```tcl
box 0.35um 0.10um 1.40um 0.50um
paint psubdiff
box 0.47um 0.215um 1.28um 0.385um
paint psubdiffcont
box 0.35um 4.15um 1.40um 4.55um
paint nsubdiff
box 0.47um 4.265um 1.28um 4.435um
paint nsubdiffcont
```

## 7. The wires

All wires of this cell fit on `li1`, which Magic calls `li`:

```tcl
box 0.35um 0.215um 1.40um 0.385um
paint li
box 0.47um 0.215um 0.64um 1.53um
paint li
box 0.35um 4.265um 1.40um 4.435um
paint li
box 0.47um 2.97um 0.64um 4.435um
paint li
box 1.11um 1.12um 1.28um 3.63um
paint li
box 0.42um 2.115um 0.75um 2.285um
paint li
```

These are, in this order: `VGND`, its connection to the NMOS, `VPWR`, its connection to the PMOS, Y, and A.

![The finished inverter](images/magic_inv.png)

*Fig. 4. The finished inverter.*

## 8. Names

A layout has no names for its nets. To say which wire is A, you put a label on it, and `port make` turns the label into a pin with a number:

```tcl
box 0.80um 0.24um 0.95um 0.36um
label VGND c li
port make 1
box 0.80um 4.29um 0.95um 4.41um
label VPWR c li
port make 2
box 0.52um 2.14um 0.64um 2.26um
label A c li
port make 3
box 1.13um 2.14um 1.26um 2.26um
label Y c li
port make 4
save inverter
quit
```

The last two lines save the cell and close Magic.

## 9. Is it correct?

There are two questions, as always. Can it be made, and is it an inverter? For the second one we need something to compare with. `labs/19_draw/inverter.spice` is the circuit as a text file, with one line for each transistor. Look at it, then run both checks:

```bash
cat labs/19_draw/inverter.spice
draw.sh check inverter labs/19_draw/inverter.spice
```

```
DRC: total: 0
LVS:

Final result: Circuits match uniquely.
```

If you typed everything as above, you see exactly this. If not, the DRC line names the rule. For the LVS, look again at the table in section 1 and follow each net with your finger.

If you got lost somewhere, the file `labs/19_draw/inverter.tcl` has all the commands, and this builds and opens the finished cell:

```bash
draw.sh inverter labs/19_draw/inverter.tcl
```

## Exercise: a NAND gate

**What to do.** Draw a NAND gate with two inputs. It has the same transistors as the inverter, but two of each.

![The circuit of the NAND gate](images/nand_circuit.svg)

*Fig. 5. The two NMOS are in series, the two PMOS in parallel.*

**Rules.**

- All transistors have L = 0.15 um. The NMOS have W = 0.65 um and the PMOS 1.00 um.
- Use only `li` for the wires.
- The pins are called `VGND`, `VPWR`, `A`, `B` and `Y`.

**Before you write:** make a sketch like Fig. 1. Two NMOS in series need no contact between them, so one piece of diffusion with two gates is enough. In what order do the nets come on the diffusion of the PMOS, from left to right, if both ends should be `VPWR`?

**File:** `work/draw/nand2.tcl`, with one line for each command. A file is easier to repair than a list of mouse clicks. You can use the short form from our solution: copy the first lines with `proc rect` and `proc pin` from `labs/19_draw/inverter.tcl`.

**Run.**

```bash
draw.sh nand2 work/draw/nand2.tcl
draw.sh check nand2 labs/19_draw/nand2.spice
```

**Done when** the DRC says 0 and the LVS says `Circuits match uniquely.`

<details>
<summary>Hint</summary>

Start with the inverter. Make both pieces of diffusion 0.64 um wider, and add a second strip of poly 0.64 um to the right of the first. On the PMOS side the order is `VPWR`, gate, Y, gate, `VPWR`. On the NMOS side it is `VGND`, gate, gate, Y. So the wire of Y has to go from the middle of the PMOS to the right end of the NMOS.

</details>

<details>
<summary>Solution</summary>

The complete file is `labs/19_draw/nand2.tcl`. Build it under another name and compare it with yours:

```bash
draw.sh nand2_ours labs/19_draw/nand2.tcl
```

These are the lines that are different from the inverter:

```tcl
rect ndiff 0.35 1.00 2.04 1.65      ;# one piece for both NMOS
rect poly  0.80 0.85 0.95 3.95
rect poly  1.44 0.85 1.59 3.95
rect li 1.11 1.75 1.28 3.63         ;# Y: down from the middle of the PMOS,
rect li 1.11 1.75 1.92 1.92         ;# to the right,
rect li 1.75 1.12 1.92 1.92         ;# and down to the last NMOS
```

</details>

## If something goes wrong

| What you see | What to do |
|---|---|
| nothing is painted | The box is empty or somewhere else. Type `box` to see where it is. |
| you paint, but far away from the rest | You forgot `um`. Without it, Magic counts in its own small units. |
| errors that don't go away | Set the box around the white dots and type `drc why`. |
| the LVS says `failed pin matching` | A label is missing, or it's on the wrong wire. |
| `quit` asks whether to save | You changed something after `save`. |

## What to remember

- Poly across diffusion is a transistor. You draw shapes, and the devices follow from them.
- `drc why` tells you the rule and the number.
- Every NMOS needs a tap to `VGND` nearby, every N-well a tap to `VPWR`.
- DRC and LVS are different questions. You always need both.

Next: [Session 20, the families of rules](02_rules.md)
