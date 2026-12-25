# Session 8: The power grid

After this session you can build the wires that bring the supply voltage to every gate, and you have found and repaired a real error between a supply wire and a RAM.

> **Before you start:** in a new terminal, type `cd ~/WORKSPACE/backend_design` and `source scripts/setup/env.sh`. You need the run `first` from session 1.

Every gate needs `VPWR` and `VGND`. The current of the whole block flows through these two nets, so their wires are wide and there are many of them. They are made before all other wires, because they take the best places.

## 1. The parts of a grid

![The parts of a power grid](images/grid.svg)

*Fig. 1. A ring around the core, stripes in both directions, and thin rails in each row.*

From the outside to the inside:

1. The *ring* goes around the core. It distributes the current to all sides.
2. *Stripes* cross the core, vertical ones on `met4` and horizontal ones on `met5`. These are the two top layers, and they have the lowest resistance (look at your table from session 2).
3. *Rails* run on `met1` along every row. The gates touch them directly.
4. *Vias* connect the layers wherever two wires of the same net cross.

The commands are in `scripts/flow/3_power.tcl`:

```tcl
addRing -nets {VPWR VGND} -type core_rings -follow core \
  -layer {top met5 bottom met5 left met4 right met4} -width 3 -spacing 2 -offset 3
addStripe -nets {VPWR VGND} -layer met4 -direction vertical -width 1.6 -spacing 1.6 -set_to_set_distance 40 -start_offset 10
addStripe -nets {VPWR VGND} -layer met5 -direction horizontal -width 1.6 -spacing 3.4 -set_to_set_distance 40 -start_offset 10
sroute -nets {VPWR VGND} -connect {corePin blockPin} -blockPin useLef ...
```

`sroute` (special route) makes the rails and connects the RAMs. `-set_to_set_distance 40` means that there's a new pair of stripes every 40 um.

> **Guess first:** why is the space between two stripes on `met5` 3.4 um, but only 1.6 um on `met4`?

<details>
<summary>Answer</summary>

The rules of `met5` are much larger. Its smallest width and its smallest space are both 1.6 um, and its pitch is 3.4 um. The lower layers are finer.

</details>

## 2. Look at it

```bash
pnr.sh run power to=3
pnr.sh open power
```

![The power grid](images/power.png)

*Fig. 2. The grid after step 3.*

1. Zoom in on the corner of the ring at the lower left, until you see the vias as small squares.
2. In the terminal, hide everything except the supply wires on `met1`:

   ```tcl
   foreach l {li1 met2 met3 met4 met5} { setLayerPreference $l -isVisible 0 }
   ```

   Now you see only the rails. They stop at the RAMs.
3. Show the layers again:

   ```tcl
   foreach l {li1 met2 met3 met4 met5} { setLayerPreference $l -isVisible 1 }
   ```

4. Zoom in on a place in the channel where a stripe on `met4` crosses a rail. Click on the via in the middle and press `q`. It's not one via, it's a stack that goes from `met4` down to `met1`.

![From a stripe down to a rail](images/power_zoom.png)

*Fig. 3. Part of the channel below the upper RAM. The `met5` stripes meet the `met4` stripes at the orange vias, and the `met4` stripes go down to the `met1` rails.*

## 3. Is everything connected?

A grid that looks complete can have an end that hangs in the air. The last line of step 3 checks this:

```bash
tail -5 work/pnr/power/rpt/power_connect.rpt
```

It should say that no problems were found. An open end isn't an error in itself, but a RAM without a supply is. Run this check before you place a single gate. Later, the wires are in the way of a repair.

## 4. Break it: a stripe on the RAM pins

Our script has a line that we haven't explained yet:

```tcl
createRouteBlk -box $x1 $y1 $x2 $y2 -layer met4 -pgnetonly -name keep_pins
```

Let's see what happens without it. The setting `KEEP_PINS=no` switches it off:

```bash
pnr.sh run pins from=first:2 KEEP_PINS=no
```

Look at the last line of the output:

```
  DRC:   Total Violations : 6 Viols.   antenna: No Violations Found
```

Now find out why. Open the run and go to the errors:

```bash
pnr.sh open pins
```

