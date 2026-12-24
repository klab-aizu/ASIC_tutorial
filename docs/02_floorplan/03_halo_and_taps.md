# Session 7: Space around the RAMs, and cells without a function

After this session you know how to keep areas free, and you know two kinds of cells that do nothing and that you can't leave out.

> **Before you start:** in a new terminal, type `cd ~/WORKSPACE/backend_design` and `source scripts/setup/env.sh`. You need the run `first` from session 1.

## 1. Why the space?

The edge of a RAM is a crowded place. Our RAM has 74 signal pins in a row at its lower edge (70 of port 0 and 4 of port 1), and a wire goes to each of them. If gates stand directly in front of the pins, their own wires need the same space.

![The area in front of a RAM](images/halo.svg)

*Fig. 1. The halo keeps all cells away. In the soft area behind it, only a part of the space may be filled.*

There are three tools for this:

| Tool | What it does | When |
|---|---|---|
| halo | no cell may stand within this distance | always around RAMs |
| soft blockage | only so many percent of an area may be filled | in front of many pins, in narrow channels |
| hard blockage | no cell at all in this area | for areas that somebody else needs |

Our flow sets a halo of 8 um with this command:

```tcl
addHaloToBlock 8 8 8 8 u_ram_w
```

The four numbers are left, bottom, right and top. A halo belongs to the RAM and moves with it. A blockage is a box at a fixed place.

## 2. Cells that do nothing

Open the floorplan again and zoom in on the left end of a few rows:

```bash
pnr.sh run size to=2
pnr.sh open size
```

![Tap cells in the rows](images/taps.png)

*Fig. 2. The lower edge of the channel. The tap cells stand in regular columns. The end caps are further to the left and right.*

There are no gates yet, but there are already 3370 cells.

![Tap cells](images/tap_cells.svg)

*Fig. 3. (a) Tap cells are shifted from row to row. (b) What is inside: a contact to the wafer and one to the N-well.*

**Tap cells** contain only the connection of the wafer and the N-well to the supply. You saw in session 4 that the gates don't have one. The rule of the factory says that a tap must be within 15 um of every transistor. If it's too far, the voltage of the wafer below the transistor can move, and in a bad case a large current starts to flow and never stops. This is called *latch-up*, and it destroys the chip.

**End caps** close a row. The factory doesn't want a transistor right at the edge of the N-well, where the pattern isn't as regular as in the middle. We use a small cell with only a capacitor in it.

```tcl
addEndCap -preCap sky130_fd_sc_hd__decap_3 -postCap sky130_fd_sc_hd__decap_3 -prefix ENDCAP
addWellTap -cell sky130_fd_sc_hd__tapvpwrvgnd_1 -cellInterval 26 -checkerBoard -prefix WELLTAP
```

> **Guess first:** the distance between two taps in the same row is 26 um, so a gate in the middle has 13 um to each. Why do we shift them in every second row (`-checkerBoard`)?

<details>
<summary>Answer</summary>

Two neighbouring rows share their N-well or their piece of the wafer. With the shift, a gate that's far away from the taps in its own row has one close by in the next row. So the same number of taps covers the area better.

</details>

Count them with a command in Innovus, then close it:

```tcl
llength [dbGet -e top.insts.name WELLTAP* -p]
llength [dbGet -e top.insts.name ENDCAP* -p]
exit
```

You should get 2052 taps and 1318 end caps.

Both have to be placed before the gates, because they need fixed places. They also have to be there for each cut row: at a RAM a row stops and starts again, so there's an end cap on each side of it.

## Exercise 1: without a halo

**What to do.** Run the flow without a halo, and once more with a soft area of 50% in front of the pins.

**Before you run it, guess:** will there be DRC violations? Will the wires be longer or shorter?

**Run.**

```bash
pnr.sh run halo0 HALO=0
pnr.sh run soft from=first:1 BLOCKAGE=50
pnr.sh table first halo0 soft
```

`from=first:1` takes the result of step 1 from the run `first` and continues from there. That saves time when a setting isn't used before.

**Done when** you can say whether our halo is worth its space.

<details>
<summary>Solution</summary>

```
run               setup ns   hold ns density %     wire um   cells    DRC
first                0.070     0.118    77.045  53475.3600    1619      0
halo0                0.064     0.141    77.015  50259.0850    1599      0
soft                 0.059     0.146    77.030  52992.0400    1605      0
```

All three are clean, and without a halo the wires are even 6% shorter, because the gates can stand closer to the RAM pins. The slack differs by 11 ps at most, and that means nothing. So for this block, the halo isn't worth much. The channel is wide, and the gates fill only about a quarter of it (session 5).

A halo is an insurance. It pays off when the channel is full, when more than one signal per pin has to turn around at the edge of the RAM, or when the block next to it has its own wells right at its edge. Most teams use one everywhere, because a few um cost less than a repair in the last week.

</details>

## Exercise 2: forget the taps

**What to do.** Find out who notices when there are no tap cells.

**Rules.** Switch off only the line with `addWellTap`, and put it back afterwards. Run all steps and all checks.

**Before you start, guess:** which of these will complain: Innovus, the DRC, the LVS?

**File:** `scripts/flow/2_floorplan.tcl`. Put a `#` in front of the line `addWellTap`, and remove it again after the exercise. (`git diff` shows whether you forgot something.)

**Run.**

```bash
pnr.sh run notap
drc.sh notap
lvs.sh notap
git checkout scripts/flow/2_floorplan.tcl
```

**Done when** you know which tool you can trust with this.

<details>
<summary>Solution</summary>

- **Innovus** says nothing. No DRC violation, no antenna violation, and the timing is clean. It doesn't know that taps are needed.
- **The DRC** reports 36,719 markers:

  ```
  18565	N-diff distance to P-tap must be < 15.0um (LU.2)
  17794	P-diff distance to N-tap must be < 15.0um (LU.3)
  360	All nwells must contain metal-connected N+ taps (nwell.4)
  DRC_TOTAL 36719
  ```

- **The LVS** says `Netlists do not match`. The layout has 2320 nets instead of 1990. The 330 additional ones are the wells: without a tap, each piece of N-well is a net of its own, with no connection to `VPWR`.

So Innovus can be completely satisfied with a chip that would destroy itself. That's the reason why the checks are done with other programs.

</details>

## What to remember

- Halo around every RAM. Soft areas where many wires need space.
- Tap cells and end caps are placed first and never moved.
- Some rules can only be seen by a tool that looks inside the cells.

Next: [Session 8, the power grid](04_power_grid.md)
