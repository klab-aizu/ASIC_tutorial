# Session 18: Small changes at the end

After this session you can change a finished layout without starting again from the beginning.

> **Before you start:** in a new terminal, type `cd ~/WORKSPACE/backend_design` and `source scripts/setup/env.sh`. You need the run `first` from session 1.

It's the last week of a project. The layout is finished and all checks are clean. Then somebody finds a path that is 30 ps too slow, or a bug in the logic. If you run the whole flow again, everything moves, and all checks begin again. So you change only a few cells. This is called an *ECO* (engineering change order).

![The steps of an ECO](images/eco.svg)

*Fig. 1. Only the changed cells get a new place, and only the open wires are routed again.*

## 1. The obvious repair

In session 11 we found a slow gate on the slowest path, the OR gate `g4798`. After the routing it needs 1.43 ns. Let's replace it by a stronger one. Look at the path once more, and write down the slack and the delay of this gate:

```bash
pnr.sh path first
```

Open the layout as it was after the routing:

```bash
pnr.sh open first 6
```

Select the gate, look at its surroundings, and find out what it is:

```tcl
deselectAll
selectInst g4798
zoomSelected
zoomOut
dbGet [dbGet top.insts.name g4798 -p].cell.name
```

> **Guess first:** by how much will the slack improve if you use `or4_2`, which is twice as strong?

Now change it. Type the commands one after the other and read what each one prints:

```tcl
setEcoMode -batchMode false -updateTiming false -refinePlace false
ecoChangeCell -inst g4798 -cell sky130_fd_sc_hd__or4_2
refinePlace -eco true
ecoRoute
```

`ecoChangeCell` exchanges the cell and connects the new one in the same way. `refinePlace -eco true` moves cells that overlap now, as few as possible. `ecoRoute` routes the nets that are open.

An ECO is small, but you have to check the same things as always:

```tcl
verify_drc
verifyConnectivity -type regular
timeDesign -postRoute -outDir eco -prefix eco
report_timing -through [get_pins g4798/X]
```

The slack is in the line `WNS`, column `all`. (We check only the regular nets here, because the fillers aren't there yet and the supply isn't complete before step 7.)

## 2. What happened?

The setup slack was 0.070 ns. Now it's **-0.377 ns**. The stronger gate made the path 0.45 ns slower: `or4_1` needs 1.43 ns here, and `or4_2` needs 1.87 ns.

> **Guess first:** how can a stronger gate be slower? Think of what's inside an OR gate.

<details>
<summary>Answer</summary>

CMOS can't make an OR directly. An `or4` is a NOR gate with four inputs, followed by an inverter. The NOR part has four PMOS in series, and this is the slow part. `or4_2` has a larger inverter at the end, but the same small NOR in front of it. This NOR has to drive a larger inverter now, so it gets even slower. A large inverter would help with a large load. But the load of this gate is small, a single input.

</details>

![Four ways to make a path faster](../03_place_and_clock/images/ways_to_fix.svg)

*Fig. 2. The four repairs from session 11. The first one didn't work, so look at the last one.*

What does help is another way to calculate the same thing. An OR of four signals is a NAND of two NORs:

    a + b + c + d = not( not(a + b) and not(c + d) )

Two `nor2` and one `nand2` have at most two transistors in series. Undo the change and build this. The complete script is in `labs/18_eco/or4.tcl`, so read it first and then run it on a fresh copy:

```bash
pnr.sh open first 6
```

```tcl
source ../../../labs/18_eco/or4.tcl
```

The new path through the same place:

```
eco_nor_ab    nor2_1     0.135
eco_nand      nand2_1    0.138
```

0.27 ns instead of 1.43 ns. The setup slack of the block goes from 0.070 to 0.141 ns. It doesn't grow by 1.2 ns, because now another path is the slowest one. The hold slack stays at 0.118 ns, and the DRC and the connectivity are clean.

| Version | Delay at this place | Setup slack |
|---|---|---|
| `or4_1`, the original | 1.429 ns | 0.070 ns |
| `or4_2` | 1.867 ns | -0.377 ns |
| `or4_4` | 1.457 ns | 0.049 ns |
| two `nor2_1` and a `nand2_1` | 0.273 ns | 0.141 ns |

Remember the lesson, not the numbers: never assume that a repair has worked. Measure it.

## 3. Changes in the logic

The same commands work for a bug in the circuit. These are the basic ones:

| Command | What it does |
|---|---|
| `addInst -cell CELL -inst NAME` | add a cell |
| `detachTerm INST PIN` | disconnect a pin |
| `attachTerm INST PIN NET` | connect a pin to a net |
| `ecoPlace` | find places for cells that don't have one |

On a real chip there's one more trick. Before production, people spread some unused gates over the block, the *spare cells*. If a bug is found when the transistors are already made, you can connect the spare cells with new wires. Then only the masks for the metal layers have to be made again, and this saves a lot of money.

## Exercise: an inverter too many

**What to do.** The team that uses your block wants the output `done` with the opposite value: 0 instead of 1. Change the finished layout.

**Rules.** Start from step 6 of `first`. Don't change the Verilog code of the design. At the end, the DRC and the connectivity check must be clean.

**Before you write:** draw the end of the net `done` before and after. The port has to keep its name. Which net does the inverter drive?

**File:** `work/eco_done.tcl`. Put your commands into it and run them in Innovus with `source ../../eco_done.tcl`.

**Run.**

```bash
pnr.sh open first 6
```

**Done when** both checks are clean and the saved netlist has an inverter in front of `done`.

<details>
<summary>Hint</summary>

The gate that drives `done` now needs a new net. First find it:

```tcl
dbGet [dbGet top.nets.name done -p].instTerms.name
```

</details>

<details>
<summary>Solution</summary>

The output is driven directly by the flip-flop `done_reg`. It gets a new net, `done_n`, and the inverter drives the old net `done`, which is connected to the port:

```tcl
setEcoMode -batchMode false -updateTiming false -refinePlace false
addNet done_n
detachTerm done_reg Q
attachTerm done_reg Q done_n
addInst -cell sky130_fd_sc_hd__inv_2 -inst eco_inv -loc [lindex [dbGet [dbGet top.insts.name done_reg -p].pt] 0]
attachTerm eco_inv A done_n
attachTerm eco_inv Y done
globalNetConnect VPWR -type pgpin -pin VPWR -inst *
globalNetConnect VGND -type pgpin -pin VGND -inst *
refinePlace -eco true
ecoRoute
verify_drc
verifyConnectivity -type regular
timeDesign -postRoute -outDir eco -prefix done
saveNetlist eco_done.v
```

Both checks are clean, and the setup slack is still 0.070 ns. In `eco_done.v` you find

```
sky130_fd_sc_hd__inv_2 eco_inv (.A(done_n), .Y(done));
```

(with the supply pins and line breaks in between). Now tell the people who own the Verilog code. If they don't make the same change there, the next version of the chip has the old behaviour again.

</details>

## What to remember

- Change, place, route, and check everything again.
- `refinePlace -eco true` and `ecoRoute` touch as little as possible.
- Spare cells make a repair possible when the transistors are already made.

Next: [Session 19, draw an inverter by hand](../05_drc/01_draw_a_cell.md)
