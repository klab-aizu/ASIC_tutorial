# Session 1: From gates to a layout

After this session you have turned a netlist into a finished layout once, from beginning to end. You won't understand every step yet. The rest of the course goes through them one by one.

> **Before you start:** finish the [setup](../00_setup/01_setup.md). In a new terminal, type `cd ~/WORKSPACE/backend_design` and `source scripts/setup/env.sh`.

## 1. What is still missing?

After synthesis you have a list of gates and the connections between them. A factory can't build that. It needs drawings, one for each layer of the chip, with millions of rectangles. The *backend* makes these drawings.

![The way from a netlist to a layout](images/flow.svg)

*Fig. 1. The course follows this picture from top to bottom.*

There are four questions on the way:

1. Where does each gate go? Where do the RAMs go?
2. How does every gate get its supply voltage?
3. Which way does each wire take?
4. Is the result fast enough, can it be made, and is it still our circuit?

One program, *Innovus* from Cadence, does the first three. Others check its work.

## 2. Our circuit

`dot4` reads two lists of numbers from two RAMs, multiplies them in pairs, and adds up the products. It has 1467 gates and two RAMs of 1 KB. It's small enough to be finished in a few minutes, and it has the same problems as a large one.

If you are interested in the Verilog code, look at `design/dot4/rtl/dot4.v`. You don't need it for the backend.

## 3. Run everything once

Start the whole flow. `first` is the name of the run, and you can choose any other. This course uses `first` as the run that you compare everything with.

```bash
pnr.sh run first
```

The script starts Innovus without a window and prints a line after each step. Watch the times:

```
  1_import        6 s
  2_floorplan     2 s
  3_power         3 s
  4_place        65 s
  5_clock        85 s
  6_route        54 s
  7_finish        8 s
first:
  1_import        setup slack   0.563 ns (0 paths too slow)   hold slack       - ns (-)
  4_place         setup slack   0.001 ns (0 paths too slow)   hold slack       - ns (-)
  5_clock         setup slack   0.101 ns (0 paths too slow)   hold slack   0.127 ns (0)
  6_route_before  setup slack   0.070 ns (0 paths too slow)   hold slack   0.118 ns (0)
  7_finish        setup slack   0.070 ns (0 paths too slow)   hold slack   0.118 ns (0)
  DRC: No DRC violations were found   antenna: No Violations Found
```

![What each step adds](images/steps.svg)

*Fig. 2. The steps, one after the other. At first the cells and RAMs have no place. At the end, everything is connected.*

| Step | What happens | Session |
|---|---|---|
| 1 import | read all files | 2, 3 |
| 2 floorplan | size of the block, places for the RAMs and pins | 5 to 7 |
| 3 power | wide wires for the supply voltage | 8, 9 |
| 4 place | a place for every cell | 10, 11 |
| 5 clock | a tree of buffers for the clock | 12 to 14 |
| 6 route | all other wires | 15, 16 |
| 7 finish | fill the gaps, check, write the files | 17, 18, 22 |

## 4. Read the summary

The lines at the end compare the timing after each step. *Slack* is the time that's left. If the slowest path needs 9.8 ns and the clock gives it 10 ns, the slack is 0.2 ns. A negative slack means that the circuit is too slow.

![Setup and hold](images/setup_hold.svg)

*Fig. 3. (a) Setup: the data has to arrive before the next clock edge. (b) Hold: it must not change too soon after the edge.*

> **Guess first:** look at the setup slack after step 1 and after step 7. Why does it change so much, although the gates are the same?

<details>
<summary>Answer</summary>

After step 1 nothing has a place, so Innovus doesn't know how long the wires are. It works with a simple estimate. With every step it knows more: first the places, then the real clock, then the real wires. In between, it also repairs the paths that are too slow, with stronger gates and extra buffers.

</details>

## 5. Look at the result

Open the layout in Innovus:

