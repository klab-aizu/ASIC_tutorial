# Basics 1: your first circuit

In this guide you write a circuit with two inputs and one output, and let ModelSim check it for typing errors. You don't need to know anything about hardware.

| | |
|---|---|
| You need | a terminal, a text editor, and the [setup](../00_setup/01_setup.md) done |
| You make | `my/basics/press.sv` |
| Tool | ModelSim, only its compiler `vlog` |

## What we are doing here

A chip is a very large number of small electronic switches, connected by wires. A wire has a high or a low voltage, and we call that 1 or 0. Nobody draws all these switches by hand. We describe in text what the circuit should do, and programs turn the text into a circuit.

The text is written in a hardware description language. There are two common ones, Verilog and VHDL. We use SystemVerilog, which is the newer version of Verilog. When people say "Verilog" today, they often mean this one. The files end in `.sv`.

Every design in this course goes through the same steps:

![Write, simulate, synthesize](images/flow.svg)

*Fig. 1. You write the text. A simulator shows what the circuit does. When it works, a synthesis tool builds it from gates.*

This guide is about the first box. [Basics 2](02_modelsim.md) is about the second, and [Basics 4](04_genus.md) about the third.

## The task

A machine that presses metal sheets has two buttons, far away from each other. It may run only while both are pressed, so that both hands of the worker are in a safe place. We need a circuit with two inputs, `left` and `right`, and one output, `run`.

| `left` | `right` | `run` |
|---|---|---|
| 0 | 0 | 0 |
| 0 | 1 | 0 |
| 1 | 0 | 0 |
| 1 | 1 | 1 |

A table like this is called a truth table. It has one line for every combination of the inputs, so there is no doubt about what the circuit has to do. The small circuit with exactly this table is called an AND gate: `run` is 1 if `left` and `right` are 1.

## Step 1: open a terminal in the right folder

```bash
cd ~/WORKSPACE/rtl_design
source scripts/setup/env.sh
```

You have to do this in every new terminal. The first line goes to the folder of the course. The second one tells the terminal where the tools are. It prints nothing if all is well.

Now make a folder for your own files and go there:

```bash
mkdir -p my/basics
cd my/basics
```

## Step 2: write the file

Open a new file called `press.sv` in a text editor. If you don't have a favourite one, use `gedit`:

```bash
gedit press.sv &
```

The `&` gives you the terminal back while the editor is open. Type this, and type it yourself. Copying is faster, but your fingers learn the language too.

```systemverilog
// A machine that runs only while both buttons are pressed.
module press (
  input  logic left,
  input  logic right,
  output logic run
);
  assign run = left & right;
endmodule
```

Save the file.

## Step 3: read it line by line

| Line | What it says |
|---|---|
| `// A machine ...` | A comment. The tools ignore everything after `//`. |
| `module press (` | Here begins a circuit with the name `press`. Think of a box. |
| `input  logic left,` | The box has a pin called `left`, and a signal comes in there. |
| `input  logic right,` | Another input. |
| `output logic run` | A pin where a signal goes out. No comma after the last pin. |
| `);` | The list of pins is complete. |
| `assign run = left & right;` | Connect `run` to the output of an AND gate with the inputs `left` and `right`. `&` means AND. |
| `endmodule` | The end of the box. No semicolon here. |

`logic` is the type of a wire that carries 0 or 1. You'll write it for almost every signal.

![The box called press](images/press_box.svg)

*Fig. 2. The circuit that the eight lines describe.*

The `assign` line looks like a line of a program, but it doesn't run once and finish. It's a gate that is always there. If `left` changes, `run` changes right after it, at any time and as often as you like.

## Step 4: let ModelSim check it

ModelSim needs a folder in which it keeps the compiled designs. It's called a library, and by tradition its name is `work`. You make it once per folder:

```bash
vlib work
```

Then compile the file:

```bash
vlog press.sv
```

```
-- Compiling module press

Top level modules:
	press
Errors: 0, Warnings: 0
```

(There are a few more lines with the version and the time.) `Errors: 0` means that the text is correct SystemVerilog. It doesn't mean yet that the circuit does the right thing.

If the terminal says `vlog: command not found`, you forgot the `source` line from step 1.

## Step 5: make mistakes on purpose

You will see error messages every day, so meet them now, while you know what's wrong.

1. In `press.sv`, delete the semicolon at the end of the `assign` line. Save, and run `vlog press.sv` again:

```
** Error: (vlog-13069) press.sv(8): near "endmodule": syntax error, unexpected endmodule, expecting ';' or ','.
```

The number in brackets is the line. The tool says line 8, but the mistake is in line 7. It noticed only when it read the next word. So when the line in the message looks fine, look at the one above.

2. Put the semicolon back, and write `lefft` instead of `left` in the `assign` line. Save and compile:

```
** Error: press.sv(7): (vlog-2730) Undefined variable: 'lefft'.
```

This one is easy to read: there is no signal with this name.

3. Repair the file, and compile until you see `Errors: 0` again. You need the correct file in the next guide.

If there are many errors, always start with the first one. The others are often only consequences of it.

## What you know now

- A circuit is a `module` with inputs and outputs.
- `assign` connects an output to some logic, and it's always active.
- `vlib work` once, then `vlog file.sv` after every change.

A ready version of the file is `labs/00_basics/press.sv`, in case you want to compare.

<details>
<summary>No ModelSim? The free tools</summary>

Icarus Verilog checks the file with this command. If it prints nothing, there are no errors:

```bash
iverilog -g2012 -o press.out press.sv
```

You don't need `vlib`.

</details>

Next: [Basics 2, simulate it in ModelSim](02_modelsim.md)
