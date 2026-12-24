# Session 2: The files

After this session you can open every file that Innovus reads, find the number you are looking for, and calculate the delay of a gate by hand.

> **Before you start:** in a new terminal, type `cd ~/WORKSPACE/backend_design` and `source scripts/setup/env.sh`.

Most problems in a backend flow don't come from the tool. They come from a wrong or missing input file, and the tool then works for hours on the wrong thing. So this session is about reading.

![Five kinds of files go into Innovus](images/files.svg)

*Fig. 1. What goes in and what comes out. Two files describe our design, the other three come from the factory.*

## 1. The netlist

Our circuit is called `dot4`. It multiplies two lists of signed bytes and adds up the products, which is what a neural network does most of the time. Each list is in its own RAM. The Verilog code is in `design/dot4/rtl/dot4.v`, if you want to see it. The backend starts one step later, with the gates.

Look at one gate and at one RAM in the netlist:

```bash
grep -m1 -A1 "nand2_1" design/dot4/dot4.v
grep -A7 "u_ram_x(" design/dot4/dot4.v
```

The first line begins with `sky130_fd_sc_hd__nand2_1 g2948__4319(.A (wr_full), .B (full_sel), .Y`. It says three things: the type of the cell, the name of this one, and the net at each pin. The type has a system, too. `sky130_fd_sc_hd` is the library ("hd" for high density), `nand2` is the function, and `_1` is the strength. A `nand2_4` does the same with transistors that are four times as wide.

Count the cells of each type, the most frequent first:

```bash
grep -oE "^ +sky130_[a-z0-9_]+" design/dot4/dot4.v | sort | uniq -c | sort -rn | head -5
```

```
    196   sky130_fd_sc_hd__nand2_1
    192   sky130_fd_sc_hd__fa_1
    148   sky130_fd_sc_hd__dfrtp_1
    142   sky130_fd_sc_hd__dfxtp_1
    122   sky130_fd_sc_hd__and2_1
```

`fa` is a full adder, and there are many of them because of the four multipliers. `dfrtp` and `dfxtp` are flip-flops, with and without a reset.

There is nothing about places in this file. All of these cells could be anywhere.

## 2. LEF: the outline of a cell

To place a cell, the tool has to know how large it is. To connect it, it has to know where the pins are. Everything else in the cell doesn't matter at this point, and leaving it out makes the tool much faster. This short version of a cell is in the *LEF* file. Show the NAND gate:

```bash
grep -A48 "MACRO sky130_fd_sc_hd__nand2_1$" $SC/lef/sky130_fd_sc_hd.lef
```

```
MACRO sky130_fd_sc_hd__nand2_1
  CLASS CORE ;
  SIZE 1.380 BY 2.720 ;
  SITE unithd ;
  PIN A
    DIRECTION INPUT ;
    USE SIGNAL ;
    ANTENNAGATEAREA 0.247500 ;
    PORT
      LAYER li1 ;
        RECT 0.940 1.075 1.275 1.325 ;
    END
  END A
```

(We left out a few lines.) The cell is 1.38 um wide and 2.72 um high. Pin A is a rectangle on the layer `li1`, given by two corners. All lengths are in um, measured from the lower left corner of the cell.

![The NAND gate as LEF and as GDS](images/lef_view.svg)

*Fig. 2. The same cell twice. In the LEF (a) there are only the outline and the pins. The transistors are in the GDS file (b), which we add at the very end.*

All cells of the library are 2.72 um high. This is why they can stand in rows and share the supply wires at their upper and lower edges. The RAM is in a LEF file of its own:

```bash
grep -m1 SIZE $SRAM/lef/$RAM_NAME.lef
```

It says 479.78 by 397.5 um. One RAM is as large as 50,000 NAND gates, so it will decide how our chip looks.

## 3. The technology LEF: layers and rules

A second LEF describes the wires. Look at the first metal layer:

```bash
grep -A32 "^LAYER met1$" $SC/techlef/sky130_fd_sc_hd__nom.tlef
```