```bash
pnr.sh open first
```

1. Wait until a window appears with the layout in it. This takes about 20 seconds.
2. Press `f` to see all of it.
3. Zoom in: drag a frame with the right mouse button around a small area between the two RAMs. Do it again, until you can see single wires.
4. Click on a wire. Its name is shown in the line at the bottom. Press `q` to see its properties.
5. Press `f` to go back.

![The finished layout](images/first_full.png)

*Fig. 4. `dot4` in Innovus. The two RAMs take most of the area. All gates are in the channel between them.*

![The channel, enlarged](images/first_zoom.png)

*Fig. 5. A small part of the channel. Each colour is a layer.*

Close Innovus by typing `exit` in the terminal in which you started it.

Now open the same thing in KLayout. This is the file that would go to the factory:

```bash
view.sh first
```

If KLayout asks about showing all levels, answer `Yes`. Press `F2` to fit the window, and then `*` to show all levels. Now you can see inside the cells too, down to the transistors. Innovus never saw any of that. It worked with the outlines only, and the insides were added when it wrote the file.

## 6. Two last checks

First: does the drawing follow the rules of the factory? This check is called *DRC* (design rule check). It takes about half a minute:

```bash
drc.sh first
```

```
DRC_TOTAL 0
```

Second: is it still our circuit? For this, a program reads the drawing, finds the transistors and wires in it, and compares them with the netlist. This is called *LVS* (layout versus schematic). It takes about a minute:

```bash
lvs.sh first
```

At the end you should see `Final result: Circuits match uniquely.`

You now have a layout that could be made. From here on we take it apart.

## Exercise: a second run

**What to do.** Make the clock slower and see what changes. Run the flow with a period of 14 ns, then compare the two runs.

**Rules.** Don't edit any file. All settings of the flow can be changed on the command line. `scripts/flow/settings.tcl` has the list.

**Before you run it, guess:** will the block get smaller? Will it have fewer cells? Shorter wires?

**Run.**

```bash
pnr.sh run slow PERIOD=14
pnr.sh table first slow
```

The columns of the table:

| Column | Meaning |
|---|---|
| `setup ns`, `hold ns` | the worst slack at the end |
| `density %` | the part of the core that is covered by gates and RAMs |
| `wire um` | the length of all signal wires together |
| `cells` | the number of gates |
| `DRC` | design rule violations that Innovus sees |

**Done when** you have the table and an explanation for each column.

<details>
<summary>Solution</summary>

```
run               setup ns   hold ns density %     wire um   cells    DRC
first                0.070     0.118    77.045  53475.3600    1619      0
slow                 3.078     0.141    77.025  53162.4800    1608      0
```

- The setup slack grows from 0.07 to 3.08 ns, because each cycle has 4 ns more.
- The hold slack doesn't follow the clock period. The small change comes from other places and other wires.
- Cells and wires stay almost the same. The netlist was made for 10 ns, and Innovus only adds things to it. A slower clock doesn't make it take gates away. If you want a smaller circuit, you have to start with the synthesis.
- The power isn't in the table, but it's in `work/pnr/slow/rpt/power.rpt`. It falls from 6.26 to 4.46 mW, because everything switches less often.

</details>

## If something goes wrong

| What you see | What to do |
|---|---|
| `Run: source scripts/setup/env.sh` | You opened a new terminal. Load the settings again. |
| `Innovus stopped` | Look at the last lines of `work/pnr/first/run.out`. Often there is no free licence, or the disk is full. |
| `cannot open display` | The terminal has no connection to a screen. Use VNC or `ssh -X`. |
| the window is empty | press `f` |

## What to remember

- The backend turns a netlist into drawings for the factory.
- Innovus knows only the outlines and pins of the cells.
- Slack is the time that's left. It has to be zero or more.
- DRC: can it be made? LVS: is it our circuit?

Next: [Session 2, the files](02_the_files.md)
