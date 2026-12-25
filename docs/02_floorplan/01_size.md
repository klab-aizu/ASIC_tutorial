# Session 5: Size, rows and pins

After this session you can choose the size of a block with a reason, and you know what "too small" looks like before the tool tells you.

> **Before you start:** in a new terminal, type `cd ~/WORKSPACE/backend_design` and `source scripts/setup/env.sh`. You need the run `first` from session 1.

The *floorplan* is the part of the backend where you decide the most and the tool the least. It takes one second to run. If it's bad, no later step can repair it.

## 1. How large is our circuit?

Look at the numbers of the finished run:

```bash
grep "Total area" work/pnr/first/rpt/summary.rpt
```

| | Area, square um |
|---|---|
| gates and flip-flops | 18,075 |
| two RAMs | 381,425 |
| core | 518,525 |

(The command also prints 105,411 square um for all standard cells. This number includes the fillers and the tap cells.)

So 95% of our circuit is RAM. The gates alone would fit into a square of 135 um. This is normal: in many chips the memories take more space than everything else.

How large should the core be? Two rules help:

- **Gates need air.** Between the gates there has to be room for wires, for buffers that come later, and for the clock tree. People start with 60 to 70% of the area for gates. This number is called the *utilization*.
- **RAMs decide the shape.** A RAM can't be bent. The core has to be a bit wider than one RAM, or a bit wider than two.

![The sizes of our floorplan](images/dims.svg)

*Fig. 1. The floorplan of `first`. The area between the RAMs is called a channel.*

> **Guess first:** the core has 518,525 square um and the RAMs take 381,425. The gates have 18,075. What's the utilization of the area that's left, and is there too much room?

<details>
<summary>Answer</summary>

18,075 / (518,525 - 381,425) = 13%. That looks like a big waste. But a part of the free area is in the narrow strips at the edges, where nobody wants to put gates. In the channel, without the 8 um next to each RAM, there are 121 · 540 = 65,000 square um, and that makes 28%. Still, we could make the block smaller. How much smaller, you find out in the exercise.

</details>

## 2. Rows and sites

Inside the core, Innovus makes *rows*. Each is 2.72 um high, exactly as high as the cells, and it consists of *sites* that are 0.46 um wide. A cell always starts at a site.

![Rows and sites](images/rows_sites.svg)

*Fig. 2. Every second row is upside down, so that two rows share one supply rail.*

This is the command:

```tcl
floorPlan -site unithd -s 540 960 16 16 16 16
```

The first two numbers are the width and the height of the core. The other four are the margins to the edge of the block, on the left, bottom, right and top. We need 16 um there for the power ring.

## 3. Look at it

Run the flow only up to the floorplan. This takes ten seconds. Then open it:

```bash
pnr.sh run size to=2
pnr.sh open size
```

![The floorplan](images/floorplan.png)

*Fig. 3. The floorplan after step 2. The fine grey pattern in the channel is made of the rows and their tap cells.*

1. Zoom in on the left edge of the channel, until you see single rows.
2. Press `k` and measure the height of a row with two clicks.
3. Find the pins of the block at the left edge. They are small triangles. Click on one and press `q` to see its name and its layer.

You can also ask Innovus with commands. Type these in the terminal at the prompt `innovus 1>`:

```tcl
dbGet top.fPlan.coreBox
llength [dbGet top.fPlan.rows]
dbGet [dbGet top.terms.name clk -p].pt
```

They print the corners of the core, the number of rows, and the place of the pin `clk`. `dbGet` reads the database of Innovus, and you will use it a lot. A path like `top.fPlan.rows` goes from one thing to the next, and `dbGet top.fPlan.?` lists everything that's there. Close Innovus with `exit`.

## 4. The pins

A block has to be connected to its neighbours, so the places of its pins aren't free in a real project. The person who is responsible for the whole chip tells you. In our case, nobody does, and we choose the middle of the left side:

```tcl
editPin -pin $pins -side Left -layer met3 -spreadType center -spacing 2.72 -fixedPin 1 -snap TRACK
```

