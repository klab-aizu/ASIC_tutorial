# Session 3: from code to gates

After this session you can read the area and the delay of a design, find its slowest path, and decide whether to fix something in the code or leave it to the tool.

So far we talked about adders and multiplexers. A factory doesn't make those from your description. It offers a few hundred small cells, such as a NAND with two inputs or a flip-flop, and synthesis builds your circuit from them.

![From code to cells](images/synthesis_steps.svg)

*Fig. 1. Synthesis reads the code, turns it into units such as an adder, and builds each unit from cells of the library. The time limit decides which cells it takes.*

## The smallest useful example

`labs/03_first_synthesis/fulladd4.sv` adds two 4-bit numbers:

```systemverilog
module fulladd4 (
  input  logic [3:0] a, b,
  output logic [4:0] s
);
  assign s = a + b;
endmodule
```

```bash
scripts/synth.sh labs/03_first_synthesis/fulladd4.sv
```

```
design             param    limit ns   area um2   delay ns   cells    FFs
fulladd4           -              10         73       3.29       4      0
```

Four cells for four bits. The list of them is in `work/synth/fulladd4_10/gates.rpt`:

```
         Gate          Instances   Area
------------------------------------------
sky130_fd_sc_hd__fa_1          3  60.058
sky130_fd_sc_hd__ha_1          1  12.512
------------------------------------------
total                          4  72.570
```

`fa` is a full adder, `ha` a half adder. The number at the end is the strength: a `_4` has larger transistors than a `_1`, so it's faster with a long wire behind it and takes more area. To see the circuit, open the schematic with `scripts/synth.sh labs/03_first_synthesis/fulladd4.sv gui`:

![The schematic in Genus](images/adder_schematic.png)

*Fig. 2. The four cells in Genus. Each one passes its carry to the next.*

## Where the delay comes from

A gate needs time. When its input changes, some transistors have to charge or discharge the wire at the output, and only then does the next gate see the change. The report `timing.rpt` in the same folder lists the slowest way through the circuit:

```
#  Timing Point   Arc        Edge   Cell                    Delay  Arrival
#                                                            (ps)     (ps)
  b[0]            -          F      (arrival)                   0       10
  g294__4319/COUT A->COUT    F      sky130_fd_sc_hd__ha_1     402      412
  g293__6260/COUT CIN->COUT  F      sky130_fd_sc_hd__fa_1     849     1261
  g292__5107/COUT CIN->COUT  F      sky130_fd_sc_hd__fa_1     873     2134
  g291__2398/SUM  CIN->SUM   R      sky130_fd_sc_hd__fa_1    1143     3276
  s[3]            -          R      (port)                     18     3294
```

(We left out some columns.) Follow it in Fig. 3. `b[0]` goes into the half adder, its carry goes to the next cell, and so on, until the last adder produces `s[3]`. Add the delays and you get the 3.29 ns of the table.

![The slowest path through the adder](images/adder_path.svg)

*Fig. 3. The thick line is the slowest path. The other bits are ready earlier and wait.*

This is the critical path. It sets the speed of the whole circuit, and making anything else faster doesn't help.

One warning about the numbers: we use the slow corner of the library, with slow transistors at 100 °C and a low supply voltage. A typical chip is about twice as fast. A design that works in this corner works everywhere, and that's why everybody designs with it.

## The time limit

The 10 ns in the table is a limit that we give to Genus: every path has to be shorter than that. In a real design it's the time between two clock edges. Genus tries to meet it with as little area as possible, and it stops when it does. Give it several limits and watch:

```bash
scripts/synth.sh labs/03_first_synthesis/fulladd4.sv 10 1.5
```

```
design             param    limit ns   area um2   delay ns   cells    FFs
fulladd4           -              10         73       3.29       4      0
fulladd4           -             1.5         99       1.28      19      0
```

The same line of code is now 2.5 times as fast, with 19 cells and 36% more area. With enough time, four adder cells in a row are the cheapest answer. In 1.5 ns the carry can't walk through all of them, so Genus built something else.

So a design doesn't have one area and one speed. It has a curve, and the time limit picks a point on it. When somebody tells you the area of a block, ask at which clock.

## Two ways to write the same thing

