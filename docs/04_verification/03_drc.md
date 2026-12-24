# Design rules

After this guide you know what the common design rules protect against, and you can run a DRC and judge whether to trust it.

DRC (design rule check) compares the shapes with the rules of the process. Innovus already checked its own wires. Here we check the GDS file, with the transistors inside the cells included.

## Why there are rules

The factory prints the shapes with light and etches them. The result is never exactly what you drew. Each rule leaves room for one kind of error:

| Rule | Example in SKY130 | If you break it |
|---|---|---|
| smallest width | met2: 0.14 µm | the wire can break |
| smallest distance | met3: 0.30 µm | two wires can touch |
| metal around a via | met2 around via2: 0.04 µm, and 0.085 µm on two sides | the via misses the wire when the layers are slightly shifted |
| smallest area | met2: 0.0676 µm² | the small piece can come off during etching |
| distance between N-wells | 1.27 µm | current can flow from one well to the other |

![The five rules as drawings](images/drc_rules.svg)

*Fig. 1. Five design rules, with lengths in micrometres: (a) width, (b) distance, (c) enclosure of a via, (d) area, (e) distance of N-wells.*

A layout that breaks a rule isn't certain to fail. But the factory promises nothing for it, and usually won't accept it.

The full list is in the [SKY130 documentation](https://skywater-pdk.readthedocs.io/en/main/rules/periphery.html). Rules have names such as `met2.1`, and the tools print these names.

## Run it

```bash
scripts/verify/run_drc.sh
```

```
DRC_TOTAL 0
```

It takes about ten seconds. The script does three things:

1. `strip_ram.py` empties the RAM in a copy of the GDS file.
2. Magic reads that copy, checks all rules and writes `work/drc/drc.rpt`.
3. `markers.py` turns the report into `drc.lyrdb`, a list of errors that KLayout can open.

## Why the RAM is left out

With the RAM included, Magic reports about 2.8 million errors. SRAM bit cells are drawn tighter than the normal rules allow, and the foundry has separate rules for them.

This means the result says nothing about the inside of the RAM. We rely on the people who made it for that. When you leave something out of a check, always write it down.

## Zero errors, or nothing checked

A DRC that reads an empty file also reports 0 errors. Before you trust a clean result, make sure that the tool can find an error in the same file. The [next guide](04_drc_lab.md) does that with five of them.

## Exercises

1. A wire on met2 is 0.14 µm wide. How long must it be at least to meet the area rule?
2. Our router placed thousands of vias without a single error. How does it know the rules?
3. Would DRC find a wire that ends 1 µm before the pin it should reach?

<details>
<summary>Answers</summary>

1. 0.0676 / 0.14 = 0.483 µm.
2. From the technology LEF file. It contains the width, spacing, area and via rules for the metal layers. It doesn't contain the rules for wells and transistors, because the router never draws those.
3. No. A wire that is too short breaks no rule about shapes. You need LVS for that.

</details>

Next: [find five DRC errors](04_drc_lab.md)
