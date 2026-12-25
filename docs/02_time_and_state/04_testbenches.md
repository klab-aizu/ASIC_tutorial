# Session 9: testbenches

After this session you can write a testbench that finds bugs by itself, and you can tell whether a testbench is any good.

> **Before you start:** open a terminal and type `cd ~/WORKSPACE/rtl_design`, then `source scripts/setup/env.sh`. Type all commands of this session there. The files are in `labs/09_testbenches/`. Open them in an editor next to this text.

Software can be fixed after it ships. A chip can't. Changing one gate means new masks, a lot of money and three months of waiting. So in most companies more people check designs than write them, and as a designer you test your own blocks before anybody else sees them.

## The parts

Every testbench in this course is built like this:

![Stimulus, design, model and comparison](images/testbench.svg)

*Fig. 1. The design and a model get the same inputs, and their outputs are compared.*

The example is `labs/09_testbenches/moving_avg.sv`, which gives the average of the last four samples. Open `labs/09_testbenches/tb_moving_avg.sv` in an editor and keep it next to this text. The comments 1 to 5 in the file are the five parts that we go through now. A testbench is a module without pins, and since it never becomes hardware, everything in the language is allowed: loops that run in time, delays, files, printing.

```systemverilog
always #5 clk = ~clk;
initial begin #1ms; $display("RESULT: FAIL, timeout"); $finish; end
```

`#5` waits for 5 ns, so the first line makes a clock of 10 ns. The second line stops the test after a millisecond. Without it, a design that never answers leaves the simulation hanging, and you'll find it still running the next morning.

## The model

```systemverilog
function int model(input int x);
  h3 = h2;  h2 = h1;  h1 = h0;  h0 = x;
  model = (h0 + h1 + h2 + h3) / 4;
endfunction
```

A `function` works like one in C: you call it with a value and get a value back, and no simulated time passes. The model says what the right answer is. It uses `int` for everything, so it can't overflow, and it divides where the design drops two bits. It should be so simple that you can see that it's right. If model and design contain the same clever trick, they also contain the same mistake.

## When to look

Your testbench and the design both react to the clock. If you change an input exactly at the rising edge, does the flip-flop see the old value or the new one? In the simulator that depends on details you don't want to know. Avoid the question and stay away from the rising edge:

![Drive and check at the falling edge](images/when_to_drive.svg)

*Fig. 2. The design works at the rising edges, the testbench at the falling ones (dots). In between, everything has time to settle.*

```systemverilog
task send(input logic [7:0] x);
  in = x;  in_valid = 1;  want = model(x);
  @(negedge clk);
  tests++;
  if (out_valid !== 1 || out !== want) begin
    errors++;
    if (errors <= 5) $display(...);
  end
  in_valid = 0;  in = $urandom;            // rubbish that must be ignored
endtask
```

A `task` is like a function, but it may wait. `@(negedge clk)` waits until the next falling edge. So each call of `send` takes one clock cycle.

Three details here are worth copying:

- `!==` compares with `x` as well. With `!=`, an output that is unknown gives neither true nor false, the `if` does nothing, and a broken design passes.
- After the sample, the input gets a random value. If the design looks at `in` when `in_valid` is 0, this will show it. If you leave the old value there, it won't.
- Only the first five errors are printed. One bug can cause thousands, and the first one is the one you need.

## What to send

```systemverilog
send(4);  send(8);  send(12);  send(16);         // easy numbers first
repeat (5) send(255);                            // the largest sum
repeat (5) send(0);
pause(3);
repeat (2000) begin                              // and now anything
  send($urandom);
  if ($urandom_range(3) == 0) pause($urandom_range(3));
end
```

`$urandom` gives a random number, and `$urandom_range(3)` one from 0 to 3, with the 3 included.

Start with numbers that you can check in your head, so that a failure is easy to understand. Then go to the edges: the largest value, the smallest, empty, full, two things at once. Most bugs live there. Then random values, because random tests try combinations you'd never think of.

Random alone isn't enough. The chance that five random bytes in a row are all 255 is one in 2<sup>40</sup>. If that is where your sum overflows, you have to go there on purpose.

Run the whole test:

```bash
scripts/sim.sh labs/09_testbenches/moving_avg.sv
```

```
2014 tests, 0 errors
RESULT: PASS
```

## A model in Python

For an algorithm you often have a program already, and nobody wants to write it a second time in SystemVerilog. Let it write a file with inputs and expected outputs:

