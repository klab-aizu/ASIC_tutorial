# Basics 4: gates from Genus

In this guide you turn your circuit into gates, typing the commands one by one, and read the two most important reports.

| | |
|---|---|
| You need | `my/basics/press.sv` from [Basics 1](01_first_circuit.md) |
| You make | `my/basics/press_gates.v` |
| Tool | Genus, from Cadence |

## What synthesis is

A simulator only pretends that your circuit exists. To build it, somebody has to choose real parts. A chip factory offers a catalogue of small finished circuits called cells: AND gates, OR gates, flip-flops, each in several sizes. A synthesis tool reads your text and finds a set of cells that does the same.

Our tool is Genus. (Another well-known one is Design Compiler from Synopsys. The steps are the same there, and the commands have other names.) Our catalogue is the open SKY130 library, which you downloaded in the setup.

## Step 1: start Genus

```bash
cd ~/WORKSPACE/rtl_design
source scripts/setup/env.sh
cd my/basics
genus
```

After some seconds it waits for you with this prompt:

```
@genus:root: 1>
```

From now on you type commands for Genus, not for Linux. The language is called Tcl. Type the following commands one at a time and press Enter after each. Genus prints a lot. Look only for lines that start with `Error`.

## Step 2: load the catalogue

```tcl
set_db init_lib_search_path $env(SC)/lib
set_db library sky130_fd_sc_hd__ss_100C_1v60.lib
```

The first line says in which folder the cells are. `SC` was set by `env.sh`. The second one loads the file that describes them: what each cell does, how large it is and how fast. You will see some warnings about the file here, and they do no harm.

The name of the file ends in `ss_100C_1v60`. It describes slow transistors at 100 °C and 1.60 V. This is one of the slowest cases, and we use it in the whole course. A real chip has to be fast enough in all cases, and session 28 checks the others.

## Step 3: load your design

```tcl
read_hdl -language sv press.sv
elaborate press
```

`read_hdl` reads the text and checks it. `elaborate` builds the circuit in memory, but still with ideal parts that no factory makes.

## Step 4: say how fast it has to be

```tcl
create_clock -name clk -period 10
set_input_delay 0 -clock clk [all_inputs]
set_output_delay 0 -clock clk [all_outputs]
```

This gives the circuit 10 ns from its inputs to its outputs. Such lines are called constraints. Our little circuit has no clock, so this one exists only on paper, as a way to give a time limit. If you give no limit at all, Genus doesn't know whether it should save area or be fast.

## Step 5: synthesize

```tcl
syn_generic
syn_map
syn_opt
```

The first command simplifies the logic. The second one chooses the cells. The third one improves the result until it meets the time limit with as little area as possible. For our circuit this takes a few seconds, for a large chip it takes hours.

## Step 6: which cells did it take?

```tcl
report_gates
```

```
          Gate           Instances  Area               Library
---------------------------------------------------------------------------
sky130_fd_sc_hd__and2_0          1  6.256    sky130_fd_sc_hd__ss_100C_1v60
---------------------------------------------------------------------------
total                            1  6.256
```

One cell: `and2`, an AND gate with two inputs. That's what you asked for with `&`. All names start with `sky130_fd_sc_hd__`, which you can ignore. The `_0` at the end is the size, here the smallest one.

The area is 6.256 square microns. One micron is a thousandth of a millimetre, so about 160000 of these gates fit into a square millimetre.

## Step 7: how fast is it?

```tcl
report_timing
```

The report has a head with a lot of numbers, and a table at the end:

```
# Timing Point   Flags   Arc   Edge          Cell            Fanout Load Trans Delay Arrival Instance
#                                                                   (fF)  (ps)  (ps)   (ps)  Location
#-----------------------------------------------------------------------------------------------------
  right          -       -     F     (arrival)                    1  1.8     0     0       0    (-,-)
  g11__2398/X    -       B->X  F     sky130_fd_sc_hd__and2_0      1  0.3    44   229     229    (-,-)
  run            -       -     F     (port)                       -    -     -     0     230    (-,-)
```

