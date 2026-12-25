# Session 11: Reading and improving the timing

After this session you can read a timing report line by line, find the weak gate in a slow path, and explain what Innovus did about it.

> **Before you start:** in a new terminal, type `cd ~/WORKSPACE/backend_design` and `source scripts/setup/env.sh`. You need the run `first` from session 1.

If you remember one report from this course, it should be this one.

## 1. The slowest path

Innovus writes the slowest paths into a file after each step. They're very wide, so we have a short form. Show the slowest path after placement:

```bash
pnr.sh path first 4
```

```
Path 1: MET Setup Check with Pin s_reg[16]/CLK
  Endpoint:   s_reg[16]/D (v) checked with  leading edge of 'clk'
  Beginpoint: p0_reg[3]/Q (v) triggered by  leading edge of 'clk'
  Analysis View: setup_cold
  Other End Arrival Time          0.000
  - Setup                         0.414
  + Phase Shift                  10.000
  - Uncertainty                   0.250
  = Required Time                 9.336
  - Arrival Time                  9.335
  = Slack Time                    0.001
```

Read it like this. The path begins at the flip-flop `p0_reg[3]` and ends at `s_reg[16]`. `MET` means that it's fast enough. The view is the cold corner. `(v)` means a falling edge, and `(^)` a rising one.

Then comes the calculation. The next clock edge comes after 10 ns (`Phase Shift`). The data has to be there 0.414 ns earlier, because the flip-flop needs this setup time. Another 0.25 ns are our safety margin (`Uncertainty`). So the data must arrive by 9.336 ns. It arrives at 9.335 ns, and 1 ps is left.

> **Guess first:** only 1 ps is left. Is that bad luck?

<details>
<summary>Answer</summary>

No. Innovus stops as soon as the slack isn't negative any more. Making a path faster than needed would cost area and power. So a slack close to zero after step 4 means that the tool had to work, and that it was successful.

</details>

## 2. The gates on the way

The second part of the report has one line for each gate:

```
  cell           output pin                                        delay  arrival
                 clk                                                        0.000
  dfxtp_1        p0_reg[3]/Q                                       0.686    0.686
  fa_1           ..ee_ADD_TC_OP_2_groupi_cdnfadd_003_0__1881/SU    1.285    1.971
  fa_1           ..ee_ADD_TC_OP_2_groupi_cdnfadd_003_1__5115/SU    1.269    3.240
  fah_1          csa_tree_ADD_TC_OP_2_groupi_g653__7098/COUT       0.762    4.002
  nand3_1        csa_tree_ADD_TC_OP_2_groupi_g652__8246/Y          0.223    4.226
  and3_1         csa_tree_ADD_TC_OP_2_groupi_g650__1705/X          0.389    4.615
  o21ai_2        csa_tree_ADD_TC_OP_2_groupi_g647__3680/Y          0.300    4.915
  fa_2           csa_tree_ADD_TC_OP_2_groupi_g645__5526/COUT       0.538    5.454
  nand4bb_1      g4799/Y                                           0.240    5.694
  o211a_1        csa_tree_ADD_TC_OP_2_groupi_g642__6260/X          0.327    6.021
  or2_0          csa_tree_ADD_TC_OP_2_groupi_g639__5477/X          0.522    6.543
  or4_1          g4798/X                                           1.470    8.013
  o211ai_2       csa_tree_ADD_TC_OP_2_groupi_g631__6161/Y          0.203    8.217
  fa_1           csa_tree_ADD_TC_OP_2_groupi_g625__7098/SUM        1.117    9.334
```

The names come from the synthesis, and most of them are ugly. But you can still see the structure: a flip-flop, a chain of full adders (`fa`), then some logic for the carry. It's the last adder of the calculation, which adds up the four products.

Look at the column `delay` and search for numbers that don't fit. A normal gate needs 0.2 to 0.5 ns here. A full adder is a big cell and needs about 1.2 ns. And then there's `g4798`, an `or4_1`, with 1.47 ns.

An OR gate with four inputs has four PMOS transistors in series. At 1.60 V and at -40 degrees, they hardly conduct. In such a case you have two choices: a stronger version of the cell, or other gates that do the same.

## 3. What can be done?