```python
import random
random.seed(1)
history = [0, 0, 0, 0]
for i in range(1000):
    x = random.choice([0, 255, random.randint(0, 255)])
    history = [x] + history[:3]
    print('%02x %02x' % (x, sum(history) // 4))
```

This program is `gen_moving_avg_file.py`. You don't have to run it yourself. The testbench `tb_moving_avg_file.sv` reads one line for each sample:

```systemverilog
while ($fscanf(file, "%h %h", in, want) == 2) begin
  @(negedge clk);  tests++;
  if (out !== want) ...
end
```

Run this version. The script starts the Python program first and then the simulation:

```bash
scripts/sim.sh labs/09_testbenches/tb_moving_avg_file.sv
```

`sim.sh` runs `gen_moving_avg_file.py` first. The file is `work/sim/moving_avg_file/vectors.txt`, if you want to look at it. The seed makes the random numbers the same in every run, so a failure doesn't disappear when you try to look at it. In part E and in the final project, all models are in Python.

At the end, the testbench checks that it really read 1000 lines. A test that ran on an empty file also has 0 errors.

## Is the test good enough

A test that passes tells you little if you don't know what it would have found. The honest way to learn that is to break the design on purpose. Change a `+` to a `-`, forget a reset, let a counter go one too far, and see whether the testbench notices. Each version with one bug is called a mutant.

`updown.sv` counts the free places in a car park. The exercise folder has eight mutants of it, and a script that tries them all. Run it with the small testbench that is there:

```bash
scripts/grade_tb.sh labs/09_testbenches/ex/tb_updown.sv
```

```
correct design: passes
bug 1: not found
bug 2: found
bug 3: not found
...
GRADE: 1 of 8 bugs found
```

This testbench prints `RESULT: PASS` for the correct design, and also for seven broken ones. You will improve it.

