# Session 10: repair the slow paths

In [session 9](09_timing_reports.md) you found the slowest path of a design. Now you make it faster. There are only a few kinds of slow paths, and each kind has its own medicine. At the end, `find_max` runs at 400 MHz, and you know which number in the report tells you what to do.

> **Before you start:** you need the project `timing` from session 9. No board is needed. The files are in `labs/10_fix`.

## Our goal: 400 MHz

1. Change the period in `clk.xdc` to `2.500` and save the file. That is 400 MHz.
2. Set `find_max` as top, run the implementation, and write down WNS and the levels of the slowest path.

| | WNS | Levels | Logic | Net |
|---|---|---|---|---|
| `find_max` | -7.110 ns | 26 | 4.3 ns | 5.3 ns |

Many levels, so the problem is too much logic between two registers. Before you put registers everywhere, look at the shape.

## Medicine 1: change the shape

The loop compares one number after the other. The last comparison has to wait for all others. But you can also do it like a football cup: everybody plays at the same time, and the winners meet in the next round.

![A chain and a tree](images/chain_tree.svg)

*Fig. 1. For 16 numbers, the chain has 15 comparisons in a row, and the tree has only 4.*

Both need 15 comparisons, so the size is nearly the same. `max_tree.sv` does it with two loops, one for the rounds and one for the games in a round:

```systemverilog
    for (int r = 0; r < 4; r++)
      for (int i = 0; i < (8 >> r); i++)
        if (v[r][2*i+1] > v[r][2*i]) begin v[r+1][i] = v[r][2*i+1]; p[r+1][i] = p[r][2*i+1]; end
        else                         begin v[r+1][i] = v[r][2*i];   p[r+1][i] = p[r][2*i];   end
```

**Guess first:** 4 instead of 15 comparisons. Will it reach 400 MHz?

1. Add `max_tree.sv` and `max_pipe.sv` as design sources, and `tb_max.sv` as a simulation source. Simulate `tb_max` first. It compares all versions and must say `RESULT: PASS`.
2. Set `max_tree` as top and run the implementation.

| | WNS | Levels | LUTs | Flip-flops |
|---|---|---|---|---|
| `find_max` | -7.110 ns | 26 | 501 | 276 |
| `max_tree` | -1.669 ns | 12 | 464 | 276 |

This is much better, and it costs nothing: the result still comes in the same cycle as before. But it isn't enough.

For a sum you don't have to do this by hand. Vivado makes a tree from `a + b + c + d` by itself. For a loop with `if`, it doesn't know that the order isn't important.

## Medicine 2: registers in between

If the way is too long for one cycle, take several cycles. Put a register after each round:

![The tree with registers](images/pipe.svg)

*Fig. 2. A pipeline. Five groups of numbers are on their way at the same time.*

In the code only a few letters change. The loop goes from `always_comb` into `always_ff`, and `=` becomes `<=`. See `max_pipe.sv`.

1. Set `max_pipe` as top and run the implementation.

![The timing of the pipeline](images/pipe_summary.png)

*Fig. 3. The same calculation at 400 MHz.*

| | WNS at 400 MHz | Shortest period | Highest frequency | Result comes after |
|---|---|---|---|---|
| `find_max` | -7.110 ns | 9.61 ns | 104 MHz | 2 cycles |
| `max_tree` | -1.669 ns | 4.17 ns | 240 MHz | 2 cycles |
| `max_pipe` | 0.839 ns | 1.66 ns | 602 MHz | 5 cycles |

There is still a new result in each cycle. Each one only comes 3 cycles later.

> **Careful with the partners.** If you delay one signal, all signals that belong to it must wait too. Here the place `p` goes through the same registers as the number `v`. If you forget it, the simulation shows a right number with the place of another group. This is the most common mistake in a pipeline.

`max_pipe` has 256 LUTs and 522 flip-flops. The registers cost almost nothing, because each LUT has flip-flops next to it that nobody used before. There are even fewer LUTs than before: with enough time, Vivado doesn't need tricks to be fast.

## Medicine 3: a register behind a memory or a DSP

`ram_add.sv` reads numbers from a memory and adds them to a sum. With `REG = 0` the number goes directly from the block RAM into the adder. With `REG = 1` it has one more register in between.

1. Set `ram_add` as top and run the implementation, first with `REG = 0`, and then with `REG = 1`.

| | WNS at 400 MHz | Logic | Net |
|---|---|---|---|
| `REG = 0` | 0.033 ns | 1.98 ns | 0.42 ns |
| `REG = 1` | 0.865 ns | 1.10 ns | 0.47 ns |

With `REG = 0` it just fits. The block RAM alone needs more than half of the cycle until its data is outside. With the second register this goes down a lot, because each BRAM has such a register inside, right at its output. That is why the number of flip-flops doesn't change: Vivado has put `rdata2` into the block RAM.

So remember for every fast design: a memory needs two cycles for reading, one for the memory and one for the way out. For the DSP you know it from session 6.

## Medicine 4: copies of a busy register

`wide_enable.sv` has one enable signal for 4096 flip-flops. There is no logic at all in this path, only a wire. But the wire has to go to 4096 places.

1. Set `wide_enable` as top, run the implementation, and look at the column *High Fanout* of the slowest path.

The slack is 1.509 ns, so there is no problem at all. But look at the number of flip-flops: 4121. We have written only 4097! And the slowest path starts at `en_reg_replica_23`. Vivado has seen the busy wire and made **24 copies** of the register by itself, each one near the places that it has to reach.

This works well because `en` comes directly from a register. If you write `if (start && count == 5)` instead, the busy wire starts behind some logic, and there is less time left for the long way. Calculate such a signal one cycle earlier and put it into a register.

