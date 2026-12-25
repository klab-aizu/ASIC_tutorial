# Session 5: how your code becomes LUTs

In the RTL course you learned to write code that works. After this session you can also say roughly how big it is, before Vivado tells you. And you see how one unnecessary line can make a circuit many times bigger.

> **Before you start:** you know what a LUT is ([session 1](../01_getting_started/01_inside_the_fpga.md)). You need only Vivado and no board. The files are in `labs/05_luts`.

## Why this is different from an ASIC

On an ASIC, the synthesis chooses from hundreds of cells, small and big ones. A smaller formula gives a smaller circuit.

On our FPGA nearly everything goes into LUTs with 6 inputs. An AND gate with 2 inputs takes a LUT. So does the worst formula that you can think of, as long as it has only 6 inputs. **Count the inputs, and not the gates.**

Around the LUTs there are some extra parts, and they cost nothing if you don't use them: small multiplexers, a fast line for the carry of an adder, and the memory in the LUT itself. We look at all three.

## Step 1: a project for part B

1. Create a new project with the name `fit` in your folder `work`, an RTL project for the KV260, as in session 1.
2. Add the four files `mux.sv`, `add.sv`, `delay.sv` and `delay_rst.sv` from `labs/05_luts`. You need no constraints.

The four modules have nothing to do with each other. We always take one of them as the top. To change it, click the module in *Sources* with the right mouse button (1) and choose **Set as Top** (2).

![Choose the top module](images/top.png)

*Fig. 1. The top module has bold letters and three small squares.*

## Step 2: a multiplexer

```systemverilog
module mux #(
  parameter N = 16
) (
  input  logic [N-1:0]         d,
  input  logic [$clog2(N)-1:0] sel,
  output logic                 y
);
  assign y = d[sel];
endmodule
```

**Guess first:** how many LUTs does it need for N = 16? Count the inputs: 16 for the data and 4 for `sel`.

1. Set `mux` as top, and click **Run Synthesis**. When it is ready, choose **Open Synthesized Design**.
2. Click **Schematic** in the Flow Navigator, below *Open Synthesized Design*.
3. Click the button *Maximize* at the top right of the schematic to see more of it.

![The multiplexer in LUTs](images/mux.png)

*Fig. 2. Four LUTs, and three small multiplexers behind them.*

One LUT has 6 inputs. That is just enough for 4 data bits and 2 bits of `sel`. So four LUTs make four groups. Then the special multiplexers F7 and F8 in the slice choose one of the groups:

![A multiplexer for 16 bits](images/mux16.svg)

*Fig. 3. The same circuit, drawn by hand.*

F7 and F8 are already on the chip, next to the LUTs, and they are fast. You saw them in session 1, in the picture of the slice.

4. Change `N` in `mux.sv` to 4, save, and run the synthesis again. Look at the column **LUT** in the tab *Design Runs* (you may have to scroll to the right). Then try 32 and 64. F7, F8 and, later, CARRY8 are not in this tab. For them, open the synthesized design and click **Report Utilization** in the Flow Navigator.

| N | LUTs | F7 | F8 |
|---|---|---|---|
| 4 | 1 | 0 | 0 |
| 8 | 2 | 1 | 0 |
| 16 | 4 | 2 | 1 |
| 32 | 9 | 4 | 0 |
| 64 | 17 | 8 | 4 |
| 128 | 34 | 17 | 8 |

So a multiplexer needs about **N / 4 LUTs for each bit**. That is for one bit only! If you choose between 32 numbers with 32 bits each, it is 32 times as much: about 290 LUTs. Big multiplexers are expensive on an FPGA. This is one of the reasons why we put many numbers into a memory and not into registers (session 7).

Don't expect to guess the last LUT. For N = 32, Vivado took one more LUT and no F8. It has its own rules, and they change with the version. You want to know if it is 10 or 1000.

## Step 3: an adder

`add.sv` is `sum = a + b` with 32 bits.