![Four ways to make a path faster](images/ways_to_fix.svg)

*Fig. 1. The four repairs that Innovus uses all the time.*

| Repair | Helps if | Costs |
|---|---|---|
| stronger gate | the gate has a large load | area, and more load for the gate before it |
| buffer | the wire is long | area, and the delay of the buffer |
| move the gates | the wire is long for no reason | other wires get longer |
| other gates | a slow type of cell is on the path | nothing, if there's a better solution |

You can see what Innovus has done by the names. It calls its new cells `FE_OFC...` if they are buffers for long wires or many receivers, and `FE_RC_...` if it has replaced gates by others. Compare the same path at the end of the flow:

```bash
pnr.sh path first
```

The `o21ai_2` of the old path is gone, for example, and there's an `FE_RC_11_0` now.

## 4. A look with the window

```bash
pnr.sh open first
```

1. In the menu, choose `Timing > Debug Timing...` and then `OK`. Innovus calculates the paths, and a new window opens.
2. The bars show how many paths have which slack. Below is the list of the paths.
3. Double-click on the first path. The window shows its parts, and the layout window highlights the way of the signal through the block.

![The slowest path in the layout](images/path.png)

*Fig. 2. The slowest path of `first`. The metal layers and the supply are hidden.*

## Exercise 1: how fast can it get?

**What to do.** Find the shortest clock period that Innovus can reach with our netlist.

**Rules.** The netlist was made for 10 ns. You may only change `PERIOD`. The setup slack at the end must not be negative.

**Before you run it, guess:** the synthesis program had a slack of 17 ps at 10 ns. So can the backend do much better than that?

**Run.**

```bash
pnr.sh run fast9 PERIOD=9
pnr.sh run fast8 PERIOD=8
pnr.sh table first fast9 fast8
```

Continue with your own values.

**Done when** you know the limit to within 0.5 ns, and what a faster clock costs in cells.

<details>
<summary>Solution</summary>

```
run               setup ns   hold ns density %     wire um   cells    DRC
first                0.070     0.118    77.045  53475.3600    1619      0
fast9                0.090     0.101    77.101  53378.8150    1697      0
fast8                0.022     0.127    77.209  54212.8600    1883      0
fast7                0.008     0.138    77.611  60009.9350    2694      0
fast65               0.013     0.143    77.831  61203.5550    3021      0
```

Even 6.5 ns works, 154 MHz instead of 100. At the start of that run, 67 paths were too slow, the worst one by 2.94 ns. We stopped there, so you may find an even shorter period.

It isn't free. The number of cells almost doubles, from 1619 to 3021, and most of this growth comes between 8 and 7 ns.

Why does the backend do so much better than the synthesis? Because the synthesis stopped as soon as 10 ns were reached, too. The 17 ps weren't the limit of the circuit. They were the point where the tool was satisfied. If you know from the beginning that you need 7 ns, tell the synthesis. It can choose another kind of adder, and Innovus can't.

</details>

## Exercise 2: read a path on your own

**What to do.** Look at the slowest path of `fast8` and compare it with the one of `first`.

```bash
pnr.sh path fast8
```

Answer: does it go through the same part of the circuit? Which gates on it did Innovus add? Which gate is now the weakest?

**Done when** you can explain why the path has more gates than the old one, although it's faster.

<details>
<summary>Solution</summary>

It's another path. It ends at `result_reg[21]`, in the adder that adds the sum to the result (`add_83_37`). The old one was improved so much that this one is now the slowest. That's typical. When you repair the slowest path, the next one takes its place.

About two thirds of the gates have names with `FE_RC` or `FE_OFC`. They are small and simple: `nand2`, `inv`, `o21bai`. A slow cell with a complicated function is replaced by two or three fast ones, so there are more gates, but the sum of their delays is smaller.

The weakest one is `FE_OFC208_n_419`, a `clkbuf_1` with 0.45 ns.

</details>

## What to remember

- Slack = required time - arrival time.
- Go through the column with the delays and look for the number that doesn't fit.
- The tool stops at zero. A small positive slack is normal.
- Repairs: stronger gate, buffer, shorter wire, other gates.

Next: [Session 12, the clock tree](03_clock_tree.md)
