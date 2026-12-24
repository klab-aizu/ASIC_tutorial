# Session 24: LVS on the whole chip

After this session you can run an LVS on a finished block, and you know the things outside of the layout that make it fail.

> **Before you start:** in a new terminal, type `cd ~/WORKSPACE/backend_design` and `source scripts/setup/env.sh`. You need the run `first` from session 1.

## 1. Run it

```bash
lvs.sh first
lvs.sh show first
```

```
LAYOUT                                       NETLIST
Number of devices: 1622                      Number of devices: 1622
Number of nets: 2000                         Number of nets: 2000

Circuits match uniquely.
```

The first command needs about a minute. The second one prints only the important part of the report, because the full one has more than two thousand lines.

A *device* is a cell or a RAM here, not a transistor. Netgen first compares each type of cell with the netlist from the library, down to the transistors. If a type matches, it's treated as a box from then on. That's called a *hierarchical* comparison. It saves time, and the errors are easier to read.

> **Guess first:** `pnr.sh table first` says that there are 1619 cells. Where do the other three devices come from?

<details>
<summary>Answer</summary>

Two are the RAMs, which aren't standard cells. The third is all 1318 end caps together. They are capacitors between the same two nets, so Netgen counts them as one: `decap_3 (1318->1)`.

</details>

## 2. Which netlist?

The netlist from the synthesis wouldn't match. Innovus has added buffers, exchanged gates, and built a clock tree. So it writes its own netlist at the end. There are two versions, both in `work/pnr/first/out`:

| File | For | What's in it |
|---|---|---|
| `dot4.v` | simulation, timing | the logic |
| `dot4_pg.v` | LVS | the logic, the supply pins, and the cells without logic that contain something |

`pg` stands for power and ground. The LVS needs the supply, because the layout has it. It also needs the end caps, because they contain transistors that are used as capacitors. This is the command in step 7:

```tcl
saveNetlist out/dot4_pg.v -includePowerGround -includePhysicalCell $PHYS -excludeLeafCell
```

That opens a gap. The LVS compares the layout with a netlist from Innovus. If Innovus has made a mistake in the logic, both sides have the same mistake, and the LVS says "match". So a second check compares the netlist from the synthesis with the one from Innovus. It's called *equivalence checking*, and programs like Conformal or Formality do it. They prove that two netlists calculate the same. We don't have such a program, so this check is missing in our flow. Say so when you hand over a layout.

## 3. The RAM is a black box

The RAM was made by somebody else, and its own LVS was done there. We don't look inside. Magic loads only its outline and its pins, and in the netlist it's an empty module. So our LVS checks that every pin of the RAM is connected to the right net, and nothing else.

This works only if both sides use the same names for the pins. If a RAM comes with a new version of its files, check that first.

## 4. When everything is wrong

Sometimes an LVS reports thousands of mismatches, but the layout is fine. Look at these before you search in the layout:

| What you see | Reason |
|---|---|
| all cells have a mismatch at `VPB` or `VNB` | The wells aren't connected in the netlist. See `globalNetConnect` in steps 1 and 7. |
| one type of cell is missing completely | It isn't in the list `PHYS` of step 7, or the GDS of the library wasn't merged. |
| all pins of the block are missing | The layout has no labels for the pins. |
| the RAM has no partner | Its name or its pins are different on both sides. |
| the layout has *fewer* devices | You compare with the netlist of another run. |

## Exercise 1: the wrong netlist

**What to do.** Do on purpose what happens to everybody once: compare the layout with the wrong netlist.

**Run.** First with the netlist of the run `slow` from session 1, and then with the logic netlist without a supply:

```bash
lvs.sh work/pnr/first/out/dot4.gds work/pnr/slow/out/dot4_pg.v dot4
lvs.sh count dot4
lvs.sh work/pnr/first/out/dot4.gds work/pnr/first/out/dot4.v dot4
lvs.sh count dot4
```

`lvs.sh count` compares how often each type of cell appears on both sides.

**Before you run it, guess:** both runs come from the same netlist. Are they so different?

**Done when** you can recognize both situations from the report.

<details>
<summary>Solution</summary>

**The netlist of another run.** 1310 nets and 885 devices have no partner, and `count` shows many types with a small difference. Both runs began with the same netlist, but Innovus has added different buffers and changed different gates. The report names cells that nobody touched, too, because the search for partners gets lost. When you see many small differences spread over all types, look at the file names first.

The numbers are strange as well: 12709 devices instead of 1622. Some types appear only on one side, so Netgen opens all cells of the types that don't match and counts their transistors.

**The netlist without a supply.** `count` prints only one line:

```
sky130_fd_sc_hd__decap_3	layout 1318	netlist 0
```

All end caps are missing in the netlist, and nothing else. But the report has 4252 nets without a partner. The supply pins of all cells are open there, so the netlist has 8478 nets instead of 2000. If the number of nets is several times too high, think of the supply.

</details>

## Exercise 2: who has checked what?

**What to do.** For each mistake, write down the first check that finds it (the equivalence check isn't in our flow, but a company has it): timing, connectivity, DRC, LVS, equivalence check, simulation, or none.

1. The synthesis has removed a gate by mistake.
2. Two `met2` wires of different nets touch.
3. A wire is missing.
4. The Verilog code adds where it should subtract.
5. The tap cells are missing.
6. The library file says that a NAND gate needs 0.1 ns, but in reality it needs 0.2 ns.
7. Somebody changed the output of a gate in the finished GDS file.

**Done when** you have an answer and a reason for each one.

<details>
<summary>Solution</summary>

1. The equivalence check. A simulation of the gates finds it too, if the test uses this gate. The LVS doesn't, because it compares with the netlist after the mistake.
2. The DRC of Innovus (`Short`), then the LVS.
3. The connectivity check in Innovus, then the LVS.
4. Only the simulation. All other checks compare one version of the circuit with another.
5. The DRC of Magic, with the latch-up rules.
6. None. All tools believe the library. That's why the factory measures test chips.
7. Only the DRC and LVS of the final GDS file. So these checks always run on the last version of this file, never on an earlier one.

</details>

## What to remember

- The LVS compares the layout with the netlist from Innovus, so you need the equivalence check as well.
- Thousands of mismatches usually have one reason outside of the layout.
- RAMs are black boxes. Only their connections are checked.

Next: [Session 25, five faulty chips](03_lvs_labs.md)