Read it from top to bottom. The signal starts at the pin `right` at time 0. It goes through the AND gate, which takes 229 ps (picoseconds, 1000 of them are 1 ns). It arrives at the pin `run` after 230 ps.

In the head there is a line `Slack:= 9770`. The slack is the time that is left: 10000 ps were allowed and 230 were used. A positive slack is good. If it's negative, the circuit is too slow.

## Step 8: look at it

For this step you need a screen (VNC).

```tcl
gui_show
gui_sv_load [get_db designs]
```

A window opens and shows the schematic, the drawing of your circuit: two inputs, one AND gate, one output. Zoom with the mouse wheel.

Then save the result and leave:

```tcl
write_hdl > press_gates.v
exit
```

## Step 9: read the result

Back in Linux, look at the file:

```bash
cat press_gates.v
```

```systemverilog
module press(left, right, run);
  input left, right;
  output run;
  wire left, right;
  wire run;
  sky130_fd_sc_hd__and2_0 g11__2398(.A (left), .B (right), .X (run));
endmodule
```

This is Verilog again, and you can read it: a module, and in it one copy of the cell `and2_0`, with its pins connected to your wires. It's called a netlist. The next tool in a chip project, the one that places the cells on the silicon, reads this file.

## Now the lamp

The same with a clock. The commands are ready in a file, so that you don't have to type them again. Copy it, together with the design:

```bash
cp ../../labs/00_basics/blink.sv ../../labs/00_basics/genus_blink.tcl .
cat genus_blink.tcl
genus -files genus_blink.tcl
```

`cat` shows you the file. It has the same commands as above, with `blink` instead of `press`. The only difference is that this design has a real clock, so `create_clock` gets the name of its pin. `-files` runs all the commands, and then Genus waits for you.

Before you read on: how many cells do you expect? In the code there is a flip-flop, and a `~` that turns the value around.

```
           Gate            Instances   Area               Library
-----------------------------------------------------------------------------
sky130_fd_sc_hd__dfrbp_1          1  28.778    sky130_fd_sc_hd__ss_100C_1v60
-----------------------------------------------------------------------------
total                             1  28.778
```

Only one. `df` is the flip-flop, and `r` says that it has a reset. This one has two outputs, the stored value and its opposite, so Genus didn't need a gate for the `~`. Show it, and then leave with `exit`:

```tcl
gui_show
gui_sv_load [get_db designs]
```

![The schematic of blink](images/blink_schematic.png)

*Fig. 1. The flip-flop in Genus. The second output goes back to the data input.*

And compare the areas: 28.8 for remembering one bit, 6.3 for the AND gate. Memory is expensive. This will come back in almost every session.

## The short way

From now on a script types these commands for you:

```bash
cd ~/WORKSPACE/rtl_design
scripts/synth.sh labs/00_basics/press.sv labs/00_basics/blink.sv
```

```
design             param    limit ns   area um2   delay ns   cells    FFs
press              -              10          6       0.38       1      0
blink              -              10         29       1.06       1      1
```

| Column | Meaning |
|---|---|
| `design` | the module |
| `param` | a setting of the design, `-` if there is none. You'll meet it in session 5. |
| `limit ns` | the time that you allow, 10 ns if you say nothing |
| `area um2` | the sum of all cells, in square microns |
| `delay ns` | the time that the slowest path needs |
| `cells` | the number of cells |
| `FFs` | how many of them are flip-flops, so how many bits the circuit remembers |

The delay of `press` is 0.38 ns here, and it was 0.23 ns before. The script assumes that a real gate drives the inputs and that a real wire hangs at the output, and both take time.

The reports from steps 6 and 7 are saved as files, one folder for each design:

```bash
cat work/synth/press_10/gates.rpt
cat work/synth/press_10/timing.rpt
```

The commands that the script uses are in `scripts/lib/genus.tcl`. You now know almost all of them.

<details>
<summary>No Genus? The free tools</summary>

`scripts/synth.sh` uses Yosys if there is no Genus, and prints the same table. The numbers are a bit different. Read steps 2 to 9 to understand what happens, and then run the commands from "The short way".

</details>

Next: [Basics 5, how to do an exercise](05_an_exercise.md)