**Guess first:** the highest bit of the sum depends on all 64 inputs. How many LUTs does the whole adder need?

1. Change `W` to 16, so that the picture is not too big. Set `add` as top and run the synthesis.
2. Open the schematic.

![An adder with its carry chain](images/add.png)

*Fig. 4. One LUT for each bit, and the carry goes through the two blocks CARRY8.*

The LUT of bit 3 looks only at `a[3]` and `b[3]`. The carry from the bits below comes over the **carry chain**, a fast wire that goes up through the slices. The block `CARRY8` handles 8 bits.

| W | LUTs | CARRY8 |
|---|---|---|
| 8 | 8 | 0 |
| 16 | 16 | 2 |
| 32 | 32 | 4 |
| 64 | 64 | 8 |

So an adder needs **one LUT for each bit**. The same is true for a subtraction, for a counter, and for comparisons with `<`, because all of them use the carry. For 8 bits Vivado thinks that it is better without the chain.

In the RTL course you may have learned about faster adders, such as carry lookahead. Don't build them on an FPGA. You would leave the fast carry chain and use slow normal wires. Write `+`.

## Step 4: a delay line

`delay.sv` gives back its input after 32 cycles. It is a shift register with 32 flip-flops:

```systemverilog
  always_ff @(posedge clk)
    line <= {line[N-2:0], d};
```

`delay_rst.sv` is the same with a reset:

```systemverilog
  always_ff @(posedge clk)
    if (!rst_n) line <= 0;
    else        line <= {line[N-2:0], d};
```

**Guess first:** how many flip-flops does each of them need?

1. Set `delay` as top, run the synthesis, and open the schematic.

![The delay line has almost disappeared](images/delay.png)

*Fig. 5. 32 cycles of delay in one LUT and two flip-flops.*

2. Now do the same with `delay_rst`, and compare the numbers in *Design Runs*.

![The numbers in Design Runs](images/runs.png)

*Fig. 6. `delay_rst` with 32 bits: 32 flip-flops.*

| N | without reset | with reset |
|---|---|---|
| 32 | 1 LUT, 2 flip-flops | 32 flip-flops |
| 128 | 4 LUTs, 2 flip-flops | 128 flip-flops |

A LUT is a small memory with 64 bits. In half of the slices, the LUTs can also work as a shift register with 32 bits. Vivado calls this block **SRL** (shift register LUT).

![A shift register in flip-flops and in a LUT](images/srl.svg)

*Fig. 7. The memory of a LUT has no wire for a reset.*

But this memory has no reset. If your code wants all bits to be 0 after a reset, Vivado takes real flip-flops. So the reset makes the circuit bigger, even if nobody needs it.

> **The rule for resets on an FPGA:** reset what controls the circuit, such as states, counters and valid bits. Don't reset the data. Nobody looks at data as long as the valid bit is 0.

There is a second reason. After the bitstream is loaded, all flip-flops of an FPGA have a known value, normally 0. On an ASIC they start with a random value.

## When something goes wrong

| You see | Reason | What to do |
|---|---|---|
| the numbers don't change after an edit | you look at the old result | save the file, run the synthesis again, and click **Reload** in the yellow line |
| the schematic shows many small blocks `IBUF` | these are the pins of the chip, because our small module is the top | nothing, they don't count as LUTs |
| Vivado asks whether it should save the top or the parameter | you have changed the project | **OK** |

## Exercises

### Exercise 1: count (on paper, then in Vivado)

**What to do.** Guess the number of LUTs for each line, and write it down. All signals are inputs or outputs of a small module.

| | Code | Your guess |
|---|---|---|
| a | `y = (a & b) \| (c ^ d);` with 1 bit each | |
| b | the same with 8 bits each | |
| c | `y = (a == b);` with 3 bits each | |
| d | `y = (a == b);` with 32 bits each | |
| e | `y = s ? a + b : a - b;` with 16 bits each | |
| f | `y = s ? a + b : c + d;` with 16 bits each | |

