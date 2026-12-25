# How fast can it go

After this guide you know what Genus does when you ask for more speed, and what it costs.

At 50 MHz the design has almost 8 ns to spare. The script below synthesizes it again at several clock periods and prints one line for each:

```bash
scripts/genus/sweep.sh
```

It takes about two minutes. You can also choose the periods yourself, for example `scripts/genus/sweep.sh 10`.

```
period ns  slack ps   cells    area um2   slowest path (without the RAM in the area)
20         7856       448      6028       u_ram/clk0 to u_ctrl/out_reg[6]/D
6          490        451      6052       u_ctrl/state_reg[1]/CLK to u_ctrl/out_reg[5]/D
4          2          465      5837       u_rx/cnt_reg[0]/CLK to u_rx/cnt_reg[8]/D
3          3          577      6352       u_rx_idx_reg[0]/CLK to u_rx_state_reg[0]/D
2.5        -244       840      8092       u_rx_rx_data_reg[1]/CLK to u_ctrl_out_reg[23]/D
```

Before you read on, look at each column from top to bottom and try to explain what changes.

![Area and slack for the five clock periods](images/area_speed.svg)

*Fig. 1. Cell area (bars, without the RAM) and setup slack for five clock periods. At 2.5 ns the timing fails (hatched).*

## What the table shows

**The slowest path changes.** At 20 ns it is the RAM path, which has half a period. Take 1 ns off the period and it loses 0.5 ns, while a path between two flip-flops loses the full 1 ns. At 6 ns those paths have overtaken it.

**Genus stops when the timing is met.** At 4 ns and at 3 ns the slack is almost exactly zero. That doesn't mean 4 ns was the limit. Genus works until the slack isn't negative and then saves area, so a slack of 2 ps tells you only that the goal was reached.

**Speed costs area, but only near the limit.** From 20 to 3 ns the area hardly moves. At 2.5 ns the design has almost twice the cells and 34% more area than at 20 ns, and it still fails. Genus has tried larger cells, extra buffers and faster ways to add, and there is nothing left to try.

**The steps are not smooth.** The 4 ns version is smaller than the 20 ns one. Synthesis tries many options and keeps the best it found, which is not always the best there is. Don't read much into a difference of a few percent.

The instance names change too. `u_rx/idx_reg` becomes `u_rx_idx_reg` at 3 ns, because Genus has removed the border between the modules to optimize across it.

## What would you do at 2.5 ns

More effort from the tool gains little at this point. The way forward is to change the Verilog. The usual method is pipelining: put a flip-flop in the middle of the slow path, so that each half gets a full period. The result comes one cycle later, and the rest of the design has to expect that.

![One long path becomes two short ones](images/pipeline.svg)

*Fig. 2. Pipelining: (a) all logic in one clock period, (b) an additional register gives each half a full period.*

Also remember what is missing here. The RAM has no slow corner, and the wires are estimates. Leave some slack after synthesis, because placement and routing will use part of it.

## Exercises

1. In the last guide you calculated a slack of 2856 ps for the RAM path at 10 ns. Run `scripts/genus/sweep.sh 10` and compare.
2. Find the limit more exactly, with periods between 2.5 and 3 ns.
3. Compare `work/syn_sweep/20/rpt/gates.rpt` with the one in `2.5`. Which cells appear only in the fast version?

<details>
<summary>Answers</summary>

1. We got 2870 ps. The end point is now `out_reg[5]`, a neighbour of the bit we calculated, because Genus made slightly different choices. The estimate is still within 1%.
2. Try `scripts/genus/sweep.sh 2.9 2.8 2.7 2.6`. We got 1, 0, 0 and -136 ps, so the limit is between 2.7 and 2.6 ns.
3. Look for higher numbers at the end of the names, such as `_2` and `_4`, and for more inverters and buffers.

</details>

Next: [common mistakes](06_mistakes.md)