| Line | Meaning |
|---|---|
| `DIRECTION HORIZONTAL` | wires on this layer normally go from left to right |
| `PITCH 0.34` | distance from the middle of one wire to the middle of the next |
| `WIDTH 0.14` | the narrowest wire |
| `SPACINGTABLE` ... `WIDTH 0 0.14`, `WIDTH 3 0.28` | the smallest gap: 0.14 um, or 0.28 um next to a wire of 3 um or more |
| `AREA 0.083` | the smallest shape, in square um |
| `RESISTANCE RPERSQ 0.125` | the resistance of a square piece, in ohm |

![Six layers of wires, and their directions](images/metal_stack.svg)

*Fig. 3. (a) A cut through the layers. Vias connect one layer with the next. (b) Neighbouring layers go in different directions, so wires can cross.*

Do the same for the other layers and fill in this table yourself, before you open ours. You will need it in sessions 8 and 9.

<details>
<summary>The table</summary>

| Layer | Direction | Pitch, um | Smallest width, um | Ohm per square | Used for |
|---|---|---|---|---|---|
| `li1` | vertical | 0.46 | 0.17 | 12.8 | inside the cells |
| `met1` | horizontal | 0.34 | 0.14 | 0.125 | supply rails, short wires |
| `met2` | vertical | 0.46 | 0.14 | 0.125 | signals |
| `met3` | horizontal | 0.68 | 0.30 | 0.047 | signals, long distances |
| `met4` | vertical | 0.92 | 0.30 | 0.047 | supply, long distances |
| `met5` | horizontal | 3.40 | 1.60 | 0.0285 | supply |

</details>

The resistance of a wire is its number of squares times the resistance of one square. A wire on `met1`, 100 um long and 0.14 um wide, has 100 / 0.14 = 714 squares, which makes 89 ohm. The same length on `li1` with 0.17 um has 7500 ohm. That's why nobody uses `li1` for more than a few um.

## 4. LIB: the delay of a cell

How long does a gate need? It depends on two things: how steep the signal at the input is, and how much capacitance the output has to charge.

![A gate, a wire, and the next gate](images/stage_delay.svg)

*Fig. 4. The gate `U1` has to charge the wire and the input of `U2`. The delay of the wire itself is counted separately.*

The *LIB* file has a table for each path through a cell. This is the NAND gate from A to a falling Y, for slow transistors in the cold (the file `ss_n40C_1v60`, more about the names below). The times are in ns and the loads in pF:

| input rises in | 0.0005 pF | 0.0014 | 0.0041 | 0.0117 | 0.0335 |
|---|---|---|---|---|---|
| 0.010 ns | 0.033 | 0.041 | 0.064 | 0.127 | 0.310 |
| 0.028 | 0.041 | 0.049 | 0.071 | 0.136 | 0.319 |
| 0.079 | 0.064 | 0.073 | 0.096 | 0.160 | 0.342 |
| 0.224 | 0.116 | 0.130 | 0.163 | 0.229 | 0.411 |
| 0.630 | 0.215 | 0.243 | 0.303 | 0.411 | 0.609 |

Suppose the input needs 0.079 ns to rise. The gate has to drive a wire of 20 um and the inputs of three other NAND gates. How long does it take?

1. A wire has about 0.15 fF per um if it's alone, so 20 um are 3.0 fF.
2. The LIB says that one input of a NAND gate has 2.2 fF. Three of them have 6.6 fF.
3. Together, that's 9.6 fF or 0.0096 pF. This is between the columns 0.0041 and 0.0117.
4. The row for 0.079 ns gives 0.096 and 0.160 ns. Our load is (0.0096 - 0.0041) / (0.0117 - 0.0041) = 72% of the way, so the delay is 0.096 + 0.72 · 0.064 = **0.142 ns**.

The tool does exactly this for every gate, millions of times. Now you know where its numbers come from, and also what makes a circuit slow: long wires, many receivers, and lazy edges.

> **Guess first:** the wire becomes ten times as long, 200 um. How much longer does the gate need?

<details>
<summary>Answer</summary>

The wire alone has 30 fF now, together with the inputs 36.6 fF. This is just past the last column of our table, so the delay is about 0.37 ns, more than two and a half times as much. In a layout, the distance between two cells matters more than the cells themselves.

</details>

### Corners

There are 18 LIB files for the same cells. Look at their names:

```bash
ls $SC/lib
```

A chip has to work when the transistors turned out slow and the battery is nearly empty, and also when they turned out fast on a cold day. Each combination is a *corner*. `ss_n40C_1v60` means slow transistors, minus 40 degrees, 1.60 V. We use three of them:

| Corner | NAND delay for our example | What we check with it |
|---|---|---|
| `ss_100C_1v60` | 0.18 ns | is the longest path fast enough? |
| `ss_n40C_1v60` | 0.14 ns | the same |
| `ff_n40C_1v95` | 0.06 ns | is the shortest path slow enough? |

For a falling output, the hot corner is slower. For a rising one it's the other way round: there the cold corner needs 0.21 ns and the hot one 0.16 ns. At a low voltage, the cold makes some transistors weaker. So nobody can say in advance which corner is the slow one for a long path, and we check both.

## 5. SDC: how fast it must be

You wrote such a file at the end of the RTL course. Ours is short:

```bash
cat design/dot4/dot4.sdc
```

It defines the clock, the time that the neighbours need outside of our block, and what is connected to the pins. In the backend, nobody can check whether these numbers are right. The tool believes them.

## 6. The wires: a capacitance table

The LEF knows the resistance of a wire, but the capacitance depends on the neighbours. Two wires that run side by side for a long time form a capacitor. For this, Innovus reads a *cap table*. There is none for SKY130, so we calculated one. Our script writes down the height and the thickness of each layer, and a program in Innovus calculates the electric field for thousands of arrangements:

```bash
grep -A12 "^M3$" scripts/flow/sky130.captbl
```

This is `met2`. Innovus counts `li1` as the first layer, so `M3` is `met2`. Each line is one combination of width and space. `Ctot` is the whole capacitance of 1 um of wire, `Cc` the part to one neighbour. At the smallest space, 0.14 um, a wire has almost twice as much capacitance as when it's alone. You will meet this again in session 16.

> **Good to know:** we described everything between the wires as one material. The real chip has thin layers of other materials in between. Our table is good enough to learn with, but a factory gives its customers a measured one.

## Exercise 1: find it in the files

**What to do.** Answer these questions with `grep` in the files of this session.

1. How wide is a flip-flop `sky130_fd_sc_hd__dfrtp_1`?
2. On which layer are the data pins of the RAM, and on which edge?
3. What is the largest load that a `nand2_1` may drive in the corner `ss_n40C_1v60`?
4. What is the smallest space between two wires on `met3`?

**Run.** No script, only `grep` with `-A` for more lines.

**Done when** you have four numbers with a unit.

<details>
<summary>Hint</summary>

Questions 1 and 2: the LEF files, look for `MACRO` and `PIN dout0[0]`. Question 3: `max_capacitance` in the LIB. Question 4: the technology LEF.

</details>

<details>
<summary>Solution</summary>

1. 9.20 um, 20 sites of 0.46 um.
2. On `met4`, at y = 0 to 1.06 um. That's the lower edge.
3. 0.0797 pF.
4. 0.30 um, or 0.40 um next to a wire of 3 um or more.

</details>

## Exercise 2: a stronger gate

**What to do.** Your NAND gate has to drive 0.0335 pF, and the input needs 0.079 ns. The table says 0.342 ns, which is too slow. Find out what a `nand2_4` would do, and what it costs.

**Before you write:** a stronger gate has wider transistors. What happens to its own input capacitance?

**Run.** Search for `cell ("sky130_fd_sc_hd__nand2_4")` in the LIB file `ss_n40C_1v60` with an editor. You need `area`, `capacitance` of pin A, and the table `cell_fall`.

**Done when** you can say how much faster it is, how much larger, and who pays for it.

<details>
<summary>Solution</summary>

The delay is between the columns 0.0204 (0.108 ns) and 0.0704 pF (0.223 ns), which gives 0.138 ns. That's 2.5 times as fast. The cell has 11.3 square um instead of 3.8, three times as much. Its input has 7.9 fF instead of 2.2. The gate in front of it has to drive that, and becomes slower. So a stronger cell only helps if the load behind it is large. In session 11 you will watch Innovus make this decision a few hundred times.

</details>

## What to remember

- Netlist: which gates. SDC: how fast. LEF: size and pins. LIB: delay. Cap table: wires.
- The delay of a gate comes from a table with the input edge and the load.
- Long wires cost more than gates.
- A corner is a combination of transistors, voltage and temperature. Setup has two slow ones here.

Next: [Session 3, your first hour in Innovus](03_innovus.md)
