# Session 28: The last check of the timing

After this session you can check a finished layout with a second timing program, in all corners, and you have a list of everything that must be clean before a layout leaves the building.

> **Before you start:** in a new terminal, type `cd ~/WORKSPACE/backend_design` and `source scripts/setup/env.sh`. You need the run `first` from session 1, PrimeTime and Library Compiler.

## 1. Why check again?

Innovus has calculated the timing many times. But Innovus also made the layout, and the same program shouldn't judge its own work. If it reads a file in a wrong way, it does so in both roles. So the last check, the *signoff*, is done with another program. Here it's PrimeTime.

![What goes to which check](images/signoff.svg)

*Fig. 1. Three files leave Innovus. The netlist and the wires go to the timing check, the layout to DRC and LVS.*

The wires come in a SPEF file (*standard parasitic exchange format*). It has the resistance and the capacitance of each piece of wire. Look at one:

```bash
grep -A15 -m1 "^\*D_NET" work/pnr/first/out/cold.spef
```

`*CAP` begins the list of capacitors, and `*RES` the list of resistors. The numbers with a star are short names, which are explained at the top of the file.

> **Guess first:** there are SPEF files for `slow` and for `cold`. Why two? The wires are the same.

<details>
<summary>Answer</summary>

The resistance of metal grows with the temperature. At 100 degrees, a wire has a higher resistance than at -40 degrees.

</details>

## 2. Run it

```bash
signoff.sh first
```

The first time, the script translates the libraries into the format of PrimeTime. That takes about 20 seconds. Then you see one line for each corner:

```
corner cells          wires    slack ns     sum ns  failing  nets without wire
slow   ss_100C_1v60   slow        0.996      0.000        0                  0
cold   ss_n40C_1v60   cold        0.114      0.000        0                  0
fast   ff_n40C_1v95   cold        0.118      0.000        0                  0
```

- `slow` and `cold` check the setup, `fast` checks the hold.
- `sum` adds up all negative slacks, and `failing` counts the paths that are too slow or too fast.
- `nets without wire` must be 0. If it isn't, the SPEF file belongs to another version of the netlist, and all other numbers are worthless.

Look at the last column first, always.

Innovus had a setup slack of 0.070 ns, and PrimeTime has 0.114 ns. The hold slack is 0.118 ns in both. Is a difference of 44 ps bad? Remember session 16: Innovus includes the crosstalk, and without it, it got 0.091 ns. Our script doesn't calculate crosstalk. The rest, 23 ps, is 0.2% of the path. Two programs that agree this well are a good sign.

> **Guess first:** the cold corner is much worse than the hot one. Many people would only check the hot one, because "hot is slow". What would they have missed?

<details>
<summary>Answer</summary>

In the hot corner the slack is almost 1 ns, so the circuit seems to have plenty of room. In the cold corner it's 0.114 ns. At a low voltage, a transistor of this process gets slower in the cold, because it's harder to switch on. This is called *temperature inversion*. You can only know it by checking both.

</details>

Do the same with your block from session 27. This is our layout `ruse`:

```
corner cells          wires    slack ns     sum ns  failing  nets without wire
slow   ss_100C_1v60   slow        1.259      0.000        0                  0
cold   ss_n40C_1v60   cold        0.308      0.000        0                  0
fast   ff_n40C_1v95   cold        0.112      0.000        0                  0
```

And if you check `r10`, the first layout of the digit reader, PrimeTime finds three failing paths with -0.048 ns. Both programs agree that it isn't good enough.

## 3. Read the path

```bash
signoff.sh path first cold
```

Compare it with `pnr.sh path first`. It's the same path, from `p0_reg[3]` to `s_reg[16]`. The order of the lines is different: PrimeTime shows the clock first, then the data, then the calculation.

## 4. No two transistors are equal

All our calculations use one number for each kind of gate. On a real chip, two equal gates at different places have slightly different speeds. To be safe, make the slow side of each check a bit slower, and the fast side a bit faster. This is called *derating*:

![Derating](images/derate.svg)

*Fig. 2. For a setup check, the clock to FF1 and the data are calculated 5% later, the clock to FF2 5% earlier.*

The part of the clock that both flip-flops share can't be early and late at the same time. The program finds this part and takes the difference back. In the report the line is called `clock reconvergence pessimism`. In our tree, `clk` drives all buffers directly, so there is nothing shared and the line says 0.

```bash
signoff.sh first derate=2
signoff.sh first derate=5
```

| Derating | slow | cold | fast |
|---|---|---|---|
| 0% | 0.996 | 0.114 | 0.118 |
| 2% | 0.817 | -0.082, 3 paths | 0.109 |
| 5% | 0.548 | -0.375, 17 paths | 0.095 |

With 5%, our layout isn't fast enough. That doesn't mean that it's broken. It means that you have to know which margin the factory asks for, and you have to use it from the beginning. Our margin was the uncertainty of 0.25 ns. If you use derating as well, you may be counting the same risk twice.

