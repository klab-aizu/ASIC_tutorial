# Session 11: datapath and controller

After this session you can take a small algorithm with a loop and build it as two parts that work together: one that calculates, and one that decides.

> **Before you start:** open a terminal and type `cd ~/WORKSPACE/rtl_design`, then `source scripts/setup/env.sh`. Type all commands of this session there. The files are in `labs/11_datapath_control/`. Open them in an editor next to this text.

In part A you calculated in one go, and in part B you built state machines that wait and decide. Most useful circuits need both. An algorithm has variables and arithmetic, and it has `while` and `if`. In hardware these two things have different shapes, so designers draw them as two boxes.

## An algorithm in five lines

The greatest common divisor of 48 and 18 is 6: the largest number that divides both. Euclid's method finds it with subtractions only. In Python:

```python
def gcd(x, y):
    while x != y:
        if x > y: x = x - y
        else:     y = y - x
    return x
```

With 48 and 18, the pairs are (48, 18), (30, 18), (12, 18), (12, 6), (6, 6). Do it once by hand with 20 and 12 before you go on.

Now ask four questions. They work for every algorithm with a loop:

1. Which variables must be remembered from one round to the next? Each one becomes a register. Here: `x` and `y`.
2. What is calculated in a round? This becomes logic between the registers. Here: `x - y`, `y - x`, `x == y`, `x > y`.
3. Where can the new value of each register come from? This becomes a multiplexer in front of the register. For `x`: the input `a`, or `x - y`, or it stays.
4. Who decides which one it is, and when is it over? This becomes a state machine.

The answers to 1 to 3 are the datapath. The answer to 4 is the controller.

![Controller and datapath](images/two_halves.svg)

*Fig. 1. The controller sends orders, and the datapath sends back answers. The numbers never go through the controller.*

## The datapath

![The datapath of the GCD](images/gcd_datapath.svg)

*Fig. 2. Two registers, two subtractors and the comparisons. The loops at the top and the bottom are the assignments `x = x - y` and `y = y - x`.*

Open `labs/11_datapath_control/gcd.sv`. The first half is this drawing in words:

```systemverilog
assign equal    = (x == y);
assign x_larger = (x > y);
assign result   = x;

always_ff @(posedge clk)
  if (load) begin
    x <= a;
    y <= b;
  end else begin
    if (sub_x) x <= x - y;
    if (sub_y) y <= y - x;
  end
```

`load`, `sub_x` and `sub_y` are the orders. If all of them are 0, both registers keep their values. There is no reset here, because `load` always comes before anybody looks at `x`.

## The controller

![The states of the GCD](images/gcd_states.svg)

*Fig. 3. The controller has three states. The loop of the algorithm is the arrow from RUN to RUN.*

The second half of the file is a state machine as in session 8. Its outputs are the orders:

```systemverilog
always_ff @(posedge clk or negedge rst_n)
  if (!rst_n) state <= IDLE;
  else
    case (state)
      IDLE:    if (start) state <= RUN;
      RUN:     if (equal) state <= FINISH;
      default: state <= IDLE;
    endcase

assign load  = (state == IDLE) && start;
assign sub_x = (state == RUN) && !equal && x_larger;
assign sub_y = (state == RUN) && !equal && !x_larger;
assign busy  = (state != IDLE);
assign done  = (state == FINISH);
```

The signals to the outside are a common agreement: `start` for one cycle, `busy` while it works, `done` for one cycle when the result is there. `a` and `b` only have to be right in the cycle with `start`. The testbench changes them to random values right after it, to check that the design took a copy.

## Watch it work

Run the testbench in the ModelSim window:

```bash
scripts/sim.sh labs/11_datapath_control/gcd.sv gui
```

1. Click on the tab `Wave`.
2. Type `wave zoom range 0ns 110ns` into the `Transcript` and press Enter.
3. Follow `x` and `y` from left to right and compare them with the pairs above.

![The GCD of 48 and 18 in ModelSim](images/gcd_wave.png)

*Fig. 4. One calculation. Look at the orders first (`sub_x`, `sub_y`), then at what the registers do at the next edge.*

The order and its effect are one edge apart. `sub_y` is 1 while `y` is still 18. At the next rising edge, `y` becomes 6. If you keep this in mind, most waveforms of real designs become readable.

Close the window. Then run the test without `gui` to see how long different numbers take:

```bash
scripts/sim.sh labs/11_datapath_control/gcd.sv
```

```
    a     b |   gcd | cycles: gcd  gcd_swap
   48    18 |     6 |      6         8
   18    48 |     6 |      6         9
    7     7 |     7 |      2         2
 1000   999 |     1 |   1001      1002
    1  1000 |     1 |   1001      1002
65535     1 |     1 |  65536     65536
RESULT: PASS
```

