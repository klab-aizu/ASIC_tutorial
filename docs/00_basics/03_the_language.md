# Basics 3: the language in small pieces

In this guide you learn the ten or so things of SystemVerilog that you need for the first sessions. For each one there is a small file to run.

| | |
|---|---|
| You need | [Basics 2](02_modelsim.md) |
| You run | the files in `labs/00_basics/` |
| Tool | ModelSim, through `scripts/sim.sh` |

Start in the folder of the course:

```bash
cd ~/WORKSPACE/rtl_design
source scripts/setup/env.sh
```

## 1. Bundles of wires

One wire carries 0 or 1. For a number you need several, side by side:

```systemverilog
logic [7:0] a;
```

This makes eight wires with the common name `a`. The numbers in the square brackets are the numbers of the first and the last wire. `a[7]` is the leftmost bit and counts 128, `a[0]` is the rightmost bit and counts 1. Eight bits can hold the numbers from 0 to 255.

You can take a part of it: `a[3]` is a single wire, and `a[3:0]` are the lower four.

## 2. Writing numbers

```systemverilog
a = 8'd12;            // decimal
a = 8'b0000_1100;     // binary. You may put _ anywhere to make it easier to read
a = 8'h0C;            // hexadecimal
```

The number before the `'` says how many bits. The letter says how it's written: `d` for decimal, `b` for binary, `h` for hexadecimal. All three lines store the same eight bits. A plain `12` is allowed as well, and it has 32 bits.

## 3. Operators

| You write | It means | With `a` = 12, `b` = 10 |
|---|---|---|
| `a & b` | AND, bit by bit | `00001000` |
| `a \| b` | OR, bit by bit | `00001110` |
| `a ^ b` | XOR, bit by bit: 1 where the two are different | `00000110` |
| `~a` | NOT, turns every bit around | `11110011` |
| `a + b` | plus | 22 |
| `a > b`, `a == b` | compare, the result is one bit | 1, 0 |
| `!x`, `x && y`, `x \|\| y` | not, and, or for conditions, the result is one bit | |
| `{a, b}` | put the bits side by side | |

`&` and `&&` are easy to mix up. `a & b` works on each pair of bits and gives eight bits here. `x && y` asks a question about two whole signals: are both of them not 0? Use it between conditions, as in `if (a > 5 && b > 5)`. In the same way, `~` inverts every bit, and `!` turns true into false.

You find most of this in `labs/00_basics/tb_bits.sv`. It's a testbench without a design, only a place to try things. Open the file next to this text and run it:

```bash
scripts/sim.sh labs/00_basics/tb_bits.sv
```

```
decimal 12   binary 00001100   hexadecimal 0c
decimal 12   binary 00001100   hexadecimal 0c
decimal 12   binary 00001100   hexadecimal 0c
a[3] = 1, a[0] = 0, a[3:0] = 1100
a & b = 00001000
a | b = 00001110
a ^ b = 00000110
  ~a  = 11110011
a + b = 22
a > b = 1
{a[3:0], b[3:0]} = 11001010
tiny = 4
```

Look at the last line. `tiny` has only four bits, and the file puts the number 20 into it. 20 is `10100` in binary, five bits. The highest one is lost, and 4 is left. ModelSim doesn't stop. In hardware, you have to take care of the sizes yourself, and session 4 is about that.

**Try it.** Change `8'd10` to another number, write down what you expect for the lines with `&`, `|` and `^`, and run it again.

## 4. Choosing with always_comb

`assign` is good for one short expression. When the circuit has to choose, `if` is easier to read. It needs a block around it, `always_comb`. This is `labs/00_basics/larger.sv`:

```systemverilog
module larger (
  input  logic [7:0] a,
  input  logic [7:0] b,
  output logic [7:0] y
);
  always_comb
    if (a > b) y = a;
    else       y = b;
endmodule
```

`comb` stands for combinational, which means: the output depends only on the inputs at this moment. If `a` or `b` changes, `y` follows. Run it:

```bash
scripts/sim.sh labs/00_basics/larger.sv
```

```
a = 5, b = 9, y = 9
a = 200, b = 9, y = 200
a = 7, b = 7, y = 7
```

If there is more than one line after `if` or `else`, put `begin` and `end` around them, where C has `{` and `}`.

## 5. A module inside a module

