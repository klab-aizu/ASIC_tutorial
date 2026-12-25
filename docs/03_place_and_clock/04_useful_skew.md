# Session 13: Skew that helps

After this session you can calculate how skew changes setup and hold, and you know when a tool makes skew on purpose.

> **Before you start:** in a new terminal, type `cd ~/WORKSPACE/backend_design` and `source scripts/setup/env.sh`. You need the run `first` from session 1.

In the last session, skew was something that nobody wants. That's not the whole truth.

## 1. A path from FF1 to FF2

Suppose that the clock arrives at FF2 later than at FF1. Then the data has more time to get there. For the setup check, this is a gift:

    setup slack = period + skew - setup time - uncertainty - delay of the path

But the hold check is about the same clock edge at both flip-flops. If FF2 gets the edge later, new data from FF1 could already be there and overwrite the old one:

    hold slack = delay of the path - skew - hold time - uncertainty

(Skew is the clock arrival at FF2 minus the one at FF1.) So the same skew helps one check and hurts the other.

> **Guess first:** look at a chain FF1, FF2, FF3. The clock of FF2 comes later. What happens to the path from FF2 to FF3?

<details>
<summary>Answer</summary>

It starts later, but its end stays where it was. So this path loses exactly the time that the first path wins. Skew doesn't create time. It moves time from one path to its neighbour.

</details>

![Useful skew](images/useful_skew.svg)

*Fig. 1. The clock period is 10 ns. (a) The first path is too slow by 1.2 ns, the second one has 3.2 ns left. (b) The clock of FF2 comes 1.4 ns later, and both paths are fine.*

This is called *useful skew*. It works if a slow path has a fast one before or after it.

## 2. Check it in a real report

Take the slowest path at the end of the run `first`:

```bash
pnr.sh path first
```

```
  Other End Arrival Time          0.270
  - Setup                         0.390
  + Phase Shift                  10.000
  + CPPR Adjustment               0.000
  - Uncertainty                   0.250
  = Required Time                 9.630
  - Arrival Time                  9.560
  = Slack Time                    0.070
```

`Other End Arrival Time` is the time when the clock arrives at the last flip-flop, 0.270 ns. The first lines of the path show the clock at the first flip-flop: it arrives at 0.353 ns. (`CPPR Adjustment` corrects the clock path that both flip-flops share. It's 0 here, and session 28 explains it.) So the skew is 0.270 - 0.353 = -0.083 ns. It's negative, and it hurts this path. Without any skew, the slack would be 0.153 ns.

## 3. Let the tool do it

Our flow normally builds the tree first and repairs the timing later (`clock_opt_design -cts`). With the setting `USEFUL_SKEW=yes`, it does both at the same time (`clock_opt_design`). Then Innovus may decide for each flip-flop when its clock should arrive.

## Exercise 1: calculate it

**What to do.** Three flip-flops in a row, with a period of 5 ns, a setup time of 0.2 ns, a hold time of 0.05 ns and an uncertainty of 0.1 ns for both checks:

| Path | Longest delay | Shortest delay |
|---|---|---|
| FF1 to FF2 | 5.1 ns | 0.6 ns |
| FF2 to FF3 | 3.0 ns | 0.4 ns |

1. Calculate the setup slack of both paths without skew.
2. Find all values for the clock of FF2 which make every check pass, setup and hold.
3. Which value would you choose?

**Done when** you have a range with a lower and an upper limit, and you know which check gives each limit.

<details>
<summary>Hint</summary>

Call the extra delay of the clock at FF2 s. Write down four inequalities: setup and hold for each path. For the path from FF2 to FF3, the skew is -s.

</details>

<details>
<summary>Solution</summary>

1. FF1 to FF2: 5 - 0.2 - 0.1 - 5.1 = -0.4 ns. FF2 to FF3: 5 - 0.2 - 0.1 - 3.0 = 1.7 ns.
2. Setup 1: -0.4 + s ≥ 0, so s ≥ 0.4. Setup 2: 1.7 - s ≥ 0, so s ≤ 1.7. Hold 1: 0.6 - s - 0.05 - 0.1 ≥ 0, so s ≤ 0.45. Hold 2: 0.4 + s - 0.15 ≥ 0 is always true. Together: 0.4 ≤ s ≤ 0.45.
3. There is almost no choice, 0.42 ns for example. The hold check of the first path is the limit. In practice you would add a buffer to the shortest way from FF1 to FF2, and then there's more room.

</details>

## Exercise 2: does it help our circuit?

**What to do.** Find out whether useful skew makes our circuit faster. Compare two pairs of runs, at 8 ns and at 6.5 ns.

**Before you run it, guess:** the slow paths of our circuit go from the multipliers to the sum, and from the sum to the result. Is there a fast path before or after them?

**Run.** (You may already have `fast8` from session 11.)

```bash
pnr.sh run fast65 PERIOD=6.5
pnr.sh run useful65 PERIOD=6.5 USEFUL_SKEW=yes
pnr.sh run useful8 PERIOD=8 USEFUL_SKEW=yes
pnr.sh table fast8 useful8 fast65 useful65
for n in fast65 useful65; do grep "setup.late" work/pnr/$n/rpt/skew.rpt | head -1; done
```

**Done when** you can say what useful skew gave us, and what it cost.

<details>
<summary>Solution</summary>

```
run               setup ns   hold ns density %     wire um   cells    DRC
fast8                0.022     0.127    77.209  54212.8600    1883      0
useful8              0.040     0.127    77.204  54063.0100    1878      0
fast65               0.013     0.143    77.831  61203.5550    3021      0
useful65             0.005     0.143    77.820  61054.7150    3011      0
```

It gave us nothing. The differences are smaller than the noise, and the skew is the same in both runs, 0.078 ns at 6.5 ns. Innovus saw no reason to move a clock edge: after the placement all paths were fast enough already, and the slow ones follow each other. The path from the products to the sum is slow, the path from the sum to the result is slow, too. If both neighbours need time, there's nobody to borrow from.

Don't throw the setting away, though. In session 27 you'll get a block where it makes a difference of 0.3 ns.

</details>

## What to remember

- A later clock at the end of a path helps setup and hurts hold.
- Skew moves time between neighbouring paths.
- `Other End Arrival Time` minus the clock arrival at the start is the skew of a path.

Next: [Session 14, hold](05_hold.md)
