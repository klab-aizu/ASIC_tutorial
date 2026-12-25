# Session 11: more than one clock

So far everything had the same clock. Real designs often have several: a fast one for the calculation, another one for a camera, a third one for the memory. In this session you make a new clock, and you learn how to bring a signal from one clock to another. If you do this wrong, the simulation says PASS and the board fails once in an hour.

> **Before you start:** you can read a timing report ([session 9](09_timing_reports.md)). You have seen the synchronizer in the RTL course. No board is needed. The files are in `labs/11_clocks`.

## Step 1: make a new clock

The ARM gives us 100 MHz. In session 10 you made a design for 400 MHz. Where do you get this clock from?

Never build a clock from logic, for example with a counter. Its edges would run over normal wires and arrive everywhere at a different time. The chip has special blocks for clocks, the **MMCM** and the **PLL**. They take one clock and make others from it, faster or slower.

1. Create a new project with the name `clocks`, an RTL project for the KV260, with `-mode out_of_context` as before.
2. Click **IP Catalog**, type `clocking` into the search field, and double-click **Clocking Wizard**.
3. In the tab **Clocking Options**, look at the bottom. The input clock has 100 MHz, and this is right for us. But change **Source** to *Global buffer*. The other choices with *pin* are for a clock that comes into the chip from outside. Ours comes from the ARM, inside the chip.

   ![The input clock](images/wiz_in.png)

4. In the tab **Output Clocks**, type `400` for `clk_out1`. Set the check mark for `clk_out2`, and type `150`.

![Two new clocks](images/wiz_out.png)

*Fig. 1. You ask for a frequency (Requested), and you see what the block can do (Actual).*

5. Click **OK**, and then **Generate**.

You use it like any other module:

```systemverilog
  clk_wiz_0 u_clocks (
    .clk_in1  (clk),
    .reset    (1'b0),
    .clk_out1 (clk_400),
    .clk_out2 (clk_150),
    .locked   (locked)
  );
```

`locked` goes to 1 when the new clocks are stable. Before that, keep your circuit in reset.

You need no `create_clock` for the new clocks. Vivado knows the block and calculates them.

Two clocks from the same MMCM are **related**: Vivado knows how their edges lie to each other, and it can check the paths between them. The rest of this session is about clocks that are **not related**, for example from two different crystals.

## Step 2: what can go wrong

`count_bad.sv` has a counter in `clk_a`. In `clk_b` somebody wants to know the number:

```systemverilog
  always_ff @(posedge clk_a) count_a <= count_a + 1;
  always_ff @(posedge clk_b) count_b <= arrived;
```

`arrived` is `count_a` at the other end of the wires. On the chip no two wires have the same length, so the 8 bits don't arrive at the same time. The small module `wires.sv` puts these differences into the simulation, between 0.3 and 1.4 ns.

**Guess first:** the counter goes up by 1 in each step. Which numbers can `count_b` show?

1. Add `wires.sv`, `sync.sv`, `count_bad.sv`, `count_gray.sv` and `send.sv` as design sources, and `tb_count.sv` and `tb_send.sv` as simulation sources.
2. Set `tb_count` as top of the simulation, and click **Run Simulation** and **Run All**. Read the *Tcl Console*:

```text
     119034: count_bad jumps from 11 to 10
     126036: count_bad jumps from 10 to 12
     259074: count_bad jumps from 25 to 24
     266076: count_bad jumps from 24 to 26
     399114: count_bad jumps from 39 to 34
wrong steps: count_bad 1746, count_gray 0
```

The counter seems to go back! From 11 to 12, three bits change: 1011 becomes 1100. If `clk_b` comes in the middle of this, it gets some old and some new bits, and together they are a number that never existed.

![The bits arrive one after the other](images/skew.svg)

*Fig. 2. From 3 to 4 all three bits change. In the middle, `clk_b` reads 0.*

Without `wires.sv`, the simulation would show no error at all. A normal simulation has no wire delays. This is why these mistakes are so dangerous: **your testbench doesn't find them.**