Then write each line into a small module, add it to the project, and check it. To make a new file, click **Add Sources**, choose *Add or create design sources*, and click **Create File**. Take *SystemVerilog* as the type and give it a name. Vivado asks for the ports in a window. Click **OK** and **Yes** there without filling in anything, and write the file yourself. This is line b:

```systemverilog
module line_b (
  input  logic [7:0] a, b, c, d,
  output logic [7:0] y
);
  assign y = (a & b) | (c ^ d);
endmodule
```

**Done when** you have both numbers for each line, and you can explain the differences.

<details>
<summary>Solution</summary>

| | LUTs | Why |
|---|---|---|
| a | 1 | 4 inputs |
| b | 8 | 4 inputs for each bit |
| c | 1 | 6 inputs, it just fits |
| d | 11 | 64 inputs. Each LUT compares 3 bits of both numbers (11 x 3 = 33), and the carry chain collects the answers |
| e | 16 | the adder has 2 inputs for each bit, so `s` fits into the same LUT |
| f | 16 | `a`, `b`, `c`, `d` and `s` are 5 inputs for each bit, so the choice still fits in front of the adder |

Did you say 32 or more for f? The code has two `+`, but Vivado makes only one adder. It first chooses the inputs and then adds them.

</details>

### Exercise 2: repair a delay line

**What to do.** `labs/05_luts/ex/delay_valid.sv` was written for an ASIC. It delays 8-bit numbers by 256 cycles, and each flip-flop has an asynchronous reset. After a reset, `q` must be 0 until the first new number arrives at the end.

That should be 256 x 8 = 2048 flip-flops. But Vivado is smart here: it puts the numbers into SRLs, and builds one extra line of 256 flip-flops, which remembers where the new numbers are. You can do this much better.

Keep the behavior. The testbench checks it.

| | LUTs | Flip-flops |
|---|---|---|
| now | 69 | 271 |
| your goal | not more than 100 | not more than 30 |

**Rules.**

- The ports stay the same.
- After the reset, `q` is 0 for as long as before. Old numbers from before the reset must not come out.

**Before you write**, think: how can you know that the number at the end of the line is a new one, if the line itself has no reset?

**File:** `labs/05_luts/ex/delay_valid.sv`

**Run:** add `delay_valid.sv` as a design source and `tb_delay_valid.sv` as a simulation source. Simulate it first, with **Run All**. It must say `RESULT: PASS`, also before your change. Then set `delay_valid` as top and run the synthesis.

**Done when** the testbench says `RESULT: PASS` and the size is below the goal.

<details>
<summary>Hint 1</summary>

Leave the line without a reset, and count the new numbers.

</details>

<details>
<summary>Hint 2</summary>

The counter stops at N. Until then, the output is 0.

</details>

<details>
<summary>Solution</summary>

```systemverilog
module delay_valid #(
  parameter N = 256
) (
  input  logic       clk, rst_n,
  input  logic [7:0] d,
  output logic [7:0] q
);
  logic [7:0]         line [N];
  logic [$clog2(N):0] count;        // how many new numbers are in the line, up to N

  always_ff @(posedge clk) begin    // no reset here
    line[0] <= d;
    for (int i = 1; i < N; i++) line[i] <= line[i-1];
  end

  always_ff @(posedge clk)
    if (!rst_n)          count <= 0;
    else if (count != N) count <= count + 1;

  assign q = (count == N) ? line[N-1] : 0;
endmodule
```

It needs 81 LUTs and 25 flip-flops. Only the counter has a reset. The old numbers are still in the line, but nobody can see them.

</details>

## What to remember

- Count the inputs. Up to 6 inputs fit into one LUT.
- A multiplexer needs about N / 4 LUTs for each bit, and an adder 1 LUT for each bit.
- A shift register without a reset is almost free. With a reset it needs a flip-flop for each bit.
- Reset the control, and not the data.

In [session 6](06_dsp.md) you multiply. LUTs are bad at this, but the chip has something better.