You have already done this in the testbench: `press dut (...)`. It works in circuits too. To find the largest of three numbers, use `larger` twice. This is `labs/00_basics/largest3.sv`:

```systemverilog
module largest3 (
  input  logic [7:0] a, b, c,
  output logic [7:0] y
);
  logic [7:0] m;                             // a wire inside the box

  larger first  (.a(a), .b(b), .y(m));
  larger second (.a(m), .b(c), .y(y));
endmodule
```

![Two copies of larger](images/two_copies.svg)

*Fig. 1. `m` is the larger one of `a` and `b`. The second copy compares it with `c`.*

`larger` is the name of the module, `first` and `second` are the names of the two copies. This isn't a function call. There are two circuits on the chip, and both work all the time. Run it:

```bash
scripts/sim.sh labs/00_basics/largest3.sv
```

```
a = 5, b = 9, c = 3, y = 9
a = 5, b = 9, c = 40, y = 40
a = 80, b = 9, c = 40, y = 80
```

## 6. The clock and always_ff

So far the circuits remember nothing. To remember, they need a flip-flop and a clock. The clock is a wire that goes up and down all the time at a steady rate. A flip-flop looks at its input when the clock goes from 0 to 1, and keeps this value until the next time.

This is `labs/00_basics/blink.sv`, a lamp that goes on and off:

```systemverilog
module blink (
  input  logic clk,
  input  logic rst_n,        // 0: lamp off, 1: blink
  output logic lamp
);
  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) lamp <= 0;
    else        lamp <= ~lamp;
endmodule
```

| Text | What it says |
|---|---|
| `always_ff` | This block makes flip-flops (`ff`). |
| `@(posedge clk ...)` | Act when `clk` goes from 0 to 1. This moment is called the rising edge. |
| `or negedge rst_n` | Act also when `rst_n` goes to 0. |
| `if (!rst_n) lamp <= 0;` | While `rst_n` is 0, the lamp is off. This is the reset, which brings the circuit to a known start. |
| `lamp <= ~lamp;` | At each rising edge, take the opposite of the old value. |

In `always_ff` blocks you write `<=` and not `=`. The reason comes in session 6. Until then, just keep to the rule. Run it:

```bash
scripts/sim.sh labs/00_basics/blink.sv
```

```
22 ns: lamp = 1
32 ns: lamp = 0
42 ns: lamp = 1
52 ns: lamp = 0
62 ns: lamp = 1
72 ns: lamp = 0
```

Now look at it as waves. Run the same line with `gui`, click on the tab `Wave`, and press `f`:

```bash
scripts/sim.sh labs/00_basics/blink.sv gui
```

![The lamp in ModelSim](images/blink_modelsim.png)

*Fig. 2. The rising edges of `clk` are at 5, 15, 25 ns and so on.*

At 5 ns there is a rising edge, but the lamp stays off, because `rst_n` is still 0. At 15 ns it goes on, at 25 ns off. Between the edges nothing changes. Find these three moments in your own window before you go on.

In the testbench `tb_blink.sv`, this line makes the clock:

```systemverilog
always #5 clk = ~clk;
```

It says: again and again, wait 5 ns and turn `clk` around. So there is a rising edge every 10 ns.

## 7. Signs in the testbenches

You will open the testbenches from session 1 on. You don't have to write one before session 9, but these four signs are in almost all of them:

| Text | What it says |
|---|---|
| `press dut (.*);` | Connect every pin to the signal with the same name. |
| `if (y !== want)` | If they are different. Unlike `!=`, it also notices bits that are unknown (`x`). |
| `errors++` | Add 1, as in C. |
| `repeat (5) ...` | Do it five times. |

## The mistakes that everybody makes

| What you wrote | What happens | Write this |
|---|---|---|
| `=<` | it's not an operator | `<=` |
| no `;` at the end of an `assign` | an error in the line below | `assign y = a;` |
| `endmodule;` | a warning | `endmodule` |
| a comma after the last pin | an error near `)` | no comma there |
| two `assign` lines for the same signal | an error, `driven by more than one continuous assignment` | one line for each signal |
| a file name that differs from the module name | our scripts don't find the module | `press.sv` contains `module press` |

## What you know now

You can read all of these: `module`, `input`, `output`, `logic [7:0]`, `assign`, `always_comb` with `if`, `always_ff` with a clock, and a module inside another one. The first five sessions use very little more.

Next: [Basics 4, gates from Genus](04_genus.md)
