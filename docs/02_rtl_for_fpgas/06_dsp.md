# Session 6: multiply with DSPs

A multiplier made of LUTs is big and slow. That is why our FPGA has 1248 ready multipliers on it, the DSP blocks. In this session you learn when Vivado uses them, and how to write code that fits into them, so that a calculation runs at 500 MHz.

> **Before you start:** you need the project `fit` from [session 5](05_code_to_luts.md). No board is needed. The files are in `labs/06_dsp`.

## Step 1: when does Vivado take a DSP?

`mult.sv` multiplies two signed numbers with `W` bits. It has a register before and after the multiplication.

```systemverilog
  always_ff @(posedge clk) begin
    a1 <= a;
    b1 <= b;
    p  <= a1 * b1;
  end
```

**Guess first:** in session 5, an adder with 8 bits needed about 8 LUTs. And a multiplier with 8 x 8 bits?

1. Add the four files `mult.sv`, `mult3.sv`, `mac.sv` and `mac_async.sv` from `labs/06_dsp` to the project `fit`, and `clk.xdc` as a constraint.
2. Set `mult` as top. Change `W` in the file, run the synthesis, and look at the columns **LUT** and **DSP** in *Design Runs*. Try 8, 10, 11, 18, 24 and 32.

| W | LUTs | DSPs |
|---|---|---|
| 4 | 19 | 0 |
| 8 | 70 | 0 |
| 10 | 118 | 0 |
| 11 | 0 | 1 |
| 18 | 0 | 1 |
| 19 | 1 | 1 |
| 24 | 0 | 2 |
| 32 | 47 | 4 |

You see three things:

- A small multiplier goes into LUTs, a big one into a DSP. The limit is Vivado's own decision, at about 10 bits.
- One DSP can do up to **27 x 18 bits**. For 19 x 19 bits Vivado still finds a trick with one more LUT, but soon after that you pay for a second DSP.
- A multiplier in LUTs grows fast. Twice as many bits need about four times as many LUTs.

You can also decide yourself. Write an attribute in front of the signal of the product:

```systemverilog
(* use_dsp = "yes" *) logic signed [15:0] p;
```

`"yes"` asks for a DSP, and `"no"` for LUTs.

## Step 2: what is in a DSP

![The parts of a DSP](images/dsp.svg)

*Fig. 1. A DSP, a little simplified. The gray boxes are registers.*

A DSP is more than a multiplier. Data goes from left to right:

1. The **pre-adder** calculates A + D or D - A.
2. The **multiplier** takes this and B: 27 x 18 bits.
3. The **adder** at the end has 48 bits. It can add the last result (*accumulate*), or the result of the DSP below.

Between these parts there are **registers**. They are already there, and you can use each of them or not. The rule for fast code is simple: use them. Each register that your code has at the right place costs nothing.

## Step 3: a small module without pins

Up to now you only ran the synthesis. To know the real speed, we also need place and route. But our module has 87 inputs and outputs, and as the top module they would all become pins of the chip. In a real design they are only wires inside the chip.

So tell Vivado that this module is a part of something bigger. This is called **out of context**:

1. Click **Settings** in the Flow Navigator, and then **Synthesis** (1).
2. Go down to the last line, *More Options*. Double-click the field next to it (2), and type `-mode out_of_context`. Press Enter.
3. Click **OK** (3). If Vivado asks whether it should create a new run, click **No**.

![The option for a module without pins](images/ooc.png)

*Fig. 2. Without this option, the router stops with an error about the pins.*

The file `clk.xdc` says that the clock has 500 MHz:

```tcl
create_clock -name clk -period 2.000 [get_ports clk]
```

## Step 4: multiply and accumulate

The most used calculation in signal processing and in neural networks is this one: multiply two numbers, and add the product to a sum. It is called **MAC**, multiply and accumulate. `mac.sv` does it:

```systemverilog
  always_ff @(posedge clk)
    if (!rst_n) begin
      {a1, b1, m, total} <= 0;
      {clear1, clear2}   <= 0;
    end else begin
      a1     <= a;       b1     <= b;        clear1 <= clear;
      m      <= a1 * b1;                     clear2 <= clear1;
      total  <= clear2 ? m : total + m;
    end
```