1. Choose `Tools > Violation Browser` in the menu.
2. Click on the first line. The window jumps to the place.
3. Zoom out a little, so that you see the edge of the RAM.

![A stripe across a RAM pin](images/pins_error.png)

*Fig. 4. The stripe and the wire to the RAM pin are on the same layer, and they touch.*

> **Guess first:** what lies on top of what? Which of the two can't move?

<details>
<summary>Answer</summary>

A stripe on `met4` ends right at the edge of the RAM, and exactly there is a signal pin of the RAM, also on `met4`. The wire to this pin has to cross the end of the stripe. The browser calls it a `Metal Short` between the nets `LTIE_HINET` and `VPWR`. The first one is a pin that is always 1, so here the short would even be harmless. That was luck. With the next pin it would be a data bit. The RAM can't move and its pins can't either. The stripe has to give way.

</details>

![A stripe and the pins of a RAM](images/stripe_pin.svg)

*Fig. 5. (a) Without the blockage, a stripe can meet a pin. (b) With it, all supply stripes on `met4` end 5 um before the RAM.*

`addStripe` stops at a RAM, but it takes the outline of the RAM as the end. The pins are exactly on the outline. Our line forbids all supply wires (`-pgnetonly`) on `met4` in the last 5 um in front of the pins. The signals may still use the area. After the stripes are done, the blockage is removed.

Why did the router leave these errors in the layout? It moved its own wires as far as it could. But it's not allowed to touch supply wires, so it had no way out. When a DRC error doesn't go away by itself, look at the things that the router can't change: supply wires, pins and blockages.

## Exercise: another repair

**What to do.** Repair the run `pins` in another way: keep `KEEP_PINS=no`, and move the stripes so that they don't meet a pin.

**Rules.** Change only `-start_offset` of the `met4` stripes. Judge the result with the DRC of Innovus.

**Before you write:** the pins of the RAM aren't at regular distances. How can you find out which x coordinates are free?

**File:** `scripts/flow/3_power.tcl`. Restore it afterwards with `git checkout scripts/flow/3_power.tcl`.

**Run.** You can find a good offset without running the whole flow. Print the pins in Innovus, in the run `power`:

```tcl
foreach p [dbGet [dbGet top.insts.name u_ram_w -p].instTerms] { puts "[dbGet $p.name] [dbGet $p.pt]" }
```

**Done when** you have either a number that works, or a reason why there is none.

<details>
<summary>Hint</summary>

A pair of stripes is 1.6 + 1.6 + 1.6 = 4.8 um wide, and there is one every 40 um. How many pairs cross the RAM? How large are the gaps between the pins?

</details>

<details>
<summary>Solution</summary>

With a stripe every 40 um, there's no such number.

The RAM `u_ram_w` has 74 signal pins on `met4` at its lower edge, between x = 75 and x = 462 um in our block. There are two large gaps, one of 48 um on the left and one of 80 um on the right. Between them, from x = 124 to 380 um, the largest gap is 7.5 um, and most are only 1 to 6 um wide. A pair of stripes needs 4.8 um plus the space on both sides, about 5.8 um. So there a pair fits only into a few gaps, and ten pairs cross the RAM, all in the same rhythm. We tried all offsets from 0 to 40 um in steps of 0.1 um with a small script: even the best one meets 6 pins.

With fewer stripes it's possible. At a distance of 100 um, an offset of 49.2 um meets no pin. We checked it with a complete run, and the DRC was 0. But this number is only right for this RAM at this place. When somebody moves the RAM by 1 um, it's wrong again. The blockage always works. That's why it's the better repair.

</details>

## If something goes wrong

| What you see | What to do |
|---|---|
| the check reports `dangling wire` | An end of a wire leads nowhere. `editTrim -nets {VPWR VGND}` cuts such ends off. |
| the RAM has no connection to the grid | Check `globalNetConnect` in step 1. The names of the pins have to match. |

## What to remember

- Ring, stripes, rails, vias. Wide wires on the top layers, thin ones at the gates.
- Check the connections of the grid before you place gates.
- The router can't repair what it isn't allowed to move.

Next: [Session 9, the voltage drop](05_voltage_drop.md)