## Exercise 1: at which frequency does it work?

**What to do.** With a derating of 5%, find the shortest clock period at which the layout `first` works. Don't change the layout.

**Before you write:** do you need a tool for this?

**Done when** you have a period in ns, a frequency in MHz, and have checked it with PrimeTime.

<details>
<summary>Hint</summary>

The period appears once in the calculation of a setup slack. The file with the constraints is `work/pnr/first/design.sdc`. Work on a copy of the run, so that `first` stays as it is.

</details>

<details>
<summary>Solution</summary>

The slack is -0.375 ns, so the period has to be 0.375 ns longer: 10.375 ns, or 96.4 MHz. Paths to the pins get longer cycles as well, so they don't get worse.

```bash
cp -r work/pnr/first work/pnr/first_slower
sed -i 's/-period 10/-period 10.376/' work/pnr/first_slower/design.sdc
signoff.sh first_slower derate=5
```

The slack in the cold corner is 0.001 ns now, and no path fails. The hold slack is still 0.095 ns, because it doesn't depend on the period.

This is how chips get sorted in practice: the same layout is sold as a faster or a slower product, depending on what the measurement says.

</details>

## Exercise 2: the wrong wires

**What to do.** Find out what PrimeTime says if the SPEF file belongs to another layout.

**Before you run it, guess:** will there be an error?

**Run.**

```bash
cp -r work/pnr/first work/pnr/mixed
cp work/pnr/slow/out/*.spef work/pnr/mixed/out/
signoff.sh mixed
```

**Done when** you can say how you'd notice this in a real project.

<details>
<summary>Solution</summary>

```
corner cells          wires    slack ns     sum ns  failing  nets without wire
slow   ss_100C_1v60   slow        1.049      0.000        0                119
cold   ss_n40C_1v60   cold        0.296      0.000        0                119
fast   ff_n40C_1v95   cold        0.106      0.000        0                119
```

There's no error, only warnings in the log. No path fails. The setup slack is even better than before, 0.296 instead of 0.114 ns! 119 nets have no wire at all, so they are calculated as if they were infinitely short. All others have wires, but some of them belong to another layout.

Only the last column shows the mistake. That's why you look at it first.

</details>

## 5. The list

Before a layout goes to a factory, somebody goes through a list like this one and signs it. That's where the word signoff comes from.

| Check | Command | Must be |
|---|---|---|
| setup in all slow corners | `signoff.sh NAME` | no failing path |
| hold in the fast corner | `signoff.sh NAME` | no failing path |
| every net has its wire | `signoff.sh NAME`, last column | 0 |
| rise times and loads | `work/signoff/NAME/cold.limits` | no line with `VIOLATED` |
| paths without a check | `work/signoff/NAME/cold.check` | every entry has an explanation |
| design rules | `drc.sh NAME` | 0 |
| layout against netlist | `lvs.sh NAME` | `Circuits match uniquely.` |
| antennas | `work/pnr/NAME/rpt/antenna.rpt` | `No Violations Found` |
| voltage drop | `ir_drop.sh NAME` | below your limit |
| density | `density.sh NAME` | inside the limits, or an agreement with the people who build the chip |
| netlist against the Verilog code | equivalence check (session 24). We have no tool for it | equal, or a note that it's missing |

Try "paths without a check" for `first`. The file says that two clock pins have no clock, `u_ram_w/clk1` and `u_ram_x/clk1`. Is that a mistake?

<details>
<summary>Answer</summary>

No. `clk1` belongs to the second port of the RAM, which we don't use. It's connected to 0 in the netlist. That's an explanation, and now you can write it into the list.

The file also warns that `clk` has no driving cell. That's right too: our SDC gives a driving cell to all inputs except the clock. In a real chip, somebody has to say what drives the clock pin.

</details>

## What our flow leaves out

Our checks are real, but a company does more. If you continue in this field, you'll meet these:

- a DRC with the rule file of the factory in Calibre or Pegasus, instead of the rules in Magic
- extraction of the wires with a program like StarRC or Quantus, which looks at the real shapes around every wire. Our table only knows wires with neighbours at equal distances.
- crosstalk in the signoff, and derating with different values for each gate
- voltage drop with the real current over time
- the wires and pads around the block. Chapter 6 of the branch [`sky130-in-depth`](https://github.com/klab-aizu/ASIC_tutorial/tree/sky130-in-depth) shows how to put a block into a ring of I/O pads.

## What to remember

- The signoff uses another program than the one that made the layout.
- Look at `nets without wire` before you look at the slack.
- Check hot and cold. Which one is slower depends on the voltage.
- Every entry in a report needs a repair or an explanation.

This was the last session. You started with a netlist, and you can now turn one into a layout, find out what's wrong with it, and repair it.

Back to the [overview](../../README.md)
