# Basics 2: simulate it in ModelSim

In this guide you give values to your circuit and watch what it does, first as text and then as waves.

| | |
|---|---|
| You need | `my/basics/press.sv` from [Basics 1](01_first_circuit.md) |
| You make | `my/basics/tb_press.sv` |
| Tool | ModelSim |

## Why another file

The circuit `press` can't do anything alone, because nobody presses its buttons. In a simulation, a second module does that. It's called a testbench. It gives values to the inputs and looks at the output.

![The testbench around the circuit](images/tb_around.svg)

*Fig. 1. The testbench `tb_press` contains a copy of your circuit, a part that gives values, and a part that prints.*

A testbench never becomes hardware. It exists only on your computer.

## Step 1: write the testbench

Go to your folder. In a new terminal, load the settings first:

```bash
cd ~/WORKSPACE/rtl_design
source scripts/setup/env.sh
cd my/basics
```

Make a file `tb_press.sv` with this text:

```systemverilog
module tb_press;
  logic left, right, run;

  press dut (.left(left), .right(right), .run(run));

  initial begin
    left = 0;  right = 0;
    #10 $display("left %b  right %b  run %b", left, right, run);
    left = 1;  right = 0;
    #10 $display("left %b  right %b  run %b", left, right, run);
    left = 0;  right = 1;
    #10 $display("left %b  right %b  run %b", left, right, run);
    left = 1;  right = 1;
    #10 $display("left %b  right %b  run %b", left, right, run);
    $finish;
  end
endmodule
```

What is new here:

| Text | What it says |
|---|---|
| `module tb_press;` | A module without pins. Nothing is outside of it. |
| `logic left, right, run;` | Three wires inside the testbench. |
| `press dut (...)` | Put one copy of the circuit `press` here and call it `dut`, for "device under test". |
| `.left(left)` | Connect the pin `left` of the circuit (after the dot) to the wire `left` of the testbench (in brackets). |
| `initial begin ... end` | Do these lines one after the other, once, when the simulation starts. |
| `#10` | Wait 10 nanoseconds. |
| `$display("... %b", left)` | Print a line. Each `%b` is replaced by a value in binary. It's like `printf` in C. `%0d` prints a decimal number and `%h` a hexadecimal one. |
| `$finish;` | Stop the simulation. |

The lines inside `initial` really run in order, like a program. This is allowed in a testbench. A circuit is described differently, as you saw in Basics 1.

## Step 2: run it as text

```bash
vlog press.sv tb_press.sv
vsim -c tb_press -do "run -all; quit"
```

The first command compiles both files. The second one starts the simulator: `-c` means without a window, `tb_press` is the module to simulate, and the text after `-do` contains the commands for the simulator. `run -all` runs until `$finish`.

Between many other lines you find these:

```
# left 0  right 0  run 0
# left 1  right 0  run 0
# left 0  right 1  run 0
# left 1  right 1  run 1
```

Compare them with the truth table of Basics 1. They have to agree in every line.

## Step 3: run it with waves

Text is fine for four lines. For anything longer you want a picture. For this step you need a screen, so use the desktop of the server (VNC) and not a plain SSH terminal.

```bash
vsim -voptargs=+acc -onfinish stop tb_press &
```

- `-voptargs=+acc` keeps all signals visible. Without it, ModelSim removes signals to be faster, and you will search for them in vain.
- `-onfinish stop` keeps the window open at `$finish`. Without it, ModelSim asks whether you want to quit, and if you say yes, everything is gone.

![The ModelSim window](images/modelsim_window.png)

*Fig. 2. The window after the start. Your version may have other icons, but the parts are the same.*

Now do these six things:

1. In the part `Sim` on the left, click on `tb_press`. The part `Objects` shows its signals: `left`, `right` and `run`. They are all `x`, which means "no value yet", because no time has passed.
2. In `Objects`, click on `left`, hold the Shift key and click on `run`. All three are selected.
3. Click on them with the right mouse button and choose `Add Wave`. The names appear in the `Wave` part.
4. Click into the `Transcript` at the bottom, type `run -all` and press Enter.
5. ModelSim now shows the source file, with an arrow at `$finish`. This confuses everybody the first time. Click on the tab `Wave` below the window to get back to the waves.
6. Press the key `f` while the mouse is over the waves. This shows the whole time from beginning to end.

![The waves of the four cases](images/press_wave.png)

*Fig. 3. Each row is a signal, and time goes from left to right. A high line is 1, a low line is 0.*

Between 0 and 10 ns both inputs are 0. At 10 ns `left` goes up and `run` stays down. From 30 ns on both are 1, and `run` is 1.

## Step 4: read a value at a certain time

Click somewhere into the waves. A yellow line appears, the cursor, and the column `Msgs` shows the value of each signal at this time. Click at about 15 ns and read the three values: 1, 0, 0.

More things that you will need often:

| You want to | Do this |
|---|---|
| see everything | press `f` |
| zoom in, zoom out | press `i`, press `o` |
| go to the next change of a signal | click on its name, then press Tab |
| see numbers in decimal | right mouse button on the name, `Radix`, `Unsigned` |
| remove a signal | click on its name, press Delete |

## Step 5: change something and run again

Leave the window open. In `tb_press.sv`, add these two lines before `$finish;` and save:

```systemverilog
    left = 0;  right = 1;
    #10 $display("left %b  right %b  run %b", left, right, run);
```

Then type this into the `Transcript`:

```tcl
vlog press.sv tb_press.sv
restart -f
run -all
```

`restart -f` goes back to time 0 and keeps your signals in the wave window. Click on the tab `Wave` and press `f`. The waves are now 50 ns long, and at the end `run` goes back to 0.

To leave ModelSim, type `quit -f`.

## The short way

From session 1 on you don't type all this any more. A script does it:

```bash
cd ~/WORKSPACE/rtl_design
scripts/sim.sh labs/00_basics/press.sv
```

```
left 0  right 0  run 0
left 1  right 0  run 0
left 0  right 1  run 0
left 1  right 1  run 1
```

It looks for `tb_press.sv` next to `press.sv`, makes the library in `work/sim/`, compiles, runs, and shows only the lines that the testbench prints. With `gui` at the end, it opens the window, adds the signals and runs the test:

```bash
scripts/sim.sh labs/00_basics/press.sv gui
```

You only have to click on the tab `Wave`. The scripts are always started from the folder `rtl_design`, not from inside `labs`.

## What you know now

- A testbench gives values to the design and looks at the result.
- `vlog` compiles, `vsim` simulates, `run -all` lets the time pass.
- `scripts/sim.sh` does all this in one line.

<details>
<summary>No ModelSim? The free tools</summary>

```bash
iverilog -g2012 -o press.out press.sv tb_press.sv
vvp press.out
```

For waves, use `scripts/sim.sh labs/00_basics/press.sv gui`. It opens GTKWave. Click on `tb_press` at the top left, select the signals below, and click on `Append`.

</details>

Next: [Basics 3, the language](03_the_language.md)
