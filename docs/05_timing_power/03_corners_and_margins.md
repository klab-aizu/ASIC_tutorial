# Corners and margins

After this guide you know why a design is checked several times, and which safety margins are in the numbers.

## Three corners

Chips from the same factory are not all equally fast. They also get slower when they are hot or when the supply voltage drops. A corner is one combination of these three. Run the script, which checks the slow and the fast one:

```bash
scripts/primetime/run_sta.sh
```

```
SLACK ff_n40C_1v95 setup 8.942687 hold 0.165034
SLACK ss_100C_1v60 setup 7.816523 hold 0.714839
```

With the typical corner added:

| Corner | Transistors | Temperature | Voltage | Setup slack (ns) | Hold slack (ns) |
|---|---|---|---|---|---|
| `ss_100C_1v60` | slow | 100 °C | 1.60 V | 7.817 | 0.715 |
| `tt_025C_1v80` | typical | 25 °C | 1.80 V | 8.581 | 0.310 |
| `ff_n40C_1v95` | fast | -40 °C | 1.95 V | 8.943 | 0.165 |

Setup is worst in the slow corner, because the data arrives late. Hold is worst in the fast corner, because the new data arrives before the old data has been stored. Every chip has to pass both.

![Setup and hold slack in the three corners](images/corner_slack.svg)

*Fig. 1. (a) Setup slack and (b) hold slack in the three corners.*

You can lower the clock frequency to repair a setup problem on a finished chip. A hold problem stays, at any frequency. That makes hold the more dangerous one.

## Follow the hold path

Open the fast corner:

```bash
scripts/primetime/open.sh ff
```

```tcl
report_timing -delay_type min -path_type full_clock_expanded -nosplit
```

The path goes from `s1_reg` to `s2_reg`, the two flip-flops that catch `rxd`. There is only a wire between them, so nothing slows the data down. Do the sum yourself:

| | Time (ns) |
|---|---|
| clock arrives at `s1` | 0.11 |
| `s1` changes its output | + 0.26 |
| **data arrives at `s2`** | **0.37** |
| clock arrives at `s2` | 0.12 |
| uncertainty | + 0.10 |
| hold time of `s2` | - 0.01 |
| **data must be stable until** | **0.21** |

The difference is the slack, 0.165 ns with all digits. The clock period doesn't appear anywhere in this sum.

## Margin inside one chip

A corner assumes that all transistors of a chip are equally fast. In reality, two buffers on the same chip differ a little. Tell PrimeTime to make late paths 5% slower and early paths 5% faster:

```tcl
set_timing_derate -late 1.05
set_timing_derate -early 0.95
update_timing
report_timing -delay_type min -path_type full_clock_expanded -nosplit
```

The hold slack drops from 0.165 to 0.152 ns. Now look at the clock buffer in the report. The two flip-flops share it, and it appears twice: with the fast value in the upper half and with the slow value in the lower half. But it is one buffer, and it can't be fast and slow at the same time.

The line `clock reconvergence pessimism` gives this difference back. Turn it off to see what it is worth:

```tcl
set_app_var timing_remove_clock_reconvergence_pessimism false
update_timing
report_timing -delay_type min -nosplit
```

Now the slack is 0.141 ns. In a large chip with a long clock tree the difference can be many times larger, and it decides whether you have to repair hundreds of paths or none.

![One buffer that both flip-flops share](images/crpr.svg)

*Fig. 2. Both flip-flops share the first buffer. For the hold check, PrimeTime takes it 5% faster on the way to `s1` and 5% slower on the way to `s2`. The correction removes this contradiction.*

Where does a number like 5% come from? The foundry gives it, or a table with a value for each cell. The open SKY130 PDK has no such numbers, so our scripts don't use a derate. For a real chip, that is a gap.

## All margins in one list

| Margin | Where it is set | Our value |
|---|---|---|
| corner | which library you load | slow and fast |
| clock jitter and unknowns | `set_clock_uncertainty` | 0.25 ns setup, 0.10 ns hold |
| difference inside the chip | `set_timing_derate` | none |
| the world outside | `set_input_delay`, `set_output_delay` | 20% of the period |

Without margins, a chip may work on your desk and fail in the summer. With too many, you pay for cells and power that nobody needs.

## Compare with Innovus

Innovus reported 7.800 ns for setup and 0.158 ns for hold. PrimeTime has 7.817 and 0.165 on the same paths.

In our first version the setup numbers were 0.26 ns apart. While it built the clock tree, Innovus had moved the start of the clock by -0.27 ns. In the setup report this applied to the clock of the RAM but not to that of the flip-flop at the end, so the slack looked better than it was. This line in `pnr.tcl` turns it off:

```tcl
set_ccopt_property update_io_latency false
```

We only found this because a second tool gave a different answer.

## Exercises

1. Which corner would you check for power that is lost to leakage?
2. Our RAM library only exists for the typical corner. For which of the two checks is that dangerous, and why?
3. Go back to the slow corner and apply the 5% there. How much setup slack is left? Would you accept it?

<details>
<summary>Answers</summary>

1. Fast transistors at a high temperature. This PDK has `ff_100C_1v95` for it.
2. For both. In the slow corner the real RAM is slower than our library says, so the setup slack is too good. In the fast corner its hold time and output delay are not the real ones either.
3. 7.709 ns, 0.107 ns less than before. With so much slack it doesn't matter. The next guide has a clock where it would.

</details>

Next: [fix a violation](04_fix_a_violation.md)