Why there? Because the channel is there. All gates that talk to the pins are close.

The layer has to match the side. `met3` runs from left to right, so a wire on it can leave a pin on the left side without a corner. At the top or bottom we would take `met2`. `-snap TRACK` puts the pins on the tracks of the router. If you leave that out, every pin needs a small extra bend.

## Exercise 1: how small can it get?

**What to do.** Make the core lower, step by step, and find the smallest height that still gives a clean layout.

**Rules.** Change only `CORE_H`. A run is clean if the setup slack and the hold slack aren't negative and there is no DRC violation.

**Before you run it:** the RAMs need 2 · 397.5 um and 14 um at the top and at the bottom. The halo keeps 8 um next to each RAM free. At what height is there no room left for a single row in the channel?

**Run.** One run takes 4 minutes. If your lab has more than one licence, start two at once in two terminals.

```bash
pnr.sh run h890 CORE_H=890
pnr.sh run h870 CORE_H=870
pnr.sh table first h890 h870
```

**Done when** you know the smallest clean height to within 10 um, and can say what got worse on the way there.

<details>
<summary>Hint</summary>

Don't look only at clean or not clean. Watch the length of all wires, and the line `6_route_before`, which is the timing before the last repair.

</details>

<details>
<summary>Solution</summary>

At 2 · 397.5 + 2 · 14 + 2 · 8 = 839 um, there's no room left in the channel.

```
run               setup ns   hold ns density %     wire um   cells    DRC
first                0.070     0.118    77.045  53475.3600    1619      0
h890                 0.117     0.136    83.094  59695.0750    1606      0
h870                 0.030     0.150    85.084  77201.1100    1658      0
h855                -0.141     0.145    86.951 182515.0050    1943      0
h845                -0.258     0.155    88.701 305383.9800    2325     48
```

The smallest clean height is about 870 um. At 855 um, 5 paths are too slow. At 845 um, the router doesn't find a solution any more, and 48 violations stay. That run also takes 25 minutes instead of 4, because the router tries again and again.

Look at the wires: 53, 60, 77, 183, 305 mm. Long before the first error, the wires get longer, because they have to go around full places. And look at the line `6_route_before` of `h870`: it says -1.127 ns with 11 slow paths. The last repair saved this run, but it was close. For a real product you would take 890 um and sleep better.

</details>

## Exercise 2: pins in the wrong place

**What to do.** Somebody tells you that the pins must be at the bottom. Find out what this costs.

**Before you run it, guess:** how do the wires get from the bottom edge to the channel?

**Run.**

```bash
pnr.sh run pinb PIN_SIDE=Bottom
pnr.sh table first pinb
pnr.sh open pinb
```

In the window, type `selectNet done` or the name of another pin, and look at the way of the wire.

**Done when** you have the difference in wire length, and a sentence that you could send to the person who chose the pins.

<details>
<summary>Solution</summary>

```
run               setup ns   hold ns density %     wire um   cells    DRC
first                0.070     0.118    77.045  53475.3600    1619      0
pinb                 0.133     0.105    77.071  88867.5000    1658      0
```

Both are clean, but the wires get 66% longer, 89 mm instead of 53. All signals have to pass the lower RAM to get from the edge to the channel.

A sentence for the other person could be: "Pins at the bottom work, but they cost 35 mm of extra wire, and the signals need more time to reach our logic. The left side, at the height of the channel, would be much better for us. Can we have that?" With numbers you get a better answer than with "we don't like it".

</details>

## If something goes wrong

| What you see | What to do |
|---|---|
| `There is no setting ...` | Settings are written in capital letters, without spaces around `=`. |
| the run stops in step 4 with a message about density | The core is too small for the cells. That's an answer, too. |

## What to remember

- Utilization = area of the gates / area where gates can stand.
- With RAMs, the free area on paper is larger than the area that you can use.
- A block that is a bit too small doesn't fail. Its wires get longer and its timing gets worse.
- Pins belong close to the gates that use them, on a layer that runs in the right direction.

Next: [Session 6, a place for the RAMs](02_placing_the_rams.md)
