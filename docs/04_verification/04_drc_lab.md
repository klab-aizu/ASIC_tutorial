# Lab: find five DRC errors

In this lab you get a layout with five planted errors. You find them in KLayout, fix them, and run DRC again until it is clean.

```bash
scripts/verify/lab.sh drc
GDS=$PWD/work/labs/drc.gds scripts/verify/run_drc.sh
```

```
Layout: work/labs/drc.gds
DRC_TOTAL 15
```

Five errors give 15 messages, because Magic splits some of them into pieces. This is normal. One mistake can cause thousands of messages, so count the rules first:

```bash
cut -f1,2 work/drc/drc.rpt
```

```
1	N-well spacing < 1.27um (nwell.2a)
2	Metal3 spacing < 0.3um (met3.2)
8	Metal2 overlap of via2 < 0.045um in one direction (via2.4a - via2.4)
3	Metal2 width < 0.14um (met2.1)
1	Metal2 minimum area < 0.0676um^2 (met2.6)
```

## Jump to an error

```bash
scripts/verify/view.sh work/labs/drc.gds drc edit
```

`drc` loads the list of errors, and `edit` allows you to change the layout.

1. Open Tools > Marker Browser.
2. Open By Category. There is one line for each rule.
3. Click the line for met3, then the first entry under Markers.

![The marker browser, and the two met3 wires that are too close](images/markers.png)

The window jumps to the place, and the black outline shows where the rule is broken. Hide the layers you don't need, or you won't see much. Double-click a layer to hide it. Here you only need met3 (70/20).

The two light blue wires are 0.2 µm apart. Measure it with the ruler. The rule asks for 0.3 µm.

## Fix it

1. Select the lower or the upper wire with a click, and press `q`. A window shows its coordinates.
2. Change them so that the distance is 0.3 µm or more, and click OK.

You could also drag the wire with the mouse. Typing the numbers is more exact.

Now find and fix the other errors yourself. For each one, write down three things: which rule, what is wrong, and what you would do about it. The N-well error is the hardest.

![The gap in the N-well](images/nwell_gap.png)

Look at the row it is in. What is on the left and on the right of the gap, and what should be between them?

When you are done, save the layout with File > Save As as `work/labs/drc_fixed.gds`, and check it:

```bash
GDS=$PWD/work/labs/drc_fixed.gds scripts/verify/run_drc.sh
```

If the number isn't 0, open the marker browser again. It is common that a fix causes a new error next to it.

<details>
<summary>Answers</summary>

| Rule | Where (µm) | What is wrong | One way to fix it |
|---|---|---|---|
| met3.2 | 43, 320 | two wires, 0.2 µm apart | move the upper one up by 0.1 µm |
| met2.1 | 45, 300 | a wire 0.10 µm wide | make it 0.14 µm wide |
| met2.6 | 45, 360 | a piece of 0.14 x 0.30 µm, 0.042 µm² | make it 0.50 µm long |
| via2.4 | 45, 340 | the met2 square is exactly as large as the via | make it 0.4 x 0.4 µm |
| nwell.2a | 41, 493 | a filler cell is missing | put `sky130_fd_sc_hd__fill_2` back at 40.48, 491.98 |

For the filler cell, choose Instance in the toolbar, enter the cell name, and click near the gap. Then select it, press `q`, and type the exact position.

With these five fixes we get `DRC_TOTAL 0`.

</details>

## What you can learn from the N-well error

Nobody drew the N-well of this row as one piece. Every cell brings its own part of it, and the parts join because the cells touch. One missing filler cell of 0.92 µm leaves a gap, and so do the supply rails on met1. `addFiller` in the [routing guide](../03_place_and_route/06_routing.md) is there to prevent this.

Run the check on the real layout again, so that the report belongs to it:

```bash
scripts/verify/run_drc.sh
```

Next: [compare the layout with the netlist](05_lvs.md)
