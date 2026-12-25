# Session 21: DRC on the whole chip

After this session you can run a DRC on a layout with a hundred thousand shapes, find each error in the window, and repair it.

> **Before you start:** in a new terminal, type `cd ~/WORKSPACE/backend_design` and `source scripts/setup/env.sh`. You need the run `first` from session 1.

## 1. Run it

```bash
drc.sh first
```

After about half a minute you see `DRC_TOTAL 0`. Three things happen in the script:

1. KLayout removes the contents of the RAMs. Only the ends of their wires stay. The transistors in a RAM are packed more tightly than the normal rules allow. The factory has special rules for them, and the RAM has been checked by the people who made it. If we checked it again with the normal rules, we would get thousands of errors that aren't errors.
2. Magic reads the layout and checks all rules.
3. The errors are written into a file that KLayout can show.

> **Guess first:** Innovus had already said `No DRC violations`. What can Magic find that Innovus can't?

<details>
<summary>Answer</summary>

Everything below `li1`: wells, diffusion, poly, taps. Innovus sees cells as boxes. For example, a missing filler cell leaves a gap in the N-well, and Innovus doesn't mind.

</details>

## 2. A layout with errors

`lab.sh` makes a copy of your layout and hides errors in it:

```bash
lab.sh drc1
```

It prints the command for the check. Run it:

```bash
drc.sh work/labs/drc1.gds dot4
```

```
8	Metal2 overlap of via2 < 0.045um in one direction (via2.4a - via2.4)
5	Metal3 overlap of via2 < 0.025um (met3.4)
5	Metal2 width < 0.14um (met2.1)
2	Metal3 spacing < 0.3um (met3.2)
1	N-well spacing < 1.27um (nwell.2a)
1	Metal1 minimum area < 0.083um^2 (met1.6)
DRC_TOTAL 22
```

(Your numbers can be a bit different, because your layout isn't exactly the same as ours.) The first column is the number of places that are marked, not the number of mistakes. We made only five mistakes. One mistake can break two rules, and a long one gets several marks.

## 3. Find them

Open the layout together with the list of errors:

```bash
view.sh work/labs/drc1.gds drc edit
```

`edit` lets you change the layout.

![The marker browser](images/drc_markers.png)

*Fig. 1. KLayout with the marker browser.*

If the browser doesn't open on its own, choose `Tools > Marker Browser` in the menu.

1. In the left part, click on a rule. The middle part shows its marks.
2. Click on a mark. The layout jumps to the place.
3. The colours are confusing when all layers are visible. Hide all of them, and then show only the layers that the rule mentions.
4. Decide which family it is (session 20), and what the smallest repair is.

Work through all of them in this order: first the rules with one or two marks, then the others.

## 4. Repair

You need three tools in KLayout:

| What | How |
|---|---|
| draw a rectangle | click on the layer in the list, then `Box` in the toolbar, then two clicks |
| move an edge | choose `Partial`, click on the edge, then on the new place |
| delete | choose `Select`, click on the shape, press `Delete` |

To type exact sizes, press `q` after selecting a shape. A window shows its corners, and you can change the numbers.

Save the result with `File > Save As` as `work/labs/drc1_fixed.gds`, and check it again:

```bash
drc.sh work/labs/drc1_fixed.gds dot4
```

> **Guess first:** four of the five mistakes are shapes that aren't connected to anything. What would you do with them?

<details>
<summary>Answers for all five</summary>

This command prints what the script has done, with the places in your layout:

```bash
lab.sh answer drc1
```

| Mistake | Rules | Repair |
|---|---|---|
| a `met2` wire of 0.10 um | met2.1 | make it 0.14 um wide, or delete it |
| two `met3` wires with a space of 0.20 um | met3.2 | move one by 0.10 um |
| `via2` too close to the edge of the metal | via2.4a, met3.4 | make the metal larger |
| a piece of `met1` that is too small | met1.6 | make it 0.60 um long, or delete it |
| a filler is missing | nwell.2a | put the cell back |

In a real layout, a shape without a connection is always worth a question: where does it come from? If nobody needs it, delete it.

The filler is the most interesting one. You can see it in the window: in a row full of cells there's a gap of 0.92 um. The N-well on its left and right ends at the gap, and the two parts are too close to each other. The repair is `addFiller` in Innovus. In KLayout you can do it by hand:

1. Choose `Edit > Mode > Instance`. If you don't see the options for the new instance, press `F3`.
2. Type the name of the cell, here `sky130_fd_sc_hd__fill_2`.
3. Click on the lower left corner of the gap. The cell has to be turned like its neighbours. Press `q` to correct the position and the orientation.

</details>

## Exercise: three harder ones

**What to do.** Do the same with the second lab, `drc2`. This time one of the mistakes is right next to a signal.

**Rules.** Don't look at the answer before you have a repair for each mistake. After the repair, the DRC must be 0.

**Before you start:** one of these mistakes would also cause another problem that no DRC rule describes directly. Try to find out which one.

**File:** `work/labs/drc2_fixed.gds`

**Run.**

```bash
lab.sh drc2
drc.sh work/labs/drc2.gds dot4
view.sh work/labs/drc2.gds drc edit
```

**Done when** `drc.sh work/labs/drc2_fixed.gds dot4` prints `DRC_TOTAL 0`.

<details>
<summary>Hint</summary>

The gap in the N-well is 0.46 um wide this time. Which cell of our library has only one site?

</details>

<details>
<summary>Solution</summary>

```
4	Metal2 spacing < 0.14um (met2.2)
1	via3 width < 0.32um (via3.1 + 2 * via3.4)
1	N-well spacing < 1.27um (nwell.2a)
DRC_TOTAL 6
```

- **met2.2:** Somebody added a piece of `met2` right next to a signal, with 0.08 um instead of 0.14. It isn't connected to anything, so delete it.
- **via3.1:** A `via3` has 0.15 by 0.20 um. All vias of this layer must have exactly 0.20 by 0.20. Draw it again with the right size.
- **nwell.2a:** The gap has the width of one site, 0.46 um. Here a tap cell is missing. Put `sky130_fd_sc_hd__tapvpwrvgnd_1` into the gap, at its lower left corner and turned like its neighbours. This is the dangerous one. If you fill the gap with a `fill_1`, the DRC is happy again. But the gates nearby lose one of their taps. Here the others are still close enough, so there's no message about latch-up. With a few more missing, the chip could destroy itself.

A clean DRC isn't always a good repair. Ask what was there before.

</details>

## If something goes wrong

| What you see | What to do |
|---|---|
| thousands of errors inside a RAM | The cell of the RAM has another name than expected, so it wasn't removed. |
| the marks are in the wrong place | You opened another file than the one you checked. |
| KLayout doesn't let you draw | You forgot `edit`. |

## What to remember

- The number of marks isn't the number of mistakes.
- Start with the rules that have only a few marks.
- Look for the reason, not for the quickest way to zero.

Next: [Session 22, density and fill](04_density.md)
