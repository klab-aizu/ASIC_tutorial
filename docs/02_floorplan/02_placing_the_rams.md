# Session 6: A place for the RAMs

After this session you can decide where the RAMs of a block go and which way they face, and you have seen what a wrong decision costs.

> **Before you start:** in a new terminal, type `cd ~/WORKSPACE/backend_design` and `source scripts/setup/env.sh`. You need the run `first` from session 1.

Innovus can place a hundred thousand gates better than any person. With RAMs, it's different. They are large, there are only a few, and one that stands in the wrong place spoils everything around it. So people usually place them by hand.

## 1. Where are the pins?

First find out on which side the RAM has its pins. Look into its LEF:

```bash
grep -A6 "PIN dout0\[0\]" $SRAM/lef/$RAM_NAME.lef
grep -A6 "PIN addr0\[4\]" $SRAM/lef/$RAM_NAME.lef
```

The first one has a y coordinate of almost 0, so it is at the lower edge, on `met4`. The second one has an x coordinate of almost 0 and is at the left edge, on `met3`. Of the 79 signal pins that belong to port 0, 70 are at the lower edge and 9 on the left. We don't use the other port. So the lower edge has to look at the gates.

> **Guess first:** we have two RAMs, and all gates should stand in one area. How would you place the RAMs?

<details>
<summary>Answer</summary>

There are two good ways. One above the other, with the lower one upside down, so that both edges with pins look into the channel between them. Or side by side, with a free area below both.

</details>

![Three ways to place the RAMs](images/ram_ways.svg)

*Fig. 1. The black marks are the pins. (a) and (c) are reasonable. In (b) the pins look outwards, and every wire has to go around the RAM.*

## 2. The orientation

A cell can be turned and mirrored in eight ways. For RAMs we need only these:

| Name | Meaning | Pins of our RAM |
|---|---|---|
| `R0` | as it is in the LEF | at the bottom |
| `MX` | mirrored, upside down | at the top |
| `MY` | mirrored, left and right exchanged | at the bottom |
| `R180` | turned by half a turn | at the top |

Turning by 90 degrees (`R90`) is usually forbidden. In modern processes, all gates on a chip have to point in the same direction, because the light of the exposure treats the two directions differently.

This is what the flow does in step 2:

```tcl
placeInstance u_ram_w 46 564.5 R0 -fixed
placeInstance u_ram_x 46 30 MX -fixed
```

The numbers are the lower left corner. `-fixed` means that no later step may move it.

## 3. Try it with the mouse

1. Load the design after the import, where the RAMs have no place yet:

   ```bash
   pnr.sh run size to=2
   pnr.sh open size
   ```

2. In the terminal, take the upper RAM out of its place:

   ```tcl
   unplaceInst u_ram_w
   ```

   It's outside of the block now.
3. Put it back somewhere else, upside down:

   ```tcl
   placeInstance u_ram_w 46 500 MX
   ```

4. Select the RAM and look at its connections. Lines appear from the RAM to everything it's connected to. At this point only the pins of the block have a place, so there are just a few.
5. Try to put it on top of the other RAM, at `46 100`. Innovus lets you do that. Then run a check:

   ```tcl
   checkPlace
   ```

   It counts the violations and names both RAMs.
6. Close Innovus with `exit`. Nothing is saved unless you use `saveDesign`.

## Exercise: three floorplans

**What to do.** Run the complete flow with all three ways from Fig. 1 and compare them.

**Rules.** The core has to have about the same area each time. For `side` we need another shape: 1050 um wide and 540 um high.

**Before you run it, guess:** put the three in an order, from the shortest wires to the longest. By which factor do the longest and the shortest differ?

**Run.** Each run takes 4 to 5 minutes.

```bash
pnr.sh run side MACROS=side CORE_W=1050 CORE_H=540
pnr.sh run wrong MACROS=wrong
pnr.sh table first side wrong
```

Then open `wrong` and look at the wires:

```bash
pnr.sh open wrong
```

**Done when** you can say what each floorplan costs, and what `wrong` would mean for a design with a hundred RAMs.

<details>
<summary>Hint</summary>

Look at the column `cells`, too. Where do the extra ones come from? You can count the buffers by their names. Innovus calls those that it adds for long wires `FE_OFC...`.

</details>

<details>
<summary>Solution</summary>

```
run               setup ns   hold ns density %     wire um   cells    DRC
first                0.070     0.118    77.045  53475.3600    1619      0
side                 0.130     0.140    70.516  99831.6800    1728      0
wrong                0.019     0.140    77.217 163982.6700    1768      0
```

![Wires around the RAM](images/wrong_routes.png)

*Fig. 2. The run `wrong`. Bundles of green wires go around the RAMs to reach pins that look away from the gates.*

`wrong` has three times as much wire as `first`, and 149 more cells. All of them are buffers for the long wires. The timing is still fine, because Innovus repaired it, but there's almost nothing left. The run also ends with an antenna violation, which is a problem of very long wires (session 17).

`side` has almost twice as much wire as `first`, although its pins look in the right direction. The gates of one multiplier need data from both RAMs, and these are now next to each other instead of face to face. The free area is also 1050 um wide instead of 540.

All three pass the timing check. If you look only at "slack is positive", you don't see that one of them is bad. In a larger design, these extra wires would fill the channels, and then the router gives up.

</details>

## If something goes wrong

| What you see | What to do |
|---|---|
| `placeInstance` says that the instance is fixed | Use `unplaceInst` first. |
| the RAM is not where you wanted it | The coordinates are the lower left corner after turning. |

## What to remember

- Find the pins first, then turn the RAM so that they look at the gates.
- RAMs that work together stand face to face.
- Compare floorplans by wire length and number of cells, not only by slack.

Next: [Session 7, space around the RAMs](03_halo_and_taps.md)
