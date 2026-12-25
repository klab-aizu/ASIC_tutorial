# Session 15: Routing

After this session you know how the wires are made, you can follow one net from beginning to end, and you can break a wire and let Innovus find and repair the damage.

> **Before you start:** in a new terminal, type `cd ~/WORKSPACE/backend_design` and `source scripts/setup/env.sh`. You need the run `first` from session 1.

All gates have a place now, and the clock has its tree. The other 2000 nets are still only a plan. Routing turns them into real metal.

## 1. Two steps

![Global and detailed routing](images/routing_steps.svg)

*Fig. 1. (a) The global router chooses the squares that a net goes through. (b) The detailed router puts every wire on a track.*

**Global routing** divides the block into squares, as in session 10, and decides for each net which squares it crosses. This is fast and doesn't look at design rules.

**Detailed routing** then puts each wire on an exact track, places the vias, and obeys the rules of the technology LEF. At first it makes mistakes on purpose, for example two wires on the same track. Then it repairs them, one round after the other.

You can watch this in the log:

```bash
grep -E "Complete .* Routing|number of violations|optimization iteration" work/pnr/first/run.out | head -12
```

```
#   number of violations = 0
#Complete Detail Routing.
#Complete Global Routing.
#   number of violations = 0
#   number of violations = 0
#Complete Detail Routing.
#Complete Global Routing.
#   number of violations = 7
#start 1st optimization iteration ...
#   number of violations = 6
#start 2nd optimization iteration ...
#   number of violations = 0
```

The first two rounds are the clock nets, which are routed before all others so that they get the best tracks. In the third round come all other nets. There are 7 violations after the first try, then 6, then 0. Our block is easy. In a difficult one, the number begins with thousands, and if it stops falling, the router has lost. You can't repair that with more rounds. Go back to the placement or the floorplan.

## 2. Where are the wires?

```bash
grep -A12 "Routing Statistics" work/pnr/first/run.out | tail -13
```

| Layer | Wire, um | Vias to the next layer |
|---|---|---|
| `li1` | 0 | 5029 |
| `met1` | 17,105 | 4991 |
| `met2` | 21,668 | 713 |
| `met3` | 10,752 | 236 |
| `met4` | 3,576 | 44 |
| `met5` | 374 | 0 |

> **Guess first:** `met4` has a third of the resistance of `met2`. Why does the router put so little on it?

<details>
<summary>Answer</summary>

To get up from `met2` to `met4` and down again, a net needs four more vias, and each of them has a few ohm. That pays off only for long distances. Our gates are close together, so most nets stay on `met1` and `met2`. The router uses the upper layers for the wires to the RAMs, whose pins are up there anyway.

</details>

## 3. Follow one net

```bash
pnr.sh open first
```

The net `FE_OFN113_a_x_5` is a bit of the address of the RAM `u_ram_x`. (The name comes from Innovus, so your run may have another one. `dbGet top.nets.name *a_x*` lists all nets of this address. Take one of them, and use its name in all commands below.) Select it and zoom to it:

```tcl
deselectAll
selectNet FE_OFN113_a_x_5
zoomSelected
```

![One net from the gate to the RAM](images/one_net.png)

*Fig. 2. The address bit from a buffer to its RAM pin.*

1. Click on a part of the net and press `q`. You see the layer, the width and the length.
2. Go from one end to the other, and write down the order of the layers.
3. Make a list of the wire pieces with a command:

   ```tcl
   foreach w [dbGet [dbGet top.nets.name FE_OFN113_a_x_5 -p].wires] { puts "[dbGet $w.layer.name] [dbGet $w.length]" }
   ```

## 4. Break it

Delete one piece of wire and see who notices. In the same window:

```tcl
set w [lindex [dbGet [dbGet top.nets.name FE_OFN113_a_x_5 -p].wires] 1]
deselectAll
select_obj $w
deleteSelectedFromFPlan
verifyConnectivity -net FE_OFN113_a_x_5
```

`verifyConnectivity` reports an open net.

![An open and a short](images/open_short.svg)

*Fig. 3. The two errors that a wire can have. (a) An open: a piece is missing. (b) A short: two nets touch.*

Now repair it:

```tcl
ecoRoute
verifyConnectivity -net FE_OFN113_a_x_5
exit
```

`ecoRoute` looks for nets that aren't complete, and routes only these. All others stay as they are.

> **Guess first:** which check finds a short: the DRC, the connectivity check, or both?

<details>
<summary>Answer</summary>

`verify_drc` finds it, as a violation of the type `Short`. `verifyConnectivity` looks at each net on its own and sees that everything is connected, so it doesn't notice. That's why you always run both.

</details>

## Exercise: fewer layers

**What to do.** Each layer costs money in the factory. Find out whether our block also works with three metal layers for the signals.

**Rules.** `TOP_LAYER=met3` limits the signals. The power grid keeps `met4` and `met5`.

**Before you run it, guess:** the pins of the RAM are on `met4`. What will happen?

**Run.** This takes several times longer than usual, up to 20 minutes on a busy server, because the router tries again and again.

```bash
pnr.sh run met3 from=first:3 TOP_LAYER=met3
pnr.sh table again3 met3
```

**Done when** you know whether it works, and where the wires went.

<details>
<summary>Solution</summary>

```
run               setup ns   hold ns density %     wire um   cells    DRC
again3               0.077     0.145    77.025  52452.3100    1606      0
met3                 0.005     0.116    77.053  53983.3200    1621    222
```

(`again3` is the unchanged run from session 10.)

It doesn't work: 222 DRC violations. Open the run and look at some of them with the violation browser. They are all around the RAMs. A typical one is a `Metal Short` between a wire on `met3` and the blockage of the RAM on `met3`.

The pins of the RAM are on `met4`, and the area around them is blocked on the lower layers. The router may not use `met4`, so it tries to come from below, through the blockage.

The logic itself would be fine with three layers. The RAM decides how many layers you need. If you wanted to save them, you'd need a RAM with other pins.

</details>

## What to remember

- First the squares, then the tracks.
- Watch the number of violations from round to round. It has to fall quickly.
- An open is found by the connectivity check, a short by the DRC.
- `ecoRoute` repairs only what's incomplete.

Next: [Session 16, wires that disturb each other](02_crosstalk.md)
