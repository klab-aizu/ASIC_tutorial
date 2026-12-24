# Session 27: Until it's clean

After this session you have a clean layout of the digit reader, and a report that another person can follow.

> **Before you start:** in a new terminal, type `cd ~/WORKSPACE/backend_design` and `source scripts/setup/env.sh`. You need the run `r10` from session 26.

## 1. How to work

Four paths are too slow by at most 0.059 ns. You have a list of ideas. The mistake that most people make now is to change five things at once. If the result is better, they don't know why, and if it's worse, they don't know that either.

So work like this:

1. Choose one idea and write down what you expect.
2. Change only this one thing, in a new run with its own name.
3. Compare it with `pnr.sh table`.
4. Write down the result, also when it didn't help.

One more thing you should know. Run the same step again with a tiny difference, and the slack changes by 20 to 50 ps (you saw this in session 10). An idea that gives you 20 ps may be luck. An idea that gives you 200 ps isn't.

## 2. The menu

| Idea | Setting | Starts from |
|---|---|---|
| another size | `CORE_W=... CORE_H=...` | step 1 |
| more weight on crowded places | `CONGESTION=high` | `from=r10:3` |
| useful skew | `USEFUL_SKEW=yes` | `from=r10:4` |
| less skew | `TARGET_SKEW=0.05` | `from=r10:4` |
| a second repair after the routing | by hand, see below | the saved step 6 |

The last one needs a few commands in Innovus:

```bash
pnr.sh open r10 6
```

```tcl
optDesign -postRoute -setup -hold
timeDesign -postRoute -outDir second -prefix second
exit
```

> **Guess first:** which of the five would you try first, and why?

<details>
<summary>Answer</summary>

There's no single right answer. But look at what each one costs. The second repair takes one minute and changes almost nothing in the layout, so it's cheap to try. Another size takes five minutes and changes everything. A good order is from cheap to expensive.

</details>

## Exercise 1: repair the timing

**What to do.** Find a run of the digit reader with no violation in setup and hold.

**Rules.** The constraints and the netlist stay as they are. The core has at most 250 by 250 um.

**Before you run it, guess:** will a larger core help? It gives the router more room, but the wires get longer.

**Done when** `pnr.sh report NAME` shows 0 paths that are too slow in the last line, for setup and for hold, and the DRC is clean. Keep a table of all your runs. You need it for the report.

<details>
<summary>Hint</summary>

Try the size in both directions, smaller and larger. Start two runs at the same time if your lab has the licences.

</details>

<details>
<summary>Solution</summary>

Our runs. They all started from the same netlist, and `r10` is the first one:

```
run               setup ns   hold ns density %     wire um   cells    DRC
r10                 -0.059     0.112    54.599 118428.4400    2846      0
rslew               -0.059     0.112    54.599 118428.4400    2846      0
rcong                0.037     0.132    54.539 118870.3050    2846      0
r10b                 0.006     0.142    42.243 113037.1800    2867      0
r10m                 0.060     0.148    67.664 125025.9650    2851      3
ruse                 0.263     0.114    55.303 119780.2050    2843      0
```

| Run | What we changed | What happened |
|---|---|---|
| `rslew` | `TARGET_SKEW=0.05` | Nothing, not a single wire. The clock gates limit the skew, and the tool ignored the wish. |
| `rcong` | `CONGESTION=high` | Clean. 0.096 ns better, a bit more than noise. |
| `r10b` | 250 by 250 um | Clean. The wires even got shorter, because they had fewer detours. But only 6 ps are left, and the area is 29% larger. |
| `r10m` | 200 by 200 um | The timing is fine, but three DRC violations stay. |
| `ruse` | `USEFUL_SKEW=yes` | Clean, with 0.263 ns left. The same size as before. |

The second repair by hand works, too. On the saved step 6 of `r10`, the slack went from -0.056 to 0.013 ns in one minute. After that you still have to do step 7.

Our choice is `ruse`, and it's no contest. In session 13, useful skew didn't help at all. Here it does, because of the clock gates. Their enable signals have to arrive early, and the registers behind them get their clock late. There are many paths with a slow one next to a fast one. So a setting that was useless in one block can be the best one in the next. That's why you try things and don't collect recipes.

```bash
pnr.sh run ruse design=reader USEFUL_SKEW=yes
```

</details>

## 3. All checks

Now the layout has to pass everything. Replace `NAME` by the name of your best run:

```bash
drc.sh NAME
lvs.sh NAME
ir_drop.sh NAME
cat work/pnr/NAME/rpt/antenna.rpt
```

> **Guess first:** this block needs a lot more current per area than `dot4`. Will the voltage drop be larger or smaller?

<details>
<summary>Answer</summary>

Smaller. Per square mm, the digit reader needs about four times as much power as `dot4`. But the block is so small that the total current is only 1.55 mA, and the way from the pin to each gate is short. We got 1.16 mV, far below the limit of 20 mV. What counts is the current *and* the distance.

</details>

If one of them isn't clean, go back to the session about it. Remember the order: the reason first, then the repair, then *all* checks again. A repair for the timing can cause a DRC error, and the other way round.

## Exercise 2: the report

**What to do.** Write one page about your layout for the team that will use the block.

**Rules.** Another person has to be able to make the same layout from it. No adjectives where a number would do.

**File:** `work/report.md`

It should contain:

1. the size of the block and the density of the cells
2. the exact command of the final run
3. a table: setup and hold slack, DRC, LVS, antennas, voltage drop
4. the table of your other runs, with one sentence for each: what you expected and what happened
5. what you'd do next if you had another week

**Done when** another person, or you in two weeks, can answer this question from the report alone: why does the core have this size?

<details>
<summary>Solution: our report</summary>

**Digit reader, layout `ruse`**

The core is 220 by 220 um, the block with the supply ring 252 by 252 um. The density of the cells is 55%. We chose this size because at 200 by 200 um (68%) three shorts and spacing errors stayed after the routing.

Command: `pnr.sh run ruse design=reader USEFUL_SKEW=yes`

| Check | Result |
|---|---|
| Setup, Innovus | 0.263 ns, no failing path |
| Hold, Innovus | 0.114 ns, no failing path |
| DRC, Innovus and Magic | 0 |
| LVS | Circuits match uniquely |
| Antennas | no violation |
| Voltage drop | 1.16 mV |

With a week more, we would try 210 by 210 um with useful skew.

</details>

## Exercise 3: smaller

**What to do.** If you have time left, find the smallest core that still passes every check.

**Before you run it, guess:** at which density does it stop working? Is it the timing that fails first, or the routing?

**Done when** you have one size that works, one that doesn't, and the reason.

<details>
<summary>Solution</summary>

At 200 by 200 um with the normal settings, the timing is clean but three DRC violations stay: two shorts and a spacing error between signal wires. The density is 68%. So here the routing fails first, and the timing is what the router pays with: before the last repair, the worst slack was -4.703 ns.

The limit is somewhere between 200 and 220 um. We didn't look for it, so your number may be the first one.

</details>

## What to remember

- One change per run, and a note for each.
- Start with the cheap ideas.
- After each repair, run all checks again.
- A result that nobody can repeat isn't a result.

Next: [Session 28, the last check of the timing](03_signoff.md)
