# Session 26: Your own block

After this session you have planned and made a layout for a netlist that nobody has prepared for you.

> **Before you start:** in a new terminal, type `cd ~/WORKSPACE/backend_design` and `source scripts/setup/env.sh`. You should have done sessions 1 to 18.

## 1. The task

The last three sessions are a project. You get the netlist of a complete chip, the *digit reader*. It takes the pixels of a small picture one after the other and says which digit it shows. If you did the RTL course, you built it yourself in the last chapter. You turn it into a layout, and you decide everything.

| | |
|---|---|
| Netlist | `design/reader/reader.v` |
| Constraints | `design/reader/reader.sdc`, clock period 10 ns |
| RAMs | none |
| Pins | `clk`, `rst_n`, `in_valid`, `pixel[7:0]`, `in_ready`, `out_valid`, `result[3:0]`, and two for the supply |

The team that will use the block gives you these requirements:

1. All timing checks are clean at 100 MHz, in all corners.
2. DRC 0, LVS clean, no antenna violation.
3. The voltage drop is less than 20 mV.
4. The core isn't larger than 250 by 250 um. Smaller is better.
5. A short report, one page, so that somebody else can repeat what you did.

Today you plan the block and make a first layout. In the next session you repair it until all checks are clean.

## 2. Look before you run

Read the constraints first:

```bash
cat design/reader/reader.sdc
```

> **Guess first:** compare them with `design/dot4/dot4.sdc`. Two things are different. Which one makes your work harder, and which one takes work away?

<details>
<summary>Answer</summary>

The uncertainty for setup is 0.5 ns instead of 0.25 ns. So you have a quarter of a ns less for each path. The line `set_false_path` takes work away: the reset may come at any time, and nobody has to check these paths.

</details>

Now import the netlist. Nothing else happens in step 1, so it takes only a few seconds:

```bash
pnr.sh run plan design=reader to=1
```

The setup slack without wires is 0.270 ns. Write this number down. It's all that you have for the wires: 0.270 ns, unless Innovus finds faster gates.

## 3. Choose a size

How large does the core have to be? First find out how much area the cells need:

```bash
pnr.sh open plan
```

In the window, type:

```tcl
set a 0; foreach x [dbGet top.insts.area] { set a [expr {$a + $x}] }; puts $a
exit
```

We got 25,128 square um for 2647 cells. Innovus will add some buffers later, so count with 5 to 10% more.

> **Guess first:** which density would you choose, if the block has no RAM and the wires are the main problem?

<details>
<summary>Answer</summary>

50 to 70% is a common start. Below that you waste area, above that the placement and the router have little freedom, and buffers and hold cells need some space, too. Our `dot4` had 77%, but that number contains the RAMs. The gates themselves used less than a fifth of the free area.

</details>

Write your choice down, together with these decisions:

- the size, `CORE_W` and `CORE_H`. Heights that are a multiple of 2.72 um fit the rows.
- the side of the pins, `PIN_SIDE`
- the distance of the supply stripes, `STRIPE_M4` and `STRIPE_M5`

## 4. The first run

The normal size for this block in `scripts/flow/settings.tcl` is 220 by 220 um. Use it for the first run, even if you've chosen something else, so that you can compare your numbers with ours:

```bash
pnr.sh run r10 design=reader
```

```
r10:
  1_import        setup slack   0.270 ns (0 paths too slow)   hold slack       - ns (-)
  4_place         setup slack   0.007 ns (0 paths too slow)   hold slack       - ns (-)
  5_clock         setup slack   0.067 ns (0 paths too slow)   hold slack   0.109 ns (0)
  6_route_before  setup slack  -2.047 ns (8 paths too slow)   hold slack   0.112 ns (0)
  7_finish        setup slack  -0.059 ns (4 paths too slow)   hold slack   0.112 ns (0)
  DRC: No DRC violations were found   antenna: No Violations Found
```

For the first time in this course, a run ends with a setup violation. Four paths are too slow.

## 5. Look at the layout

```bash
pnr.sh open r10
```

![The digit reader](images/reader.png)

*Fig. 1. The first layout of the digit reader. There are no RAMs, so the rows and the grid are regular.*

Go through the block like an examiner. Try to answer these questions with the commands of the earlier sessions:

1. Is any part crowded? (`reportCongestion -overflow -hotSpot`, with step 4)
2. Where are the clock gates? This design switches off the clock for registers that don't change. Type `selectInst *RC_CGIC_INST*`.
3. Where does the slowest path go through the block?

## Exercise: read the violation

**What to do.** Find out why the four paths are too slow. Don't repair anything yet.

```bash
pnr.sh path r10
```

Answer these questions:

1. Which part of the 10 ns goes to the clock, and what does the skew do for this path?
2. Which gates are the slowest ones? Is it the gate itself or its load?
3. Where did the time go between the steps 5 and 6? The slack was 0.067 ns before the routing and -2.047 ns after it.

**Done when** you have a list of at least three things that could help.

<details>
<summary>Hint</summary>

For question 2, look at the simple gates. An inverter normally needs 0.05 to 0.2 ns here. In Innovus, this line counts the pins on a net, one driver and all receivers: `llength [dbGet [dbGet top.nets.name NET -p].instTerms]`.

</details>

<details>
<summary>Solution</summary>

1. The clock arrives at the first flip-flop after 1.041 ns, and at the last one after 0.864 ns. Each path goes through a buffer and a clock gate. The skew takes 0.18 ns from this path, three times as much as is missing at the end.
2. `inv_2` with 0.956 ns, `and2b_4` with 1.503 ns, another `inv_2` with 0.840 ns, and `nor2_1` with 1.015 ns. An inverter isn't slow. These gates have a large load: many receivers, and long wires to them. The start of the path is a register that a large part of the chip depends on.
3. Before the routing, Innovus estimates the wires. Here the estimate was too short for a few nets with many receivers. After the routing it knew the real wires, and 8 paths were too slow. The repair in step 6 got back almost 2 ns, but not everything.

What could help:

- another size of the core, so that the wires become shorter or the router has more room
- less skew, or useful skew, because 0.18 ns are lost there
- more effort for the placement of the crowded parts
- a second round of `optDesign -postRoute`, because the first one came so close
- a change in the RTL code, if nothing else works

</details>

## What to remember

- Read the constraints before the first run.
- Choose the size from the area of the cells and a density.
- An inverter with 1 ns has a load problem.
- The slack before the routing is an estimate.

Next: [Session 27, until it's clean](02_until_clean.md)
