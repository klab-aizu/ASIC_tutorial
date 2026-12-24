# Session 14: Hold

After this session you can read a hold report, and you know why a hold error is worse than a setup error.

> **Before you start:** in a new terminal, type `cd ~/WORKSPACE/backend_design` and `source scripts/setup/env.sh`. You need the run `first` from session 1.

## 1. The race

At a clock edge, FF1 sends out new data. FF2 stores its old data at the same edge. For a short time after the edge, the *hold time*, the input of FF2 must not change. So the new data mustn't be too fast.

![A race between data and clock](images/hold_race.svg)

*Fig. 1. The hatched area is the forbidden time. The new data arrives after it, and the distance is the slack. Times are in ns, from a flip-flop pair in another design of ours.*

The clock period doesn't appear anywhere in this check. That has a consequence:

> **Guess first:** your finished chip has one setup violation and one hold violation. You can still change the frequency of the clock. Can you save the chip?

<details>
<summary>Answer</summary>

The setup violation, yes: with a slower clock, it's gone. The hold violation stays at every frequency. The chip is broken. That's why nobody sends a chip to the factory with a hold violation.

</details>

Hold is critical when everything is fast. So we check it in another corner: fast cells, 1.95 V, -40 degrees.

## 2. Read the report

This is the most critical hold path of `first`, right after the clock tree was built:

```bash
pnr.sh path first 5_clock_before hold
```

```
  Endpoint:   v_reg[3]/D (^) checked with  leading edge of 'clk'
  Beginpoint: v_reg[2]/Q (^) triggered by  leading edge of 'clk'
  Analysis View: hold_fast
  Other End Arrival Time          0.138
  + Hold                         -0.020
  + Phase Shift                   0.000
  + Uncertainty                   0.100
  = Required Time                 0.218
    Arrival Time                  0.345
    Slack Time                    0.127
```

- `Phase Shift` is 0, because it's the same clock edge.
- The hold time is -0.020 ns. It's negative, so this flip-flop allows the data to change a bit before the edge.
- The data arrives at 0.345 ns and must not arrive before 0.218 ns. Here, later is better.

The path goes directly from one flip-flop to the next one: `v_reg` is a shift register without any gate in between. These are always the first candidates for a hold violation.

In our circuit, all hold checks pass without any repair. The flip-flops of SKY130 are slow enough, and our skew is small.

## 3. Make it stricter

Let's ask for more margin, so that something happens. Copy the constraints and change the uncertainty for hold from 0.10 to 0.35 ns:

```bash
sed 's/-hold  0.10/-hold  0.35/' design/dot4/dot4.sdc > work/strict.sdc
grep uncertainty work/strict.sdc
```

Run the flow twice with this file, once with the repair and once without:

```bash
pnr.sh run strict sdc=work/strict.sdc
pnr.sh run strictno sdc=work/strict.sdc HOLD_FIX=no
pnr.sh table strict strictno
```

```
run               setup ns   hold ns density %     wire um   cells    DRC
strict               0.069     0.000    77.061  53578.9350    1628      0
strictno             0.070    -0.132    77.045  53475.3600    1619      0
```

Without the repair, 15 paths fail (`pnr.sh report strictno`). With it, the worst hold slack is exactly 0.000 ns. The tool stops as soon as it's good enough, as always. Setup is as good as before.

Look for the cells that Innovus added:

```bash
grep -oE "sky130_fd_sc_hd__[a-z0-9_]+ FE_PHC[A-Za-z0-9_]*" work/pnr/strict/out/dot4.v | cut -d' ' -f1 | sort | uniq -c
```

The names of hold buffers begin with `FE_PHC`. There are nine: 4 `dlygate4sd2_1`, 3 `clkbuf_1` and 2 `buf_6`. A `dlygate` is a cell that is slow on purpose. It has long transistors inside. So 9 cells repaired 15 paths, because some of them share a part of their way.

## 4. When is hold repaired?

Before the clock tree, all flip-flops get the clock at the same time, so there's no skew and hold looks fine. It makes no sense to repair anything then. The first time is after the clock tree (step 5), and once more after the routing (step 6), when the wires are known.

A buffer for hold makes the path slower, and the same path must not become too slow for setup. If a path has a short way and a long way to the same flip-flop, the buffer has to go to a place that only the short way uses. The tool finds such places. By hand it's not much fun.

## Exercise: a path without a solution?

**What to do.** Decide for each path whether it can be repaired, and how. The period is 10 ns, and all margins are already in the numbers.

| Path | Setup slack | Hold slack | Between the flip-flops |
|---|---|---|---|
| A | 6.0 ns | -0.10 ns | nothing |
| B | 0.05 ns | -0.10 ns | one gate, with a short way through input 1 and a long way through input 2 |
| C | 0.05 ns | -0.10 ns | one buffer, and only this one way |

**Before you write:** a delay cell needs about 0.1 ns in the fast corner and about three times as much in the slow corner.

**Done when** you have a repair or a reason for each one.

<details>
<summary>Solution</summary>

- **A:** Add a buffer anywhere. It takes 0.3 ns from the setup slack, and there's plenty.
- **B:** The setup problem is on the long way, the hold problem on the short one. Put the buffer directly in front of input 1. The long way doesn't go through there.
- **C:** Every buffer on this path needs 0.3 ns in the slow corner, and there are only 0.05 ns. So a buffer doesn't work. You have to change the clock: a slightly earlier edge at the second flip-flop helps hold but hurts setup by the same amount, 0.1 ns, which is also too much. What's left is less margin, less difference between the corners, or a change in the circuit. In practice, such a path is rare. A path with one buffer isn't slow, unless the clocks of the two flip-flops are very different. So look at the clock tree first.

</details>

## What to remember

- Hold doesn't depend on the clock period. A chip with a hold error can't be saved.
- Check it in the fast corner.
- Shift registers are the first candidates.
- Repair it after the clock tree, with buffers on the short way.

Next: [Session 15, routing](../04_routing/01_routing.md)
