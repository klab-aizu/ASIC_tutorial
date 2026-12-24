# Basics 5: how to do an exercise

In this guide you do one exercise from the beginning to the end. All others in the course work in the same way.

| | |
|---|---|
| You need | [Basics 1 to 4](01_first_circuit.md) |
| You change | `labs/00_basics/ex/stairs.sv` |
| Tools | ModelSim and Genus, through the scripts |

## What an exercise looks like

Every exercise in this course has these parts:

- **What to build**: the task in words, usually with an example.
- **File**: the file that you change. It exists already, with the correct pins, and there is a `TODO` where your code goes.
- **Run**: the command that tests it.
- **Done when**: what you see if your solution is right.
- **Hint** and **Solution**: folded away. Click on the triangle to open them.

Some exercises are done on paper. They say so.

## The exercise

**What to build.** The light on the stairs has two switches, `bottom` and `top`. If you use either of them, the light changes. So the light is on when exactly one of the two switches is 1.

| `bottom` | `top` | `light` |
|---|---|---|
| 0 | 0 | 0 |
| 1 | 0 | 1 |
| 0 | 1 | 1 |
| 1 | 1 | 0 |

**File:** `labs/00_basics/ex/stairs.sv`

**Run:** `scripts/sim.sh labs/00_basics/ex/stairs.sv`

**Done when** the last line is `RESULT: PASS`.

Now step by step.

## Step 1: look at the file

```bash
cd ~/WORKSPACE/rtl_design
source scripts/setup/env.sh
gedit labs/00_basics/ex/stairs.sv &
```

```systemverilog
module stairs (
  input  logic bottom,
  input  logic top,
  output logic light
);
  assign light = 0;   // TODO: replace the 0 by the right expression
endmodule
```

The pins are given. Don't change their names, because the testbench uses them. Your work is the line with the `TODO`.

## Step 2: run the test before you change anything

```bash
scripts/sim.sh labs/00_basics/ex/stairs.sv
```

```
ok     bottom 0  top 0  light 0
WRONG  bottom 1  top 0  light 0, expected 1
WRONG  bottom 0  top 1  light 0, expected 1
ok     bottom 1  top 1  light 0
RESULT: FAIL, 2 errors
```

The test fails, and it should, because nothing is built yet. But now you know that the command works, and you have seen what a failing test looks like. It says which inputs were wrong, what your circuit gave, and what was expected.

## Step 3: think, then write

Compare the truth table with the operators in [Basics 3](03_the_language.md). Which one gives 1 if the two bits are different? Change the line, save the file, and run the same command again.

If you see a line with `Error`, it's a typing mistake. Look at the line number. If you see `WRONG`, the text is correct but the circuit does something else. Repeat until the last line says:

```
RESULT: PASS
```

<details>
<summary>Hint</summary>

It's the operator XOR.

</details>

<details>
<summary>Solution</summary>

```systemverilog
// labs/00_basics/ex/stairs.sv
module stairs (
  input  logic bottom,
  input  logic top,
  output logic light
);
  assign light = bottom ^ top;
endmodule
```

`bottom != top` gives the same circuit.

</details>

## Step 4: synthesize it

Not every exercise asks for this, but it's always interesting:

```bash
scripts/synth.sh labs/00_basics/ex/stairs.sv
```

You get the table with area and delay. The column `FFs` has to be 0, since this circuit doesn't remember anything.

Some exercises have a budget, a limit for area and delay. Then the script prints one more line, `BUDGET: PASS` or `BUDGET: FAIL`, and you have to pass both the test and the budget.

## Step 5: save your work

```bash
git add labs/00_basics/ex/stairs.sv
git commit -m "Basics 5: stairs"
```

If Git answers `Please tell me who you are`, it wants a name for your commits. Give it one, once per computer, and repeat the commit:

```bash
git config --global user.name "Your Name"
git config --global user.email "you@example.com"
```

The commit keeps the file in your own branch `my-work`, only on your computer. If you break something later and want the last saved version back:

```bash
git checkout labs/00_basics/ex/stairs.sv
```

Be careful, this command throws away the changes that you haven't committed.

## When you are stuck

1. Read the first error again, slowly.
2. Look at the waves: the same `sim.sh` command with `gui` at the end. Then click on the tab `Wave` and press `f`.
3. Open the hint.
4. After half an hour, open the solution. Read it, close it, and write your own version from memory.

You are ready for the course.

Next: [session 1, space and time](../01_hardware_thinking/01_space_and_time.md)
