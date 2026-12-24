# Check the result

In this guide you check the layout, and then break it twice to see what each check finds.

## Four checks

```tcl
verify_drc -limit 1000 -report rpt/drc.rpt
verifyProcessAntenna -report rpt/antenna.rpt
timeDesign -postRoute -outDir rpt -prefix final_setup
timeDesign -postRoute -hold -outDir rpt -prefix final_hold
verifyConnectivity -type all -error 100000 -report rpt/connectivity.rpt
```

The first two should find no violations. The timing should be close to these values:

| Step | Setup slack (ns) | Hold slack (ns) |
|---|---|---|
| synthesis | 7.856 | |
| placement | 7.801 | |
| clock tree | 7.814 | 0.169 |
| routing | 7.800 | 0.158 |

Keep a table like this for your own designs. If one step suddenly loses a lot of slack, you know where to look.

## The connectivity report

This one ends with more than 7000 messages. Find out which nets they are about:

```bash
grep "^Net" rpt/connectivity.rpt | cut -d: -f1 | sort | uniq -c
```

Only `VGND` and `VPWR` appear. No signal net is open.

The `VGND` messages come from `VNB`, the substrate pin of each cell. On the chip all of these are joined through the silicon. Innovus follows only metal and sees separate pieces. The `dangling Wire` messages are stripes that end just after their last connection.

A real gap in the power grid would be hard to see among these messages. [LVS](../04_verification/05_lvs.md) gives a clear answer later.

## Break it: an open wire

Delete a part of the wire from the last guide:

```tcl
editDelete -net {ram_dout[6]} -layer met2
verifyConnectivity -net {ram_dout[6]} -report rpt/open.rpt
verify_drc -report rpt/open_drc.rpt
```

`rpt/open.rpt` now says that the net `has an unconnected terminal` and `has regular routing with opens`, with the coordinates. DRC doesn't complain. It checks only shapes, and a missing wire breaks no rule about shapes.

## Break it: a short

Draw a piece of metal that belongs to `ram_dout[5]` on top of the wire of `ram_dout[6]`:

```tcl
set w [lindex [dbGet [dbGet top.nets.name {ram_dout[6]} -p].wires] 0]
lassign [lindex [dbGet $w.box] 0] x1 y1 x2 y2
add_shape -net {ram_dout[5]} -layer [dbGet $w.layer.name] -rect [list $x1 $y1 [expr {$x2+0.3}] [expr {$y2+0.3}]]
verify_drc -report rpt/short.rpt
zoomBox [expr {$x1-3}] [expr {$y1-3}] [expr {$x2+3}] [expr {$y2+3}]
```

![The marker of the short](images/short.png)

`rpt/short.rpt` lists a `Metal Short` between the two nets. The white marker shows the place. Open Verify > Violation Browser in the menu, click an entry, and the window jumps to it. That is how you work through a long list.

So you always need both: DRC finds what touches and shouldn't, and connectivity finds what should touch and doesn't.

![An open and a short, and which check finds them](images/open_short.svg)

*Fig. 1. (a) Open: a part of a wire is missing. No distance rule is broken, so DRC finds nothing, but the connectivity check does. (b) Short: an extra shape joins two nets. DRC finds it.*

Leave Innovus without saving:

```tcl
exit
```

## What these checks don't see

Innovus knows only the box and the pins of each cell. Errors between a wire and something inside a cell are invisible to it, and so is everything inside the RAM. The [verification chapter](../04_verification/03_drc.md) checks the full drawing.

The timing isn't final either. Our wire data is basic, and the RAM is typical in both corners.

## Now run the script

`scripts/innovus/pnr.tcl` contains everything you typed, and writes the files for the next chapters:

```bash
cd $TUT_ROOT
scripts/innovus/run.sh
```

```
setup slack (ns): 7.800
hold slack (ns): 0.158
No DRC violations were found
No Violations Found
Layout: work/pnr/out/uart_sram.gds
```

| File in `work/pnr/out` | Used for |
|---|---|
| `uart_sram.gds` | the layout, for DRC and LVS |
| `uart_sram.v` | gate-level simulation |
| `uart_sram.sdf` | delays for that simulation |
| `uart_sram_pg.v` | the netlist with power pins, for LVS |
| `uart_sram.spef` | wire data for PrimeTime |
| `uart_sram.def` | the layout for other place and route tools |

`scripts/innovus/open.sh 3_cts` opens a saved step of this run. The steps are `1_power`, `2_place`, `3_cts` and `4_route`.

## Exercises

1. Which check finds each of these: a wire that is too narrow, a flip-flop without a clock wire, two wires that are too close, a RAM without power?
2. A colleague says "DRC is clean, so the layout is right." What do you answer?

<details>
<summary>Answers</summary>

1. DRC, connectivity, DRC. For the RAM without power, none of them. You have to ask for the supply net of the RAM as in [guide 3](03_power.md), or wait for LVS.
2. An empty chip is DRC clean too. DRC says that the shapes can be manufactured. Connectivity and LVS say whether it is the right circuit, and timing says whether it is fast enough.

</details>

Next: [experiments](08_experiments.md)