**Guess first:** compare the code with Fig. 1. Which register goes where? What is left for LUTs and flip-flops?

1. Set `mac` as top and run the synthesis. Open the synthesized design and its schematic.

![The schematic of mac](images/mac.png)

*Fig. 3. The blue block is the DSP. Outside are only the two flip-flops for `clear` and two inverters, which disappear later.*

2. Click the DSP. In the window *Cell Properties*, choose the tab **Properties**.

![The registers in the DSP](images/prop.png)

*Fig. 4. `AREG`, `BREG`, `MREG` and `PREG` are 1 (the last two are further down in the list): the DSP uses its registers.*

`a1` and `b1` are now AREG and BREG, `m` is MREG, and `total` is PREG. The whole module is one DSP.

3. Click **Run Implementation**. When it is ready, choose **Cancel**, and look at the column **WNS** in *Design Runs*.

![The result of mac](images/mac_runs.png)

*Fig. 5. WNS is positive, so the module works at 500 MHz.*

WNS is the slack of the slowest path. We have 0.528 ns left from 2 ns.

## Step 5: the same with an asynchronous reset

In many ASIC projects, all flip-flops have an asynchronous reset. `mac_async.sv` is written like this. Only one line is different:

```systemverilog
  always_ff @(posedge clk or negedge rst_n)
```

**Guess first:** the registers in a DSP have a synchronous reset, but no asynchronous one. What will Vivado do?

1. Set `mac_async` as top and click **Run Implementation**.

![The result of mac_async](images/async_runs.png)

*Fig. 6. The slack is negative now.*

| | LUTs | Flip-flops | DSPs | WNS at 500 MHz |
|---|---|---|---|---|
| `mac` | 0 | 2 | 1 | 0.528 ns |
| `mac_async` | 48 | 87 | 1 | -0.275 ns |

The registers can't go into the DSP, so they become normal flip-flops outside, and the adder with 48 bits goes into LUTs. Of the whole DSP, almost only the multiplier is left. The circuit is much bigger, and it doesn't reach 500 MHz anymore.

> **The rule:** in an FPGA use a synchronous reset, `always_ff @(posedge clk)`, or no reset. This is true for DSPs and also for block RAMs.

## Step 6: one more register

Compare `mult.sv` with `mult3.sv`. The second one has one more register, directly after the multiplication:

```systemverilog
    m  <= a1 * b1;
    p  <= m;
```

1. Set `mult` as top and synthesize it. In the properties of the DSP you find AREG, BREG and PREG with 1, and MREG with 0, just as in the code.
2. Run the implementation, open the implemented design, and look again. Now MREG is 1 and **PREG is 0**.

Vivado has moved your last register! From AREG through the multiplier *and* the adder to PREG is a long way. So during the implementation it took the register from the end and put it in the middle, where it helps more. This is allowed, because the results still come in the same cycle.

3. Do the same with `mult3`. It has enough registers for both places, so nothing has to move.

| W = 18 | Result after | Registers in the DSP | From the last register to the output |
|---|---|---|---|
| `mult` | 2 cycles | AREG, BREG, MREG | 1.21 ns |
| `mult3` | 3 cycles | AREG, BREG, MREG, PREG | 0.30 ns |

The last column is the price. In `mult`, the result must still go through the adder after the last register, although you don't add anything. That takes 0.9 ns away from the logic that comes next. At 500 MHz this is nearly half of a cycle. In `mult3` the result comes directly from PREG.

So for a fast multiplier, use all of the registers: one at the inputs, one after the multiplication, and one at the end. The size is the same.

## When something goes wrong