Here `y` is either `a + b` or `c + d`:

![Choose and then add, or add and then choose](images/pick_or_add.svg)

*Fig. 4. (a) Two multiplexers and one adder. (b) Two adders and one multiplexer.*

Think about it before you read on. Which one is smaller? Which one is faster?

By counting, (a) saves an adder and should be smaller. In (b) `sel` arrives late in the path, after the additions, so if `sel` is a slow signal, (b) is faster. Now let's see:

```bash
scripts/synth.sh labs/03_first_synthesis/pick_then_add.sv labs/03_first_synthesis/add_then_pick.sv 10 2 1
```

```
design             param    limit ns   area um2   delay ns   cells    FFs
pick_then_add      -              10        317       5.73      41      0
pick_then_add      -               2        567       1.99     106      0
pick_then_add      -               1       1036       1.32     208      0
add_then_pick      -              10        304       5.82      35      0
add_then_pick      -               2        567       1.99     106      0
add_then_pick      -               1       1036       1.32     208      0
```

There is no difference worth mentioning. Genus saw that only one of the two sums is ever used, and shared the adder by itself. At 2 ns the two results are identical.

The last limit is too short. The delay is 1.32 ns for a limit of 1 ns, so this circuit fails, after spending three times the area on trying. When you see `delay` larger than `limit`, the tool has given up, and it's your turn.

## What the tool can't do

You don't have to write clever code for small things like this. The tool simplifies logic, shares units that are never needed together, turns chains into trees, and picks cells. It does that better than you.

It only works on the circuit you described, though. It won't:

- change what happens in which clock cycle,
- share a unit between two moments, as `sum4_time` does,
- see that your formula could be a simpler formula,
- question whether you need 32 bits.

These are the decisions that matter, and they are yours. Exercise 2 shows how much one of them is worth.

## Exercises

1. `xor_chain.sv` computes the parity of 16 bits with a loop. Each XOR waits for the one before, so there are 15 in a row, and one XOR takes about 0.2 to 0.3 ns. Estimate the delay, then synthesize it. What happened?
2. `ex/weighted.sv` computes `a * k + b * k`. It passes its test, but it's over its area budget. Change it, simulate again, then synthesize:

```bash
scripts/sim.sh labs/03_first_synthesis/ex/weighted.sv
scripts/synth.sh labs/03_first_synthesis/ex/weighted.sv
```

The last line should say `BUDGET: PASS`.

3. `ex/absdiff.sv`: compute the distance between two numbers, `|a - b|`, within 350 square microns. The obvious solution works but is slightly too large. How many subtractors do you really need?

<details>
<summary>Solutions</summary>

1. 15 times 0.25 ns would be almost 4 ns. The result is 1.34 ns with 15 cells. XOR doesn't care about the order, so Genus rearranged the chain as a tree. Every bit now passes through about four gates.

2. Multiply once:

```systemverilog
// labs/03_first_synthesis/ex/weighted.sv
module weighted (
  input  logic [7:0]  a, b, k,
  output logic [16:0] y
);
  logic [8:0] sum;
  assign sum = a + b;
  assign y   = sum * k;
endmodule
```

It goes from 3022 to 1931 square microns, 36% less. Genus would never do this for you, because for the tool these are two multipliers with different inputs. You know the distributive law, and it's the cheapest optimization there is.

3. The obvious `(a > b) ? a - b : b - a` takes 365 square microns. It's fast (3.7 ns), but we have 10 ns. One subtraction is enough. If the result is negative, turn it around by inverting all bits and adding 1:

```systemverilog
// labs/03_first_synthesis/ex/absdiff.sv
module absdiff (
  input  logic [7:0] a, b,
  output logic [7:0] y
);
  logic       a_less;
  logic [8:0] d;

  assign d      = {1'b0, a} - {1'b0, b};   // bit 8 is 1 if a < b
  assign a_less = d[8];
  assign y      = (d[7:0] ^ {8{a_less}}) + a_less;
endmodule
```

This one has 332 square microns and 9.3 ns. We gave up speed that we didn't need and got area for it. Why inverting and adding 1 changes the sign is the subject of the next session.

</details>

Next: [session 4, numbers](04_numbers.md)