There is a second danger. If a flip-flop gets a new value exactly at its clock edge, it can stop between 0 and 1 for a short time. This is called **metastable**. After some time it falls to one side, but nobody knows to which one, and when.

## Step 3: one bit

For a single bit, two flip-flops in a row are enough:

![The synchronizer](images/sync2.svg)

*Fig. 3. The first flip-flop may become metastable. It has a whole cycle to calm down before the second one looks at it.*

```systemverilog
  (* ASYNC_REG = "TRUE" *) logic meta, stable;

  always_ff @(posedge clk) begin
    meta   <= d;
    stable <= meta;
  end
```

`ASYNC_REG` tells Vivado what these two are for. It puts them next to each other, so that there is as much time as possible, and it never makes an SRL from them, as you saw in session 5.

Three rules for the synchronizer:

- The signal must come directly from a flip-flop, and not from logic.
- It must stay for longer than one cycle of the new clock. Otherwise nobody sees it.
- Use **one** synchronizer for each signal, and never one for each bit of a number. After two flip-flops the bits still don't come together.

## Step 4: many bits

For a number you have three ways:

| Way | When | File |
|---|---|---|
| **Gray code** | counters that only go up or down by 1 | `count_gray.sv` |
| **Hold and tell** | a number from time to time | `send.sv` |
| **FIFO with two clocks** | a stream of data, one number in each cycle | in the IP Catalog: *FIFO Generator*, with *Independent Clocks* |

Vivado also has finished modules for all of this. Their names begin with `xpm_cdc`, and you find them in *Language Templates*. In a real project, take those. Here we build our own, to see what is inside.

In a **Gray code**, only one bit changes from each number to the next:

| Number | Binary | Gray |
|---|---|---|
| 0 | 000 | 000 |
| 1 | 001 | 001 |
| 2 | 010 | 011 |
| 3 | 011 | 010 |
| 4 | 100 | 110 |

If only one bit is on its way, `clk_b` gets the old or the new number, and both are fine. That is why `count_gray` had no wrong steps.

**Hold and tell** works for all data. The number waits in a register and stands still. Only one bit, `req`, goes through a synchronizer. When `clk_b` sees it, the number has been there for a long time. A second bit goes back and says that the next one can come. Look at `send.sv`, and run its testbench `tb_send`.

## Step 5: let Vivado search

Vivado knows all your clocks, so it can find each signal that goes from one to another.

1. Add `clk.xdc` as a constraint. It defines two clocks, `clk_a` with 10 ns and `clk_b` with 7 ns.
2. Set `count_bad` as top, run the synthesis, and open the synthesized design.
3. Choose **Reports > Timing > Report CDC** in the menu, and click **OK**.

![The report for count_bad](images/cdc_bad.png)

*Fig. 4. Vivado finds the 8 bits without a synchronizer.*

4. Click **Summary (by type)** on the left to see what kind of problem it is.
5. Do the same with `count_gray` and `send`.

| Design | Vivado says | Meaning |
|---|---|---|
| `count_bad` | **Critical**, *Multi-bit unknown CDC circuitry* | 8 bits without any protection |
| `count_gray` | **Warning**, *Multi-bit synchronized with ASYNC_REG property* | each bit has a synchronizer. Vivado can't know that it is a Gray code, so it asks you to check |
| `send`, the bits `req` and `req_old` | **Info**, *1-bit synchronized with ASYNC_REG property* | fine |
| `send`, the 16 bits of `hold` | **Warning**, *Clock enable controlled CDC structure detected* | the number is taken only when `req` has arrived. This is what we want |

So a warning is a question to you. Can you explain why it is safe?

Look at this report for each design with more than one clock. **Critical** means: here is a crossing without protection.