| You see | Reason | What to do |
|---|---|---|
| `Incorrect Loc for kria boards` or errors about pins, and `Router not run` | the ports of your small module became pins | set `-mode out_of_context`, as in step 3 |
| the DSP column shows 0 for a big multiplication | one of the inputs is a power of two such as 8, or nobody uses the result | look at the messages of the synthesis |
| twice as many DSPs as you expected | one of your numbers has more than 18 bits and the other also | make one of them smaller |
| the simulation and the FPGA have different negative results | one of the numbers is not `signed`, so the whole calculation is unsigned | declare all of them as `signed` |

## Exercises

### Exercise 1: how many DSPs?

**What to do.** Guess first, then check with small modules, as in exercise 1 of session 5. All inputs have a register, and all numbers are signed. You can start from `mult.sv` and change the widths, or the line of the product.

| | Code | Your guess |
|---|---|---|
| a | 25 bits x 18 bits | |
| b | 25 bits x 25 bits | |
| c | 16 bits x the constant 8 | |
| d | 16 bits x the constant 100 | |

**Done when** you can explain each result.

<details>
<summary>Solution</summary>

| | DSPs | Why |
|---|---|---|
| a | 1 | it fits into 27 x 18 |
| b | 2 | both numbers have more than 18 bits |
| c | 0 | times 8 is a shift by 3 bits, so it is only wires |
| d | 1 | 100 isn't a power of two, and Vivado takes a DSP |

</details>

### Exercise 2: everything in one DSP

**What to do.** Write the module `diff_mac`. It calculates the sum of `(a - b) * c` for many inputs. This is used, for example, to compare two pictures.

| Signal | Bits | Meaning |
|---|---|---|
| `a`, `b`, `c` | 16, signed | new inputs in each cycle |
| `clear` | 1 | start a new sum with the inputs of this cycle |
| `total` | 48, signed | the sum, **4 cycles** after the inputs |

**Rules.**

- One DSP and no LUTs. Three flip-flops for `clear` are allowed.
- It must work at 500 MHz.

**Before you write**, find each part of `(a - b) * c` in Fig. 1. How many bits does `a - b` need? In which cycle must `c` arrive at the multiplier?

**File:** `labs/06_dsp/ex/diff_mac.sv`

**Run:** simulate it with `labs/06_dsp/ex/tb_diff_mac.sv` and **Run All**. Then set `diff_mac` as top and run the implementation.

**Done when** the testbench says `RESULT: PASS`, *Design Runs* shows 1 DSP and 0 LUTs, and WNS is positive.

<details>
<summary>Hint</summary>

Each gray box in the line from A to P is one register in your code: first `a1` and `b1`, then `diff`, then `m`, then `total`. `c` and `clear` have to wait for the others, so they need more registers.

</details>

<details>
<summary>Solution</summary>

```systemverilog
module diff_mac (
  input  logic               clk, rst_n,
  input  logic               clear,
  input  logic signed [15:0] a, b, c,
  output logic signed [47:0] total
);
  logic signed [15:0] a1, b1, c1, c2;
  logic signed [16:0] diff;
  logic signed [32:0] m;
  logic               clear1, clear2, clear3;

  always_ff @(posedge clk)
    if (!rst_n) begin
      {a1, b1, c1, c2, diff, m, total} <= 0;
      {clear1, clear2, clear3}         <= 0;
    end else begin
      a1    <= a;  b1 <= b;  c1 <= c;    clear1 <= clear;
      diff  <= a1 - b1;      c2 <= c1;   clear2 <= clear1;
      m     <= diff * c2;                clear3 <= clear2;
      total <= clear3 ? m : total + m;
    end
endmodule
```

`diff` needs 17 bits, because -32768 - 32767 doesn't fit into 16. The result: 1 DSP, 0 LUTs, 3 flip-flops, and WNS is 0.639 ns.

</details>

## What to remember

- From about 11 bits on, a multiplication goes into a DSP. One DSP does up to 27 x 18 bits.
- A DSP has a pre-adder, a multiplier, an adder with 48 bits, and registers between them. Write your code in the same order.
- Use a synchronous reset. With an asynchronous one, the registers can't go into the DSP.
- To test a small module alone, use `-mode out_of_context`.

In [session 7](07_memories.md) you look at the third big part of the chip, the memories.
