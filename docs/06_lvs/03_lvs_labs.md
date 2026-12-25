# Session 25: Five faulty chips

After this session you have found five mistakes in a block with 1600 cells, with nothing but the LVS report and the layout.

> **Before you start:** in a new terminal, type `cd ~/WORKSPACE/backend_design` and `source scripts/setup/env.sh`. You need the run `first` from session 1.

This session is one long exercise. Take your time. In a real project, people spend days with LVS errors, and what makes the difference isn't the tool. It's the order in which you look.

## 1. The routine

1. **Count.** Compare the numbers of nets and devices with the table from session 23.

   ```bash
   lvs.sh show lvs1
   ```

2. **Count the types.** Do this also when the numbers of devices are equal.

   ```bash
   lvs.sh count lvs1
   ```

3. **Look at the nets without a partner.** Search for a name you know. The left side is the layout, where nets have names like `buf_2_7/X` (the pin X of buffer number 7). The right side is the netlist with the real names.
4. **Go to the place.** Open the finished run in Innovus and select the net from the netlist:

   ```tcl
   deselectAll
   selectNet NAME
   zoomSelected
   ```

   Now you know where to look in the faulty layout. Open that one in KLayout, `view.sh work/labs/lvs1.gds`, and go to the same coordinates. The position of the mouse is shown at the bottom right.
5. **Say what the repair is.**

## 2. The first one together

```bash
lab.sh lvs1
lvs.sh work/labs/lvs1.gds work/labs/lvs1.v dot4
lvs.sh show lvs1
```

```
LAYOUT                                       NETLIST
Number of devices: 1622                      Number of devices: 1622
Number of nets: 2001 **Mismatch**            Number of nets: 2000 **Mismatch**

Nets without a partner: 2
  Net: RAM_0/a                               Net: FE_OFN113_a_x_5
    RAM/addr0[                                 buf_2/X = 1
                                               RAM/addr0[
  Net: buf_2_7/X                             (no matching net)
    buf_2/X = 1

Netlists do not match.
```

(Your layout may have the mistake in another net.) The layout has one net more, so it's an open. The net `FE_OFN113_a_x_5` should go from the output of a buffer to an address pin of the RAM. In the layout there are two pieces: one has only the RAM pin, and the other one only the output of the buffer. Something between them is missing.

![The missing piece](images/lvs1_gap.png)

*Fig. 1. The gap in the `met2` wire.*

`lab.sh answer lvs1` prints the place, so that you can check.

## 3. Your turn

Do the other four in the same way: `lvs2`, `lvs3`, `lvs4`, `lvs5`. For each one, write down:

- the kind of mistake, after looking at nothing but the counts
- the name of the net or cell
- the coordinates
- the repair

**Rules.** Use `lab.sh answer` only when you have an answer of your own.

> **Guess first:** in `lvs3`, `lvs4` and `lvs5`, we didn't change the layout. We changed the netlist. Can the LVS know which side is wrong?

<details>
<summary>Answer to the question</summary>

No. It only sees that the two sides are different. Which one is right, you have to decide. If somebody made an ECO in the layout and forgot the netlist, the layout is right.

</details>

<details>
<summary>Hint for lvs2</summary>

The netlist has the net `a_x[2]`, and the layout has nothing like it. Where did it go? If two nets touch, one of them disappears. Follow `a_x[2]` in Innovus and look for a neighbour that comes close.

</details>

<details>
<summary>Answer: lvs2</summary>

1999 nets instead of 2000: a short. The net `a_x[2]` is connected to a neighbouring wire by a small piece of `met2`. This piece follows all design rules, so the DRC is clean. The repair: remove the piece.

You could also look at nets that have more connections in the layout than in the netlist. The partner of the short is one of them.

</details>

<details>
<summary>Answer: lvs3</summary>

The numbers of devices and nets are equal on both sides, but they are 2477 and 2285, not 1622 and 2000. If the types don't match, Netgen opens these cells and counts their transistors. `lvs.sh count lvs3` helps:

```
sky130_fd_sc_hd__nand2_1	layout 201	netlist 200
sky130_fd_sc_hd__nor2_1	layout 84	netlist 85
```

One cell is a NAND gate in the layout and a NOR gate in the netlist. Its name in the netlist is in the report: `mul_76_30_g1005__9945`. This is part of a multiplier (`mul`), so the circuit would sometimes calculate wrong results.

The repair depends on which side is right. Look at the netlist of Innovus from the same run. If it has a NAND gate there, somebody changed the file that you compared with.

</details>

<details>
<summary>Answer: lvs4</summary>

All counts are equal, and the types too. So two connections are exchanged. The report shows four nets without a partner, and they belong together:

```
  Net: buf_2_10/A                            Net: a_x[2]
  Net: buf_2_7/A                             Net: a_x[5]
```

The address bits 2 and 5 of the RAM `u_ram_x` are exchanged.

This mistake is special. If you write to the RAM and read from it again with the same exchanged address, you get the right data back. A simple test of the RAM would pass. It only fails when somebody else, for example a test program, looks at the contents in order.

</details>

<details>
<summary>Answer: lvs5</summary>

The report is horrible: 1640 nets without a partner and 708 devices, for a single mistake. Don't read them. The count is enough:

```
sky130_fd_sc_hd__clkbuf_8	layout 14	netlist 13
```

One `clkbuf_8` is missing in the netlist. It's a buffer of the clock tree, so a whole group of flip-flops has lost its clock there. When Netgen compares the groups of nets, this difference spreads to everything behind these flip-flops.

The first mistakes in a long list are rarely the reason. If a list is very long, look for the one thing that explains all of it.

</details>

## What to remember

- Count nets and devices first, then types, and only then look at single nets.
- The LVS can't say which side is wrong.
- A long list of mismatches often has one reason. Clocks and supplies are good candidates.

Next: [Session 26, your own block](../07_project/01_your_block.md)