Large projects measure coverage too: which lines were executed, which states were visited, which combinations of inputs came up. The [SKY130 tutorial](https://github.com/klab-aizu/ASIC_tutorial/blob/sky130-in-depth/docs/01_rtl_simulation/07_is_the_test_good_enough.md) shows how to do that in ModelSim. Coverage tells you what the test has touched. It doesn't tell you whether anybody checked the result.

You will also hear about UVM, a large library for testbenches that verification teams use. It's built from the same parts as Fig. 1, with many layers around them. You don't need it for your own blocks.

## Exercises

### Exercise 1: is one test missed?

In `tb_moving_avg.sv` there is a line that sends the largest number five times. Is it needed, if there are 2000 random samples anyway? Find out by breaking the design.

1. Open `labs/09_testbenches/moving_avg.sv` and make the sum one bit too short. Change these two lines and save:

```systemverilog
logic [8:0] sum;             // it was [9:0]
...
out <= sum[8:2];             // it was sum[9:2]
```

2. Open `labs/09_testbenches/tb_moving_avg.sv`, delete the line `repeat (5) send(255);` and save.
3. Before you run it: do you think the random samples will find the bug? Why?
4. Run it:

```bash
scripts/sim.sh labs/09_testbenches/moving_avg.sv
```

5. Put both files back. This throws away your changes in them:

```bash
git checkout labs/09_testbenches/moving_avg.sv labs/09_testbenches/tb_moving_avg.sv
```

**Done when** you can say why the random test found it or not.

<details>
<summary>Solution</summary>

It finds the bug, after a few samples. The sum with nine bits overflows above 511, and four random bytes are above that about half the time.

Now think of an average over 64 samples that can be negative too, from -128 to 127, with a sum that is one bit too short. Positive and negative samples cancel, so a random sum stays near 0 and hardly ever gets close to its limit. The more you add up, the better such edge cases hide. There you need the test with the largest numbers.

</details>

### Exercise 2: write a testbench that finds eight bugs

**What to do.** This time the design is finished and correct, and you write the test. `labs/09_testbenches/ex/updown.sv` counts the free places in a car park with 200 places. Its specification:

1. After the reset, `free` is 200.
2. `enter` = 1: one place less. `leave` = 1: one place more.
3. Both in the same cycle: nothing changes.
4. `free` never goes below 0 or above 200.
5. `full` is 1 exactly when `free` is 0.
6. `set` = 1 loads `value` into `free`, and `enter` and `leave` are ignored. A `value` above 200 loads 200.

**File:** `labs/09_testbenches/ex/tb_updown.sv`. It contains a clock and a very small test. Extend it.

**Run** this first, while you're writing. It runs your testbench with the correct design:

```bash
scripts/sim.sh labs/09_testbenches/ex/tb_updown.sv
```

It has to say `RESULT: PASS`, because this design has no bugs. If it doesn't, your testbench is wrong. Then let the script try your testbench on eight broken designs:

```bash
scripts/grade_tb.sh labs/09_testbenches/ex/tb_updown.sv
```

At the beginning it says `GRADE: 1 of 8 bugs found`.

**Rules:** your testbench has to print `RESULT: PASS` if everything was right, and something else, such as `RESULT: FAIL`, if not. Don't open `bugs_updown.sv` before you're done, because it contains the answers.

**Done when** the last line is `GRADE: 8 of 8 bugs found`.

<details>
<summary>Hint 1: how to begin</summary>

Go through the specification line by line, and ask for each line: how would I notice if this were wrong? Write one short test for each.

</details>

<details>
<summary>Hint 2: a better structure</summary>

Follow `tb_moving_avg.sv`. Keep the expected number of free places in an `int` called `want`. Write a task that does one clock cycle: set the inputs, change `want` by the rules of the specification, wait for the falling edge, and compare `free` and `full`. Then you can call it as often as you like, also with random inputs.

</details>

<details>
<summary>Hint 3: I'm stuck at 6 or 7</summary>

Does your test go all the way from 200 down to 0 and back up, one car at a time? Does it try to go on at both ends? Do you check `free` during the reset?

</details>

<details>
<summary>Solution</summary>

The model is the specification, line by line, and the checks run in every cycle. (`updown dut (.*);` connects every pin to the signal with the same name.)

```systemverilog
// labs/09_testbenches/ex/tb_updown.sv
module tb_updown;
  logic clk = 0, rst_n = 0, enter = 0, leave = 0, set = 0, full;
  logic [7:0] value = 0, free;
  int errors = 0, want = 200;
  updown dut (.*);
  always #5 clk = ~clk;

  // One clock cycle with these inputs. The model is the specification, line by line.
  task cycle(input logic e, input logic l, input logic s, input logic [7:0] v);
    enter = e;  leave = l;  set = s;  value = v;
    if (s)            want = (v > 200) ? 200 : v;
    else if (e && !l) begin if (want > 0)   want--; end
    else if (l && !e) begin if (want < 200) want++; end
    @(negedge clk);
    check();
  endtask

  task check();
    if (free !== want || full !== (want == 0)) begin
      errors++;
      if (errors <= 5) $display("%0.0f ns: free = %0d, full = %b, expected %0d", $realtime, free, full, want);
    end
  endtask

  initial begin
    repeat (2) @(negedge clk);  check();             // the reset value
    rst_n = 1;
    cycle(0, 1, 0, 0);                               // leave an empty car park
    repeat (205) cycle(1, 0, 0, 0);                  // fill it, and try to go on
    repeat (205) cycle(0, 1, 0, 0);                  // and back
    repeat (5) cycle(1, 1, 0, 0);                    // both at once
    cycle(0, 0, 1, 255);                             // too large
    cycle(1, 0, 1, 77);                              // set wins
    cycle(0, 1, 1, 77);
    repeat (5000) cycle($urandom, $urandom, $urandom_range(15) == 0, $urandom);
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
```

Bug 7, going above 200, is found by the very first cycle after the reset. Bug 6 needs a full car park, which is 200 cars away. Random traffic goes up and down and rarely gets there by itself, so the test has to drive there on purpose, or load a small number with `set`. Bug 8 is at 127, a place with no meaning at all. Only a sweep through the whole range is sure to find it.

</details>

### Exercise 3: break your own design

**What to do.** Take your `uart_tx.sv` from session 8 and find out how good its testbench is.

1. Save your work first, so that you can go back:

```bash
git add -A
git commit -m "before the experiments"
```

2. Put one bug into `labs/08_state_machines/ex/uart_tx.sv`. For example, use `CLKS` where it should be `CLKS - 1`.
3. Run the test and write down whether it finds the bug:

```bash
scripts/sim.sh labs/08_state_machines/ex/uart_tx.sv
```

4. Go back to the good version:

```bash
git checkout labs/08_state_machines/ex/uart_tx.sv
```

5. Do steps 2 to 4 again with two bugs of your own.

**Done when** you have tried three bugs. If the test missed one, what would you have to add to it?

<details>
<summary>Ideas for bugs</summary>

- Send the highest bit first.
- Accept `start` while `busy` is 1.
- Make the stop bit one cycle too short.
- Forget to set `tx` to 1 in the reset.

The testbench compares `tx` and `busy` in every cycle, and it sets `start` and `data` to random values during a frame, so it should find all four. With our solution it does.

</details>

Next: [session 10, debugging](05_debugging.md)
