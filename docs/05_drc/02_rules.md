# Session 20: The families of design rules

After this session you can read the message of a DRC error, know which kind of problem it is, and know the usual repair.

> **Before you start:** in a new terminal, type `cd ~/WORKSPACE/backend_design` and `source scripts/setup/env.sh`. This session needs only the free tools.

SKY130 has several hundred design rules. Nobody knows them by heart, and you don't have to. Almost all of them belong to a few families, and every family has one reason and one repair.

## 1. Why are there rules?

A chip is made by projecting patterns with light and etching them. The light blurs small shapes, the layers are never exactly on top of each other, and every etching step takes a bit more or less than planned. The rules leave enough room for this. If you break one, the chip may still work, but not every time.

![Five kinds of rules](images/drc_rules.svg)

*Fig. 1. (a) Width. (b) Space. (c) Enclosure: the metal has to be larger than the via. (d) Area. (e) Space between N-wells.*

| Family | What it asks for | What happens without it | Usual repair |
|---|---|---|---|
| width | a shape is wide enough | the wire breaks | make it wider |
| space | two shapes are far enough apart | they touch | move one, or join them if it's the same net |
| enclosure | the metal reaches beyond the contact | the contact misses the metal | make the metal larger |
| extension | the gate reaches beyond the diffusion | the transistor never switches off | make the poly longer |
| area | a shape is not too small | it peels off | make it longer |
| exact size | all vias have the same size | the hole doesn't fill with metal | use the via of the library |
| latch-up | a tap is close enough | the chip can short its own supply | add a tap cell |
| density | each area has enough metal, but not too much | the surface isn't flat | metal fill (session 22) |

## 2. Break them one by one

We made a drawing with six errors, one after the other from left to right. Build and open it:

```bash
draw.sh rules labs/20_rules/rules.tcl
```

![Six small drawings](images/magic_rules.png)

*Fig. 2. The six drawings. White dots mark the errors.*

Go through them from left to right. For each one:

1. Set the box around it with the left and right mouse button. Leave some space on all sides.
2. Type `drc why` in the console.
3. Decide which family it is.
4. Say what you would change, before you look at the answers.

> **Guess first:** one of the six has two messages, because the rule has two parts. Which one?

<details>
<summary>Answers</summary>

| Drawing | Message | Family | Repair |
|---|---|---|---|
| 1 | `Metal1 width < 0.14um (met1.1)` | width | 0.14 um wide instead of 0.10 |
| 2 | `Metal1 spacing < 0.14um (met1.2)` | space | move one by 0.04 um |
| 3 | `Metal1 overlap of local interconnect contact < 0.03um (met1.4)` and `< 0.06um in one direction (met1.5)` | enclosure | metal 0.03 um larger on two sides, 0.06 um on the other two |
| 4 | `Metal1 minimum area < 0.083um^2 (met1.6)` | area | 0.42 um long instead of 0.2 |
| 5 | `poly overhang of transistor < 0.13um (poly.8)` | extension | poly 0.13 um beyond the diffusion |
| 6 | `poly spacing to Diffusion < 0.075um (poly.4)` | space, two layers | move the poly by 0.055 um |

The third one is the answer to the question. The metal may be tight on two sides if it reaches further on the other two. Many enclosure rules work like that, because a wire normally continues in one direction anyway.

There's one more. Magic checks only the quick rules while you draw. The complete check is `draw.sh check rules`, and it also reports `N-diff distance to P-tap must be < 15.0um (LU.2)`. That's the latch-up rule: we drew diffusion without any tap.

</details>

The part in brackets is the number of the rule. You can look it up in the [documentation of SKY130](https://skywater-pdk.readthedocs.io/en/main/rules/periphery.html), where every rule has a small drawing.

## 3. What a router can't know

Innovus knows the rules for metal and vias from the technology LEF. It doesn't know anything about poly, diffusion and wells, because it never sees them. Two kinds of errors follow from that:

- If two cells next to each other leave a gap in the N-well, Innovus doesn't notice.
- If there is no tap cell nearby, Innovus doesn't notice either.

That's why there is always a second check with all layers. We do it with Magic, companies do it with Calibre or Pegasus. Magic knows most of the rules, but not all of them. For a real chip, the last word has the program that the factory accepts.

## Exercise 1: repair the six drawings

**What to do.** Copy the file with the six drawings and change the numbers until the DRC has no error left.

**Rules.** Change as little as possible. Don't delete a drawing. For the latch-up message, add a tap.

**Before you write:** how long does a wire of the width 0.20 um have to be, for an area of 0.083 square um?

**File:** `work/draw/fixed.tcl`

**Run.**

```bash
cp labs/20_rules/rules.tcl work/draw/fixed.tcl
draw.sh fixed work/draw/fixed.tcl
draw.sh check fixed
```

**Done when** you see `DRC: total: 0`.

<details>
<summary>Hint</summary>

The tap is the same as in the inverter: a piece of `psubdiff` with a `psubdiffcont` and `li` above it. Put it between the drawings 5 and 6. There, it's close enough to both.

</details>

<details>
<summary>Solution</summary>

The whole file is `labs/20_rules/fixed.tcl`. These are the lines that changed:

```tcl
rect met1 0.0 0.0 0.14 2.0                    ;# 1: wider
rect met1 3.34 0.0 3.54 2.0                   ;# 2: moved to the right
rect met1 5.97 0.54 6.20 1.2                  ;# 3: 0.03 left and right, 0.06 below
rect met1 8.0 0.0 8.20 0.42                   ;# 4: 0.20 x 0.42 = 0.084
rect poly 10.4 -0.13 10.55 0.75               ;# 5: longer below
rect poly 13.675 0.0 13.855 1.0               ;# 6: 0.075 away
rect psubdiff 11.8 0.0 12.3 0.6               ;# the tap
rect psubdiffcont 11.965 0.215 12.135 0.385
rect li 11.965 0.1 12.135 0.5
```

</details>

## Exercise 2: rules that you can see

**What to do.** Look at your inverter from session 19 again. Find one place for each of these families where you kept the rule without knowing it: width, space, enclosure, extension.

**Rules.** Measure in Magic: set the box from edge to edge and type `box`. The console prints its size.

**Done when** you have four places, each with the measured number and the smallest one that is allowed.

<details>
<summary>Hint</summary>

To find a limit, make it worse. Change the drawing step by step until `drc why` shows you the number.

</details>

<details>
<summary>Solution</summary>

One possible answer:

| Family | Place | Ours | Allowed |
|---|---|---|---|
| width | poly strip | 0.15 um | 0.15 um |
| space | the wires of A and Y on `li1` | 0.36 um | 0.17 um |
| enclosure | N-well around the p diffusion, lower edge | 0.25 um | 0.18 um |
| extension | poly beyond the diffusion of the NMOS | 0.15 um | 0.13 um |

</details>

## What to remember

- Families: width, space, enclosure, extension, area, exact size, latch-up, density.
- Read the number in the message. It tells you what to change and by how much.
- Innovus checks only metal and vias. The check of all layers comes from another tool.

Next: [Session 21, DRC on the whole chip](03_drc_chip.md)
