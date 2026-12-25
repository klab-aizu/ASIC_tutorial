# Session 23: LVS on a small cell

After this session you know what an LVS program does, and you can find the mistake in a layout with two transistors by reading its report.

> **Before you start:** in a new terminal, type `cd ~/WORKSPACE/backend_design` and `source scripts/setup/env.sh`. This session needs only the free tools. You need the inverter from [session 19](../05_drc/01_draw_a_cell.md).

DRC asks whether the layout can be made. *LVS* (layout versus schematic) asks whether it's the right circuit. A layout can follow all rules and still do something completely different.

## 1. How it works

![The steps of LVS](images/lvs_flow.svg)

*Fig. 1. One program finds the circuit in the drawing, the other one compares it with the netlist.*

**Step 1, the extraction.** Magic looks for places where poly crosses diffusion. Each one is a transistor. Shapes that touch each other belong to the same net. The result is a circuit as a text file.

**Step 2, the comparison.** Netgen has two circuits now, one from the layout and one from the netlist. The names are different, because the layout has almost none. So it compares the structure:

![Two circuits with different names](images/graph_match.svg)

*Fig. 2. The names don't match, but the connections do. This is the same circuit.*

It puts all nets into groups: "connected to two PMOS and one NMOS", and so on. Then it makes the groups finer with the information about the neighbours, until each net has exactly one partner, or until some have none.

## 2. A clean one

Build the inverter if you don't have it, and look at the circuit that Magic finds in it:

```bash
NOWINDOW=1 draw.sh inverter labs/19_draw/inverter.tcl
draw.sh check inverter labs/19_draw/inverter.spice
grep -A4 "subckt" work/lvs/inverter/layout.spice
```

There are two lines that begin with `X`, one for each transistor. After the name come the four connections: drain, gate, source, and the bulk below the transistor. Then the type and the size:

```
X0 Y A VGND VGND sky130_fd_pr__nfet_01v8 ... w=0.65 l=0.15
X1 Y A VPWR VPWR sky130_fd_pr__pfet_01v8 ... w=1 l=0.15
```

(Your lines have a few more numbers, and drain and source can be exchanged. That's allowed, because a transistor is symmetrical.)

## 3. Five faulty inverters

Now the real work. We made five inverters, and each of them has one mistake. Four of them have a perfectly clean DRC. Build and check the first one:

```bash
NOWINDOW=1 draw.sh inv1 labs/23_lvs_small/inv1.tcl
draw.sh check inv1 labs/19_draw/inverter.spice
```

Then go on with this routine:

1. Read the DRC and the last line of the LVS.
2. Look at the circuit that was found, and compare it with the lines in section 2: `grep "^X" work/lvs/inv1/layout.spice`
3. Say what's wrong, before you look at the layout.
4. Open the layout and find the place: `draw.sh inv1`

Do this for `inv1` to `inv5`.

> **Guess first:** which mistakes in an inverter can you think of that don't break a design rule? Try to name three.

<details>
<summary>Answer: inv1</summary>

`DRC: 1 x All nwells must contain metal-connected N+ taps (nwell.4)`, together with two messages about a tap that's too far away, and `Netlists do not match`.

The tap of the N-well is missing. In the circuit, the last connection of the PMOS isn't `VPWR` but a net of its own, `w_0_510#`. Magic makes up such names for nets without a label. The well has no connection to the supply. This is the only one of the five that the DRC also notices.

</details>

<details>
<summary>Answer: inv2</summary>

The DRC is clean. `Top level cell failed pin matching`.

The two supply pins are exchanged. The circuit inside is a perfect inverter, but the pin called `VPWR` is connected to the NMOS. On a chip, this cell would short the supply. The names of the pins are part of the circuit.

</details>

<details>
<summary>Answer: inv3</summary>

The DRC is clean. `The following cells had property errors`.

The connections are right, but one transistor has the wrong size: the NMOS has W = 0.42 um instead of 0.65. In the report `work/lvs/inv3/lvs.rpt` there's the line `w circuit1: 0.42   circuit2: 0.65   (delta=43%, cutoff=1%)`. This inverter works, but its falling edge is slower than everybody thinks. The timing calculation would be wrong.

</details>

<details>
<summary>Answer: inv4</summary>

The DRC is clean. `Netlists do not match`.

The wire of the output has a gap. The drain of the PMOS and the drain of the NMOS are on different nets, so the circuit has one net more than the netlist, `a_190_560#`. An open always adds a net.

</details>

<details>
<summary>Answer: inv5</summary>

The DRC is clean. `Top level cell failed pin matching`.

A and Y are connected by a piece of `li`. In the circuit, both transistors have Y as gate and as drain, and A is gone. A short always removes a net.

</details>

## 4. The pattern

![Four kinds of mistakes](images/lvs_mismatch.svg)

*Fig. 3. The four kinds of mistakes. The number of nets already tells you which kind it is.*

| Nets in the layout | Devices in the layout | Kind |
|---|---|---|
| more | the same | open |
| fewer | the same | short |
| the same | the same | two nets are exchanged, or a pin has the wrong name |
| | different | a cell is missing, or there's one too many, or it has the wrong type |

Remember this table. On a chip with a million gates, it's the first thing you look at.

## Exercise: make one yourself

**What to do.** Make a faulty NAND gate for another person. It must have a clean DRC and a failing LVS, and the mistake should be none of the five from above.

**Rules.** Change at most two lines of `labs/19_draw/nand2.tcl`.

**Before you write:** a NAND gate has something that an inverter doesn't have: two inputs, and transistors in series.

**File:** `work/draw/nand_bad.tcl`

**Run.**

```bash
cp labs/19_draw/nand2.tcl work/draw/nand_bad.tcl
NOWINDOW=1 draw.sh nand_bad work/draw/nand_bad.tcl
draw.sh check nand_bad labs/19_draw/nand2.spice
```

**Done when** the DRC is 0, the LVS fails, and the other person has found it.

<details>
<summary>Solution</summary>

A few ideas:

- Exchange the labels A and B. In logic, the two inputs of a NAND gate are equal. But the LVS says `Top level cell failed pin matching`, because in the layout they aren't: one of the two NMOS is next to `VGND`, the other one next to Y.
- Make the wire from the right end of the PMOS to `VPWR` too short: `rect li 1.75 2.97 1.92 3.63`. (If you leave it out completely, the contacts have no metal, and the DRC complains.) The PMOS of input B isn't connected to the supply any more. As long as A is 0, nobody notices. With A = 1 and B = 0, nothing pulls the output up.

</details>

## What to remember

- Extraction finds transistors and nets, comparison looks at the structure, not at the names.
- One net more: open. One net less: short.
- A clean DRC says nothing about the function.

Next: [Session 24, LVS on the whole chip](02_lvs_chip.md)
