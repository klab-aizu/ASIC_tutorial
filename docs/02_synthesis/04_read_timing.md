# Read the timing report

After this guide you can follow a path through the circuit, check the numbers by hand, and decide what to improve.

In the Genus session from the last guide, type:

```tcl
report_timing
```

If you closed Genus, run `scripts/genus/run.sh` and open `work/syn/rpt/timing.rpt`. The numbers are the same.

## The summary

```
Path 1: MET (7856 ps) Setup Check with Pin u_ctrl/out_reg[6]/CLK->D
     Startpoint: (F) u_ram/clk0
       Endpoint: (F) u_ctrl/out_reg[6]/D

                     Capture       Launch
        Clock Edge:+   20000        10000

             Setup:-     298
       Uncertainty:-     250
     Required Time:=   19452
      Launch Clock:-   10000
         Data Path:-    1596
             Slack:=    7856
```

Genus sorts the paths by slack, so this is the slowest one. It goes from the RAM to the register that holds the reply. All times are in picoseconds.

Do the calculation yourself. The data has to arrive by 20000 - 298 - 250 = 19452 ps. It arrives at 10000 + 1596 = 11596 ps. The difference is 7856 ps.

The launch is at 10000 and not at 0, because the RAM puts its data out after the falling edge, in the middle of the cycle. A path like this has only half a period.

![The path inside the clock cycle, and the delay of each cell](images/path_timeline.svg)

*Fig. 1. (a) The slowest path inside the clock cycle. (b) The delay of each cell on the path. All times are in picoseconds.*

## The path

```
  Point                 Cell           Edge  Load  Trans  Delay  Arrival
                                             (fF)   (ps)   (ps)     (ps)
  u_ram/clk0                           F       -    150      0    10000
  u_ram/dout0[6]        RAM            F     2.7      3    344    10344
  u_ctrl/g3681__5526/X  or2_0          F     3.6    118    453    10798
  u_ctrl/g3661__7098/X  a22o_1         F     3.4     84    435    11232
  u_ctrl/g3506__1881/Y  mux2i_1        R     3.8    243    227    11459
  u_ctrl/g3477__6131/Y  nor2_1         F     3.1    173    137    11596
  u_ctrl/out_reg[6]/D   dfrtp_1        F                    0    11596
```

Each line is one cell. `Delay` is the time through that cell, and `Arrival` adds them up. `Trans` is how long the output takes to change, and `Load` is what it drives. `Edge` says whether the output rises or falls. Watch it change at `mux2i` and `nor2`, because those cells invert.

See where this path is in the circuit. The four gates and the register are all inside the controller:

```tcl
gui_sv_load [get_db hinsts u_ctrl]
foreach g {g3681__5526 g3661__7098 g3506__1881 g3477__6131} {
  gui_highlight_sv -append -color red -zoomto [get_db insts *$g]
}
```

![The end of the slowest path in the controller](images/slowest_path.png)

The view stops at the last gate. The path comes in from the left through the red multiplexer, goes through the red NOR gate, and ends at the register. Zoom out to find the two gates before them.

The instance names contain numbers that Genus made up. Take them from your own report if they are different.

## Calculate one delay by hand

Take the last gate, `nor2_1`, with 137 ps. You need two numbers from the report:

- the transition at its input. The gate before it, `mux2i_1`, has `Trans` 243 ps, so 0.243 ns.
- its own load, 3.1 fF, so 0.0031 pF

The signal enters at pin `B` and the output falls, so you need the `cell_fall` table with `related_pin : "B"`. The two numbers lie between these entries:

| Input transition | Load 0.00133 pF | Load 0.00353 pF |
|---|---|---|
| 0.2236 ns | 0.1119 | 0.1373 |
| 0.6300 ns | 0.1944 | 0.2435 |

First go along each row to a load of 0.0031. That is (0.0031 - 0.00133) / (0.00353 - 0.00133) = 0.81 of the way:

- upper row: 0.1119 + 0.81 x 0.0254 = 0.1325
- lower row: 0.1944 + 0.81 x 0.0491 = 0.2342

Then go down between the rows to 0.243. That is (0.243 - 0.2236) / (0.6300 - 0.2236) = 0.048 of the way:

- 0.1325 + 0.048 x 0.1017 = 0.1374 ns

![The four table entries and the two steps between them](images/interpolate.svg)

*Fig. 2. Interpolation in the delay table: first along both rows to the load of 0.0031 pF, then between the rows. The distance in the second step is drawn larger than it is.*

Genus says 137 ps. The other gates on the path work the same way. Innovus and PrimeTime read the same tables, but they use the real wires.

## Area

```tcl
report_gates
```

```
     Type      Instances    Area    Area %
-------------------------------------------
timing_model           1 190712.550   96.9
sequential           140   3525.882    1.8
inverter               6     22.522    0.0
logic                301   2479.878    1.3
```

`timing_model` is the RAM. It is 0.19 mm², and all our logic is 0.006 mm². The flip-flops take more area than all the gates together, which is common in small control circuits.

If you find thousands of flip-flops, Genus has probably built a memory out of them.

## Design rules and power

`report_design_rules` checks that no edge is too slow and no output drives too much. All three lines should say `no violations`.

`report_power` gives 1.33 mW, 73% of it in the RAM. Genus guesses how often the signals switch, so only use this to compare two versions of the design. The [power guide](../05_timing_power/05_power.md) uses real activity from a simulation.

## Exercises

1. In the path above, which cell would you look at first if you had to save 200 ps?
2. The edge changes at two cells. Why not at `or2` and `a22o`?
3. With a 10 ns clock and the same gates, what would the slack of this path be? Work it out before you run anything.
4. Find the slowest path that starts at a flip-flop: `report_timing -from [get_db insts -if {.is_flop}]`. How many gates does it have, and why is it the slowest of them?

<details>
<summary>Answers</summary>

1. `or2_0` or `a22o_1`, which take 453 and 435 ps. `or2_0` has the smallest drive strength, so a larger version is worth trying. The RAM's 344 ps can't change.
2. OR and AND-OR gates don't invert. The `i` in `mux2i` and the `n` in `nor2` stand for an inverted output.
3. The path has half a period, so it launches at 5000 ps. The slack is 10000 - 298 - 250 - 5000 - 1596 = 2856 ps. The next guide tests this.
4. None. It goes from the register `u_tx/txd_reg` straight to the pin `txd`, with a slack of 14240 ps. It comes first because the output delay takes 4000 ps of its time.

</details>

Next: [how fast can it go](05_clock_speed.md)