There is one more thing to tell Vivado. It tries to check the timing between `clk_a` and `clk_b`, although their edges can lie anywhere. That makes no sense, and it can cost a lot of time. So a finished design gets one more line in its XDC file (you don't need it for the exercises):

```tcl
set_clock_groups -asynchronous -group clk_a -group clk_b
```

This means: don't check paths between these two clocks. It doesn't make them safe! You may write it only when each crossing has a synchronizer, the CDC report has no *Critical* line, and you can explain each warning.

(One more detail for real projects: a Gray code is only safe if its bits arrive within about one cycle of each other. `set_clock_groups` switches this check off, too. The finished `xpm_cdc` modules bring the right constraints with them.)

## When something goes wrong

| You see | Reason | What to do |
|---|---|---|
| the design works for minutes, and then one number is wrong | a crossing without protection | make the CDC report |
| a big negative slack between two clocks, with a requirement of 1 ns or less | the clocks are not related, but Vivado checks them | build a proper crossing, then `set_clock_groups` |
| the circuit does nothing after the start | `locked` is still 0, or the reset has the wrong value | look at `locked` first |
| a pulse gets lost | it is shorter than one cycle of the new clock | exercise 2 |

## Exercises

### Exercise 1: which way? (on paper)

**What to do.** What would you use to bring these signals into another clock?

| | Signal |
|---|---|
| a | a button |
| b | the 24 bits of a pixel, a new one in each cycle |
| c | a setting with 32 bits that the ARM writes once in a while |
| d | the write pointer of a FIFO |
| e | `a & b`, where both come from flip-flops in the old clock |

**Done when** you have a reason for each answer.

<details>
<summary>Solution</summary>

- **a:** a synchronizer with two flip-flops. (And then something against the bouncing of the button.)
- **b:** a FIFO with two clocks.
- **c:** hold and tell, as in `send.sv`.
- **d:** a Gray code. This is how a FIFO with two clocks works inside.
- **e:** first a register in the old clock for `a & b`, then a synchronizer. Behind logic there can be short wrong pulses, and the synchronizer could catch one.

</details>

### Exercise 2: a pulse

**What to do.** `in_a` is 1 for exactly one cycle of `clk_a`. Then `out_b` must be 1 for exactly one cycle of `clk_b`. `clk_b` can be much faster than `clk_a`, or much slower.

**Rules.**

- One pulse in, one pulse out. None may get lost, and none may come twice.
- You can use the module `sync`. Between two pulses there are at least 20 cycles of `clk_a`.

**Before you write**, think about why a synchronizer alone is not enough. What happens to a pulse of 10 ns if `clk_b` has only one edge every 46 ns?

**File:** `labs/11_clocks/ex/pulse.sv`

**Run:** simulate it with `labs/11_clocks/ex/tb_pulse.sv` (you also need `sync.sv`). Then set `pulse` as top, run the synthesis, and make the CDC report.

**Done when** the testbench says `RESULT: PASS`, and the CDC report shows no *Critical* line.

<details>
<summary>Hint 1</summary>

A pulse is gone quickly. A level stays. Change a level with each pulse.

</details>

<details>
<summary>Hint 2</summary>

`send.sv` does the same with `req`. In `clk_b` you compare the level with its value one cycle ago.

</details>

<details>
<summary>Solution</summary>

```systemverilog
module pulse (
  input  logic clk_a, clk_b,
  input  logic in_a,
  output logic out_b
);
  logic level = 0, level_b, level_old = 0;

  always_ff @(posedge clk_a)
    if (in_a) level <= ~level;            // a pulse becomes a change

  sync u_sync (.clk(clk_b), .d(level), .q(level_b));

  always_ff @(posedge clk_b) begin
    level_old <= level_b;
    out_b     <= (level_b != level_old);  // a change becomes a pulse
  end
endmodule
```

</details>

## What to remember

- New clocks come from an MMCM, and never from logic.
- One bit needs two flip-flops with `ASYNC_REG`. A number needs a Gray code, hold and tell, or a FIFO.
- The simulation doesn't show these errors. Use **Report CDC**.
- `set_clock_groups` switches off a check. It protects nothing.

In [session 12](12_ila.md) you search for an error that happens only on the real board.
