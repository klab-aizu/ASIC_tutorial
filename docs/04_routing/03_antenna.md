# Session 17: Antennas

After this session you know how a long wire can destroy a transistor before the chip is finished, and you know the two repairs.

> **Before you start:** in a new terminal, type `cd ~/WORKSPACE/backend_design` and `source scripts/setup/env.sh`. You need the run `first` from session 1.

## 1. The problem

The factory builds the layers from the bottom to the top. When `met2` is etched, `met3` doesn't exist yet. The etching works with a plasma, a gas full of electric charge, and each piece of metal collects some of it, like an antenna.

![An antenna and two repairs](images/antenna.svg)

*Fig. 1. (a) The charge on a long wire can only go through the gate. (b) A bridge on a higher layer: while `met2` is made, the long part isn't connected to the gate. (c) A diode leads the charge into the silicon.*

If the wire is connected only to the gate of a transistor, the charge has no other way than through the thin oxide below the gate. Too much charge makes a hole in it. The transistor is dead before the chip leaves the factory.

If the wire is also connected to the output of a gate, there's no problem, because the drain of a transistor is a diode and lets the charge flow away. But during production, the connection to the output may not exist yet, if it goes over a higher layer.

So the rule compares two areas: the metal that collects charge, and the gate that has to stand it. For `met1` to `met4` of SKY130, the side walls of the wire may have at most 400 times the area of the gate, if there's no diode.

> **Guess first:** a net goes from an output to an input far away. Its wire is 1 mm long, but it's on `met5` except for two short ends. Is that an antenna problem?

<details>
<summary>Answer</summary>

No. When the long part on `met5` is made, everything below exists already, so the wire is connected to the output of the driver. The charge flows away there. Only long wires on lower layers are dangerous, if the way to the driver goes up to a higher layer first.

</details>

## 2. The router repairs it

Look at the log of the first routing:

```bash
grep -E "process antenna violations" work/pnr/first/run.out | head -3
```

There were 40 antenna violations in the first round. The router removed them with bridges, and that costs nothing except a few vias. Two were left at the end, and it repaired them with diodes:

```bash
grep DIODE work/pnr/first/out/dot4.v
```

```
sky130_fd_sc_hd__diode_2 DIODE_2 (.DIODE(wr_data[5]));
sky130_fd_sc_hd__diode_2 DIODE_1 (.DIODE(wr_data[3]));
```

A `diode_2` is a cell with one pin and no function. Both are at input pins of the block, `wr_data[5]` and `wr_data[3]`. A pin of the block has no driver inside, so the tool can't know what's on the other side.

The commands in step 6 are:

```tcl
setNanoRouteMode -routeAntennaCellName sky130_fd_sc_hd__diode_2 -routeInsertAntennaDiode true
```

and the check in step 7 is `verifyProcessAntenna`. Its report is `rpt/antenna.rpt`.

## 3. A violation that stayed

In session 6 you made a run with the RAMs upside down, `wrong`. Its last line said that there's one antenna violation. (If you don't have it: `pnr.sh run wrong MACROS=wrong`.)

```bash
cat work/pnr/wrong/rpt/antenna.rpt
```

```
FE_OFN249_dx_27 (2)
  qx_reg[27]  (sky130_fd_sc_hd__dfxtp_2) D
[1]      met2:  Area: 80.9448  S.Area:404.4880  G.Area:  0.1260  D.Area:  0.7952
                Fact:  1.0000     PAR:3.2102e+03   Ratio:2.9181e+03       (S.Area)
```

Read it from left to right: the net, and the input at its end. On `met2`, the side walls of the wire have 404 square um (`S.Area`). The gate at the end has 0.126 (`G.Area`). That's a ratio of 3210 (`PAR`), and allowed are 2918 (`Ratio`). The limit is much higher than 400 because there's a diode on the net already (`D.Area`). One diode wasn't enough.

Here a wire of more than 500 um on one layer is the reason. The real repair is in the floorplan: with the RAMs in the right position, there's no such wire.

## Exercise 1: without any repair

**What to do.** Switch off all antenna repairs and count.

**Before you run it, guess:** more or less than the 40 that the log mentioned?

**Run.**

```bash
pnr.sh run noant from=first:5 ANTENNA=no
tail -4 work/pnr/noant/rpt/antenna.rpt
pnr.sh table first noant
```

**Done when** you know how many there are and on which layers. The layers are in the lines that begin with `[1]`:

```bash
grep -oE "^\[1\] +[a-z0-9]+" work/pnr/noant/rpt/antenna.rpt | sort | uniq -c
```

<details>
<summary>Solution</summary>

There are 21 violations: 2 on `met2`, 7 on `met3`, 10 on `met4` and 2 on `met5`. The number in the log was 40, because at that moment the router was still working, and some wires changed later.

The rest of the table is almost the same, 2 cells and 74 um of wire. So the repairs of the router cost next to nothing.

Most of the violations are on the upper layers. That fits our picture: the nets that climb up to `met3` and `met4` are the long ones, from the pins of the block and from the RAMs.

</details>

## Exercise 2: repair it by hand

**What to do.** Take the run `wrong` and repair its last antenna violation by hand.

**Rules.** Use a second diode next to the input that the report names.

**Before you write:** which commands do you need? You have to add a cell, connect it, find a place for it, and route it. Two of these come from the next session, so you can also come back later.

**Run.** Open the run at the end of step 6, before the fillers are there:

```bash
pnr.sh open wrong 6
```

**Done when** `verifyProcessAntenna` reports no violation, and your own diode is still in the layout.

<details>
<summary>Hint</summary>

`addInst` makes a cell and `attachTerm` connects a pin to a net. `ecoPlace` finds a free place nearby, `ecoRoute` makes the wires. The router can add diodes too. If it does, you don't know who made the repair, so switch that off.

</details>

<details>
<summary>Solution</summary>

Look at the report first: it names the net `FE_OFN249_dx_27` and the flip-flop `qx_reg[27]`. (After step 6, the report may show two violations. The last `ecoRoute` in step 7 removes one of them on its own.)

```tcl
setNanoRouteMode -routeInsertAntennaDiode false
setEcoMode -batchMode false -updateTiming false -refinePlace false
set p [lindex [dbGet [dbGet top.insts.name {qx_reg[27]} -p].pt] 0]
addInst -cell sky130_fd_sc_hd__diode_2 -inst MY_DIODE -loc $p
attachTerm MY_DIODE DIODE FE_OFN249_dx_27
ecoPlace
dbSet [dbGet top.insts.name MY_DIODE -p].pStatus fixed
ecoRoute
verifyProcessAntenna
```

`p` is the place of the flip-flop, and `ecoPlace` finds a free place next to it. In our run, the diode went to (353.28, 456.62), directly beside the flip-flop at (354.20, 456.62). After that: `Verification Complete: 0 Violations`.

Two lines are easy to forget. Without the first one, the router adds a diode of its own, and the violation is gone whatever you do. Without `fixed`, `ecoRoute` removes your diode.

</details>

## What to remember

- A long wire on a low layer that is connected only to a gate can destroy it during production.
- Bridges cost vias, diodes cost area and capacitance.
- Many antenna violations point to long wires, and long wires point to the floorplan.

Next: [Session 18, small changes at the end](04_eco.md)
