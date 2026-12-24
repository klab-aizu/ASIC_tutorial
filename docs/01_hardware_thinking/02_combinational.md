# Session 2: combinational logic

After this session you can write any circuit without memory in SystemVerilog, and check it with every possible input.

Combinational logic is a circuit whose output depends only on the inputs right now. Change an input, wait a moment, and the output is correct again. It has no clock and no memory. Between the registers of every chip there is nothing else.

## Gates

At the bottom are gates. Four of them are enough to understand the rest:

![AND, OR, XOR and NOT with their truth tables](images/gates.svg)

*Fig. 1. The basic gates, how you write them, and their truth tables.*

You won't draw circuits from gates. You describe what you want, and synthesis finds the gates. But every operator you write ends up as a pile of these, and that's worth remembering when you type a `*`.

## A module is a box with pins

```systemverilog
module mux4 (
  input  logic [7:0] a, b, c, d,
  input  logic [1:0] sel,
  output logic [7:0] y
);
  always_comb
    case (sel)
      2'd0:    y = a;
      2'd1:    y = b;
      2'd2:    y = c;
      default: y = d;
    endcase
endmodule
```

![The pins of mux4](images/module_box.svg)

*Fig. 2. The box that the first four lines describe. A slash with a number means that many wires.*

`logic [7:0] a` is eight wires, `a[7]` on the left is the highest bit, `a[0]` the lowest. A number in the code can say how many bits it has: `2'd1` is two bits with the decimal value 1, `8'hFF` is eight bits in hexadecimal, `4'b0101` is binary.

This box is a multiplexer: it connects one of its inputs to the output. Of all circuits in this tutorial, it's the one you will build most often, usually without noticing.

## Two ways to write it

Short things go into an `assign`:

```systemverilog
assign y = sel ? b : a;        // a multiplexer with two inputs
```

If there are cases to distinguish, use `always_comb`. Inside, you can write `if` and `case`, and the lines are read from top to bottom, so a later line can overwrite an earlier one. The block still describes a fixed circuit that is always active. The order is only a way to describe which input wins.

| You write | You get |
|---|---|
| `a & b`, `a \| b`, `a ^ b`, `~a` | one gate for each bit |
| `&a`, `\|a`, `^a` | one result bit from all bits of `a` |
| `a + b`, `a - b` | an adder |
| `a < b`, `a == b` | a comparator, one result bit |
| `s ? a : b`, `if`, `case` | multiplexers |
| `a << 3`, `{a, b}`, `a[5:2]` | only wires, no gates at all |
| `a << n` | a shifter made of multiplexers |

Look at the last two rows again. Shifting by a constant means connecting the wires one place further. It costs nothing. Shifting by a variable has to be able to connect every input to every output.

## A small ALU

An ALU is the part of a processor that calculates. Ours is in `labs/02_combinational/alu.sv`:

```systemverilog
always_comb
  case (op)
    3'd0:    y = a + b;
    3'd1:    y = a - b;
    3'd2:    y = a & b;
    3'd3:    y = a | b;
    3'd4:    y = a ^ b;
    3'd5:    y = {7'b0, a < b};
    3'd6:    y = a << b[2:0];
    default: y = a >> b[2:0];
  endcase

assign zero = (y == 0);
```

A C programmer reads this as "if `op` is 0, add". The hardware works differently:

![All units calculate, one multiplexer chooses](images/alu_inside.svg)

*Fig. 3. What the `case` describes. All eight results are computed all the time, and `op` chooses one of them.*

Nothing is skipped. If you add an expensive operation, you pay for it even if nobody ever selects it. The synthesis tool is allowed to merge units that are similar, for example the adder and the subtractor, but start from this picture.

## Test it with everything

An 8-bit ALU with eight operations has 256 × 256 × 8 = 524288 possible inputs. A simulator does that in seconds, so we try all of them:

```bash
scripts/sim.sh labs/02_combinational/alu.sv
```

```
524288 tests, 0 errors
RESULT: PASS
```

Open `tb_alu.sv`. It has three loops around this:

```systemverilog
op = i;  a = j;  b = k;      // give the inputs
...
#1 tests++;                  // wait a moment
if (y !== want ...)          // compare with the expected value
```

`want` is computed with `int`, a 32-bit number, and with different operators: the shifts are done by multiplying and dividing. If the testbench used the same expression as the design, it would repeat the same mistakes. Make it a habit to compute the expected value in another way.

With 32-bit inputs you couldn't try everything any more. 2<sup>64</sup> pairs would take longer than your career. Session 9 is about what to do then.

## if or case

Both of these choose between inputs, but they describe different circuits:

```systemverilog
if      (r0) y = a;          case (sel)
else if (r1) y = b;            2'd0:    y = a;
else if (r2) y = c;            2'd1:    y = b;
else if (r3) y = d;            2'd2:    y = c;
else         y = e;            default: y = d;
                             endcase
```

![A chain for if, one multiplexer for case](images/if_chain.svg)

*Fig. 4. (a) `if` and `else if` give a chain. `r0` wins over all others, and `e` passes through four multiplexers. (b) `case` with one selector gives a single multiplexer.*

Use `if` when one condition is really more important than the next, for example an error before normal data. Use `case` when exactly one choice applies. If you use a long `else if` chain without needing the priority, you ask for logic that has no purpose, and the last input gets a long path.

## The mistake everybody makes once

What is `y` in this circuit when `en` is 0?

```systemverilog
always_comb
  if (en) y = a;
```

The code doesn't say. The language has a rule for this: `y` keeps its old value. But keeping a value needs memory, so the tool adds a latch for every bit, although you wanted none. Look at the last column:

```bash
scripts/synth.sh labs/02_combinational/forgot.sv
```

```
design             param    limit ns   area um2   delay ns   cells    FFs
forgot             -              10        120          -       8      8
```

A combinational circuit has 0 there. (Yosys is stricter. It stops with `Latch inferred`.) If you see anything else, some path through your `if` or `case` leaves an output without a value. There are two safe habits: write a `default` or a final `else`, or give the output a value in the first line of the block.

```systemverilog
always_comb begin
  y = 0;                     // used if nothing below says otherwise
  if (en) y = a;
end
```

## Exercises

1. `ex/majority.sv`: the output is 1 if at least two of three inputs are 1. Write the truth table first, and use only `&`, `|`, `^` and `~`.
2. `ex/seg7.sv`: a decoder for a 7-segment display. Fill in the table, and add the input `blank`. The testbench draws your digits.

![The names of the segments](images/segments.svg)

*Fig. 5. The segments and their bits. For the digit 5, segments a, c, d, f and g are on.*

3. `ex/clz8.sv`: count the zeros above the highest 1 in an 8-bit number. Processors have an instruction for this, and in part E you will need it for a square root. Is it a case for `if` or for `case`?

Then synthesize your three solutions and check that the column `FFs` says 0.

<details>
<summary>Solutions</summary>

1. The output is 1 if a pair of inputs is 1, and there are three pairs:

```systemverilog
// labs/02_combinational/ex/majority.sv
module majority (
  input  logic a, b, c,
  output logic y
);
  assign y = (a & b) | (a & c) | (b & c);
endmodule
```

You will meet this circuit again in session 5. It computes the carry of an adder.

2. The table gives the segments that are on, and one multiplexer after it handles `blank`:

```systemverilog
// labs/02_combinational/ex/seg7.sv
module seg7 (
  input  logic [3:0] digit,
  input  logic       blank,
  output logic [6:0] seg
);
  logic [6:0] on;

  always_comb
    case (digit)
      4'h0:    on = 7'b0111111;
      4'h1:    on = 7'b0000110;
      4'h2:    on = 7'b1011011;
      4'h3:    on = 7'b1001111;
      4'h4:    on = 7'b1100110;
      4'h5:    on = 7'b1101101;
      4'h6:    on = 7'b1111101;
      4'h7:    on = 7'b0000111;
      4'h8:    on = 7'b1111111;
      4'h9:    on = 7'b1101111;
      4'hA:    on = 7'b1110111;
      4'hB:    on = 7'b1111100;
      4'hC:    on = 7'b0111001;
      4'hD:    on = 7'b1011110;
      4'hE:    on = 7'b1111001;
      default: on = 7'b1110001;
    endcase

  assign seg = blank ? 7'b0 : on;
endmodule
```

3. The highest 1 wins over all lower ones, so this is a real priority, and `if` says exactly that:

```systemverilog
// labs/02_combinational/ex/clz8.sv
module clz8 (
  input  logic [7:0] x,
  output logic [3:0] n
);
  always_comb
    if      (x[7]) n = 0;
    else if (x[6]) n = 1;
    else if (x[5]) n = 2;
    else if (x[4]) n = 3;
    else if (x[3]) n = 4;
    else if (x[2]) n = 5;
    else if (x[1]) n = 6;
    else if (x[0]) n = 7;
    else           n = 8;
endmodule
```

If you know `for` loops, you can write it in three lines. A loop in `always_comb` doesn't run in time. It is a short way to write the same chain:

```systemverilog
always_comb begin
  n = 8;
  for (int i = 0; i < 8; i++) if (x[i]) n = 7 - i;     // the last match wins
end
```

</details>

Next: [session 3, from code to gates](03_first_synthesis.md)