If such a wire is too slow, there are two ways:

- Let the signal wait for one more cycle, and give it one more register. Vivado can then put copies of it near the places where it is needed.
- Ask for copies in the code. Vivado makes several equal registers, and each of them has at most 500 places:

```systemverilog
  (* max_fanout = 500 *) logic en;
```

## Which medicine?

Look at the slowest path and go through this list:

| You see | The problem | Medicine |
|---|---|---|
| many levels, much logic delay | too much between two registers | 1, then 2 |
| the start or the end is a BRAM or a DSP | the registers in the block are not used | 3 |
| few levels, much net delay, high fanout | one wire goes to too many places | 4 |
| few levels, much net delay, low fanout | the start and the end are far from each other | one more register on the way |
| only a few paths, and less than about 0.2 ns are missing | Vivado was unlucky | another strategy: **Settings**, **Implementation**, **Strategy**, for example `Performance_Explore` |

Always repair the slowest path first and then run again. Often the next one is a different kind.

## When something goes wrong

| You see | Reason | What to do |
|---|---|---|
| after the pipeline the results are wrong, but nearly right | a signal has not waited for its partners | count the registers on each way |
| the pipeline didn't help | the slowest path is now somewhere else | read the report again from the start |
| you can't pipeline, because the result is needed in the next cycle (`sum <= sum + x`) | the path goes in a circle | make the calculation in the circle as small as possible, and do everything else before it |
| Vivado has removed your register | it was equal to another one | normally this is fine. `(* keep = "true" *)` in front of it stops this |

## Exercises

### Exercise 1: how many registers? (on paper)

**What to do.** A calculation takes 9 ns. A register costs 0.3 ns in each cycle, for the start and the setup together.

1. How fast is it with no register in the middle?
2. You cut it into 3 equal parts. How fast is it now, and how long does one result take from the start to the end?
3. You cut it into 30 parts. How fast is it, and why is this not a good idea?

**Done when** you have numbers for all three.

<details>
<summary>Solution</summary>

1. 9.3 ns, so 107 MHz.
2. 3.3 ns in each cycle, so 303 MHz. One result takes 3 x 3.3 = 9.9 ns, a bit longer than before. But a new one starts every 3.3 ns.
3. 0.6 ns, so 1667 MHz. But the clock network, the DSPs and the memories of our chip can't work at 1000 MHz or more, the wires are never that short, and half of the time goes into registers.

</details>

### Exercise 2: compare two pictures

**What to do.** Video codecs search for the block in the last picture that looks most like the current one. For this they calculate the **sum of absolute differences** (SAD) of 16 pairs of pixels:

```text
sum = |a[0] - b[0]| + |a[1] - b[1]| + ... + |a[15] - b[15]|
```

`labs/10_fix/ex/sad.sv` does this correctly, but in one cycle. Make it fast enough for 400 MHz.

| | WNS at 400 MHz |
|---|---|
| now | -1.418 ns |
| your goal | 0 or more |

**Rules.**

- The ports stay the same, and a new group can come in each cycle.
- The number of cycles is free. `out_valid` must be 1 exactly when the `sum` for an `in_valid` comes out.

**Before you write**, make a list of the steps: subtract, make it positive, add. Which steps fit together into 2.5 ns? How many rounds does the sum need?

**File:** `labs/10_fix/ex/sad.sv`

**Run:** simulate it with `labs/10_fix/ex/tb_sad.sv`. Then set `sad` as top and run the implementation.

**Done when** the testbench says `RESULT: PASS`, and WNS is not negative.

<details>
<summary>Hint 1</summary>

An adder with 12 bits needs well under 1 ns. So one operation in each cycle is very safe, and you don't need more thinking.

</details>

<details>
<summary>Hint 2</summary>

`out_valid` is `in_valid` after as many cycles as the numbers need. This is a shift register with one bit for each step. Only this one needs a reset.

</details>

<details>
<summary>Solution</summary>

```systemverilog
module sad (
  input  logic        clk, rst_n,
  input  logic        in_valid,
  input  logic [7:0]  a [16], b [16],
  output logic        out_valid,
  output logic [11:0] sum
);
  logic [7:0]  a1 [16], b1 [16];
  logic [8:0]  diff [16];
  logic [11:0] s [5][16];                 // round r has 16 >> r numbers
  logic [6:0]  valid;                     // one bit for each step

  always_ff @(posedge clk) begin
    a1 <= a;
    b1 <= b;
    for (int i = 0; i < 16; i++) begin
      diff[i] <= a1[i] - b1[i];                             // bit 8 is the sign
      s[0][i] <= diff[i][8] ? 8'(-diff[i]) : diff[i][7:0];
    end
    for (int r = 0; r < 4; r++)
      for (int i = 0; i < (8 >> r); i++)
        s[r+1][i] <= s[r][2*i] + s[r][2*i+1];
    if (!rst_n) valid <= 0;
    else        valid <= {valid[5:0], in_valid};
  end

  assign sum       = s[4][0];
  assign out_valid = valid[6];
endmodule
```

`8'(...)` cuts the result to 8 bits. This has 7 cycles, and WNS is 0.882 ns. You can also put two steps together and get along with fewer cycles.

</details>

## What to remember

- First the shape, then the registers. A tree is better than a chain.
- In a pipeline, all signals that belong together must take the same number of cycles.
- Give each BRAM and each DSP its registers.
- One wire to thousands of places is slow, even without any logic.
- Repair the slowest path, and measure again.

In [session 11](11_clocks.md) you have two clocks in one design, and a new kind of error that no simulation shows by itself.
