# Set up and look around

After this guide you can simulate and synthesize a design with one command each.

You need two kinds of tool. A simulator shows what your circuit does, and a synthesis tool turns your code into real gates and tells you how large and how fast they are. We use ModelSim and Genus. From session 17 on, PrimeTime from Synopsys measures timing and power, and you can set it up when you get there. If you have no licence for them, the same commands work with free tools: follow [the free route](../appendix/free_tools.md) and come back here.

What you should know already: a bit of programming in any language, and binary numbers. You don't need any Verilog, ModelSim or Genus. The five guides after this one, the Basics, teach them from zero.

## Get the files

Open a terminal and type these lines one after the other:

```bash
mkdir -p ~/WORKSPACE
cd ~/WORKSPACE
git clone -b rtl-design-in-depth --single-branch https://github.com/klab-aizu/ASIC_tutorial.git rtl_design
cd rtl_design
git checkout -b my-work
```

The last line makes a branch for your own solutions. You can commit there as often as you like.

## Tell it where the tools are

```bash
cp scripts/setup/site.example.sh scripts/setup/site.sh
```

Open `site.sh`. If your lab has a script that sets up its tools, `source` it there. Otherwise set `PATH` and the licence variables as shown in the comments. Git ignores this file, so your licence settings stay on your computer.

Then load everything. You need this line in every new terminal:

```bash
source scripts/setup/env.sh
```

## Get the cells

Synthesis builds your circuit from cells that a factory can make. We use the open SKY130 library, which is made for a 130 nm process:

```bash
scripts/setup/get_pdk.sh
scripts/setup/check.sh
```

If you have done the [SKY130 tutorial](https://github.com/klab-aizu/ASIC_tutorial/tree/sky130-in-depth) on this computer, the cells are already there and the first command says so. `check.sh` should end with `Everything is ready.`

## The two commands

Every session has a folder in `labs/`. Simulate a design by giving its name:

```bash
scripts/sim.sh labs/01_space_and_time/swap.sv
```

```
loaded:        a = 3, b = 7
1 cycle later: a = 7, b = 3
RESULT: PASS
```

The script compiles `swap.sv` together with `tb_swap.sv` from the same folder. A file that starts with `tb_` is a testbench: it gives values to the design and looks at the answer. Put `gui` at the end of the command to see the waves.

Now synthesize:

```bash
scripts/synth.sh labs/02_combinational/mux4.sv
```

```
design             param    limit ns   area um2   delay ns   cells    FFs
mux4               -              10        173       1.45      20      0
```

This takes about half a minute, most of it for starting Genus. You get the area in square microns, the delay of the slowest path, the number of cells, and how many of them are flip-flops. If you see both tables, everything works. You don't have to understand them yet. The [Basics](../00_basics/01_first_circuit.md) explain what happens here.

You can give several designs and several time limits at once, and then compare the lines of the table. We will do that all the time. The detailed reports are in `work/synth/`, one folder for each run.

## How to work through a session

Whenever a guide asks you to guess a number, write your guess down before you run the tool. A wrong guess is useful, because finding out why it was wrong is how you learn to see the hardware behind the code.

Each session ends with exercises. For every exercise the guide tells you what to build, which file to change, which command to run, and what you see when it's right. [Basics 5](../00_basics/05_an_exercise.md) does one with you from beginning to end.

Hints and solutions are folded away under each exercise. Open the solution when your own version passes, or after you have been stuck for half an hour.

## If something doesn't work

| What you see | What to do |
|---|---|
| `Run: source scripts/setup/env.sh` | a new terminal, load the settings again |
| `There is no testbench ...` | the design is not made for simulation alone. Look for a `tb_` file in the folder. |
| `zstd not found` | `get_pdk.sh` needs this program to unpack the cells. Install it with `conda install zstd` or your package manager. |
| `Synthesis failed` | read the first line with `Error` in `work/synth/run_0.log` |
| a message about a licence | all licences are in use, or `site.sh` points to the wrong server |
| `Another synthesis is still running` | wait for it, or look for a forgotten Genus window |

Next: [Basics 1, your first circuit](../00_basics/01_first_circuit.md)