The time depends on the numbers. 48 and 18 need four subtractions and two more cycles: one to load, one to see that both are equal. 65535 and 1 need 65534 subtractions. In software you'd call this a slow algorithm. In hardware you also have to tell your colleagues about it, because whoever uses this block must wait for `done` and can't count on a fixed time.

## One subtractor instead of two

`x - y` and `y - x` are never needed in the same cycle. So why build both? The file `gcd_swap.sv` has only `x - y`. If the result is negative, it swaps `x` and `y`, and that costs a cycle (the last column above).

Guess first: how much smaller is it? Then synthesize both designs, once with 10 ns and once with 3 ns for a cycle:

```bash
scripts/synth.sh labs/11_datapath_control/gcd.sv labs/11_datapath_control/gcd_swap.sv 10 3
```

```
design             param    limit ns   area um2   delay ns   cells    FFs
gcd                -              10       2032       8.63     252     34
gcd                -               3       3030       3.00     519     34
gcd_swap           -              10       1931       8.38     232     34
gcd_swap           -               3       2325       3.00     348     34
```

With 10 ns the difference is 5%. You save a subtractor, but the swap needs more multiplexers, and they aren't free. With 3 ns it's 23%, because now each subtractor has to be a fast and large one, and it's worth having only one of them.

So the answer to "should I share this operator?" depends on the size of the operator and on the clock. An adder with 16 bits costs about as much as a multiplexer with 16 bits and a few inputs. Sharing it rarely pays. A multiplier is 16 times larger (session 5), and sharing it nearly always does. You'll do that in session 15.

## Exercises

### Exercise 1: be the circuit (on paper)

1. Fill in this table for `gcd.sv` with `a` = 100 and `b` = 75. Each row is one clock cycle, and the first row is the cycle with `start`. Go on until `done` is 1.

   | cycle | state | `x` | `y` | order that is 1 |
   |---|---|---|---|---|
   | 0 | IDLE | ? | ? | `load` |
   | 1 | RUN | 100 | 75 | `sub_x` |
   | 2 | | | | |

2. What is the largest number of cycles from `start` to `done` if `a` and `b` have only 8 bits?
3. The comment in the file says that `a` and `b` must not be 0. What happens with `a` = 5 and `b` = 0? How would you change the design?

<details>
<summary>Solution</summary>

1. The rest of the table:

   | cycle | state | `x` | `y` | order that is 1 |
   |---|---|---|---|---|
   | 2 | RUN | 25 | 75 | `sub_y` |
   | 3 | RUN | 25 | 50 | `sub_y` |
   | 4 | RUN | 25 | 25 | none, `equal` is 1 |
   | 5 | FINISH | 25 | 25 | none, `done` is 1 |

2. 255 and 1 need 254 subtractions, so it's 256 cycles.
3. 5 and 0 aren't equal, and 5 is larger, so it calculates 5 - 0 = 5, forever. `done` never comes, and everybody who waits for it hangs too. You could leave RUN also when `x` or `y` is 0. The result is then the other number, which means one more multiplexer. Or you write into the documentation that 0 is forbidden, as we did, and put a check into the testbench of everybody who uses the block.

</details>

### Exercise 2: multiply step by step

**What to build.** A multiplier for two 16-bit numbers that uses only one adder. It works like multiplication on paper, but with binary digits: for every bit of `b` that is 1, add `a`, moved to the right place.

![One register for the sum and for b](images/mul_steps.svg)

*Fig. 5. The register `p` has 32 bits. At the start, `b` is in its lower half. In every step the lowest bit decides whether `m` (a copy of `a`) is added to the upper half. Then everything moves one place to the right.*

An example with 4 bits instead of 16, for 5 × 3. `m` is 0101, and `p` starts with 0000 0011:

| step | `p[0]` | add to the upper half | after the shift |
|---|---|---|---|
| 1 | 1 | 0000 + 0101 = 0101 | 0010 1001 |
| 2 | 1 | 0010 + 0101 = 0111 | 0011 1100 |
| 3 | 0 | 0011 + 0 = 0011 | 0001 1110 |
| 4 | 0 | 0001 + 0 = 0001 | 0000 1111 |

0000 1111 is 15.

**Rules.**

- `start` = 1 while `busy` = 0 takes `a` and `b`. After that cycle they may change.
- `busy` is 1 while it works.
- `done` is 1 for exactly one cycle, and `p` is right in this cycle.
- At most 20 cycles from `start` to `done`.
- No `*` in your code.

**Before you write**, answer the four questions from the beginning of this session. Which registers do you need? What tells the controller that it's over?

**File:** `labs/11_datapath_control/ex/mul_steps.sv`

**Run:**

```bash
scripts/sim.sh labs/11_datapath_control/ex/mul_steps.sv
```

