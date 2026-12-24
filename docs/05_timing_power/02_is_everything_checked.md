# Is everything checked?

After this guide you can tell whether a good slack means a good design or just a missing constraint.

PrimeTime only reports what it was told to check. A path without a clock has no slack at all, so it can't fail. Three reports show what was left out. Load the design in the slow corner:

```bash
scripts/primetime/open.sh ss
```

## Were all wires read?

```tcl
report_annotated_parasitics
```

```
                    |         |         |         |   RC    |   Not   |
Net Type            |  Total  | Lumped  |  RC pi  | network |Annotated|
--------------------+---------+---------+---------+---------+---------+
Internal nets       |         |         |         |         |         |
  - Pin to pin nets |     555 |       0 |       0 |     555 |       0 |
  - Driverless nets |       8 |       0 |       0 |       0 |       8 |
  - Loadless nets   |      32 |       0 |       0 |       0 |      32 |
```

The important number is the 0 behind `Pin to pin nets`. All wires that connect two cells have real values. The 32 nets without a load are the outputs of the second RAM port, which we don't use.

## Are the constraints complete?

```tcl
check_timing -verbose
```

It should have two warnings:

- one port without a driving cell, `clk`
- one clock pin without a clock, `u_ram/clk1`, the clock of the unused RAM port

You can explain both, so they are fine. If your own design has a third one, find out what it is before you read any slack.

## Which checks were skipped?

```tcl
report_analysis_coverage
```

```
Type of Check         Total              Met         Violated         Untested
--------------------------------------------------------------------------------
setup                   195       181 ( 93%)         0 (  0%)        14 (  7%)
hold                    195       181 ( 93%)         0 (  0%)        14 (  7%)
recovery                140       140 (100%)         0 (  0%)         0 (  0%)
removal                 140       140 (100%)         0 (  0%)         0 (  0%)
```

Recovery and removal are the setup and hold checks of the reset pins. All 140 flip-flops have them.

14 setup checks are untested. Ask for the reasons:

```tcl
report_analysis_coverage -status_details untested -check_type setup -nosplit
```

| Pins | Reason in the report | Why |
|---|---|---|
| `u_rx/s1_reg/D` | `false_paths` | `rxd` can change at any time, so we excluded it in the SDC file |
| `addr1`, `csb1` (9 pins) | `constant_disabled` | the unused RAM port, tied to constants |
| `wmask0` (4 pins) | `constant_disabled` | we always write all four bytes |

That adds up to 14. A constant never changes, so it can't arrive too late.

![Checked paths, the false path, and the constant inputs](images/path_types.svg)

*Fig. 1. The paths of the 195 setup checks. Solid: 181 checked paths. Dashed: the false path from `rxd`. Dotted: 13 constant inputs of the RAM.*

## Break it

Now see what a serious mistake looks like. Remove the clock:

```tcl
remove_clock [all_clocks]
report_timing
```

```
No constrained paths.
```

There is no error message and no violation. A script that only searches the log for "VIOLATED" would call this a success. The checks from above are not fooled:

```tcl
check_timing
report_analysis_coverage
```

`check_timing` warns about 142 clock pins with no clock and 322 endpoints that are not constrained. In the coverage report, 100% of everything is untested.

Real cases are smaller. Somebody renames a clock port, one block loses its clock, and the report gets a little shorter. That is why you compare the coverage with the last run every time.

Close PrimeTime with `exit`.

## Exercises

1. Delete the line with `set_false_path` in a copy of the SDC file, and load the design with it: `SDC=/path/to/copy.sdc scripts/primetime/open.sh ss`. How does the number of untested checks change?
2. Somebody finds a path with a slack of -3 ns, writes `set_false_path` for it, and the report is clean. When is that right, and when is it wrong?
3. How many flip-flops does the design have, and in which line of the coverage report can you see it?

<details>
<summary>Answers</summary>

1. From 14 to 13. PrimeTime now checks `rxd` against the clock, as if the PC on the other end knew our clock.
2. It is right if the path can never be used, or if its timing really doesn't matter, as with `rxd` and its synchronizer. Otherwise the chip has the problem and the report hides it.
3. 140, in the lines for recovery and removal, because every flip-flop has a reset.

</details>

Next: [corners and margins](03_corners_and_margins.md)