The test multiplies 504 pairs of numbers.

**Done when** the last line is `RESULT: PASS`.

<details>
<summary>Hint 1</summary>

Registers: `m` with 16 bits, `p` with 32 bits, a counter for the 16 steps, and the state. Two states are enough: working or not. You can use `busy` itself as the state.

</details>

<details>
<summary>Hint 2</summary>

The sum of two 16-bit numbers has 17 bits. The top bit must not get lost: it moves into `p[31]`. In one line, a step is `p <= {sum, p[15:1]}`. Count the bits: 17 + 15 = 32.

</details>

<details>
<summary>Solution</summary>

```systemverilog
// labs/11_datapath_control/ex/mul_steps.sv
module mul_steps (
  input  logic        clk, rst_n,
  input  logic        start,
  input  logic [15:0] a, b,
  output logic        busy,
  output logic        done,
  output logic [31:0] p
);
  logic [15:0] m;                  // one factor, stays as it is
  logic [4:0]  count;              // steps that are left
  logic [16:0] sum;
  assign sum = p[31:16] + (p[0] ? m : 16'd0);

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      busy  <= 0;
      done  <= 0;
      count <= 0;
    end else begin
      done <= 0;
      if (!busy) begin
        if (start) begin busy <= 1;  count <= 16; end
      end else if (count != 0) begin
        count <= count - 1;
        if (count == 1) done <= 1;
      end else busy <= 0;
    end

  always_ff @(posedge clk)
    if (!busy && start) begin
      m <= a;
      p <= {16'd0, b};             // the other factor waits in the lower half
    end else if (busy && count != 0)
      p <= {sum, p[15:1]};         // add, then shift everything to the right
endmodule
```

Synthesize it if you want to know whether it was worth it: `scripts/synth.sh labs/11_datapath_control/ex/mul_steps.sv 10`. We got 2360 square microns. The multiplier `*` for 16 bits in session 5 has 4911, and that is without any registers. You pay half the area and wait 17 cycles for each result. Whether this is a good deal depends on how many products per second somebody needs.

</details>

### Exercise 3: from a loop to a circuit

**What to build.** Take a number `n`. If it's even, divide it by 2. If it's odd, multiply it by 3 and add 1. Repeat this until you reach 1. For 6 you get 6, 3, 10, 5, 16, 8, 4, 2, 1, which is 8 steps. Your circuit counts the steps:

```python
def collatz(n):
    steps = 0
    while n != 1:
        n = n // 2 if n % 2 == 0 else 3 * n + 1
        steps = steps + 1
    return steps
```

| `n` | 1 | 2 | 3 | 6 | 27 |
|---|---|---|---|---|---|
| `steps` | 0 | 1 | 7 | 8 | 111 |

**Rules.**

- `n` has 8 bits and is never 0.
- `start`, `busy` and `done` work as in exercise 2. `steps` is right while `done` is 1.
- One step takes one clock cycle. The test allows 3 more cycles for the beginning and the end.
- No `*`.

**Before you write**, find out how many bits the register for the number needs. `n` itself has 8 bits, but the numbers on the way are larger. Write the five lines above into Python with one more line that remembers the maximum, and try all `n` from 1 to 255.

**File:** `labs/11_datapath_control/ex/collatz.sv`

**Run:**

```bash
scripts/sim.sh labs/11_datapath_control/ex/collatz.sv
```

**Done when** the last line is `RESULT: PASS`.

<details>
<summary>Hint</summary>

The maximum is 13120, which needs 14 bits. 3 × v + 1 is `(v << 1) + v + 1`. An even number has a 0 in its lowest bit, and dividing by 2 is a shift by one place.

If the test says that `done` doesn't come for some values only, your register is too small.

</details>

<details>
<summary>Solution</summary>

```systemverilog
// labs/11_datapath_control/ex/collatz.sv
module collatz (
  input  logic        clk, rst_n,
  input  logic        start,
  input  logic [7:0]  n,
  output logic        busy,
  output logic        done,
  output logic [7:0]  steps
);
  logic [13:0] v;                  // the largest value on the way is 13120

  assign done = busy && (v == 1);

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n)              busy <= 0;
    else if (!busy && start) busy <= 1;
    else if (done)           busy <= 0;

  always_ff @(posedge clk)
    if (!busy) begin
      if (start) begin v <= n;  steps <= 0; end
    end else if (!done) begin
      steps <= steps + 1;
      v     <= v[0] ? (v << 1) + v + 1 : v >> 1;
    end
endmodule
```

Here the controller is so small that it has no names for its states: `busy` is one flip-flop, and `v == 1` is the answer from the datapath. The two boxes of Fig. 1 are still there.

</details>

Next: [session 12, handshakes](02_handshakes.md)
