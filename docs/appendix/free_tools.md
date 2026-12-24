# The free route: Icarus Verilog and Yosys

All labs also work without a commercial licence. Icarus Verilog simulates, GTKWave shows the waves, and Yosys synthesizes. `sim.sh` and `synth.sh` notice when ModelSim or Genus is missing and use these instead, so the commands in the guides stay the same.

## Install them on Linux

If you have [conda](https://docs.conda.io), this needs no admin rights. It also works on old systems such as CentOS 7:

```bash
conda create -y -p ~/WORKSPACE/free_tools -c litex-hub -c conda-forge --override-channels yosys iverilog gtkwave
```

Add this line to `scripts/setup/site.sh`:

```bash
export PATH=~/WORKSPACE/free_tools/bin:$PATH
```

On a recent Ubuntu or Debian, `sudo apt install iverilog gtkwave yosys` should do as well. The SystemVerilog in the labs needs Icarus 12 or newer, so check with `iverilog -V`.

## Install them on Windows

Install [Icarus Verilog for Windows](https://bleyer.org/icarus/), which includes GTKWave, and get Yosys through Python:

```bash
pip install yowasp-yosys
```

Run the scripts in Git Bash. The other way is WSL with the Linux instructions.

## Check

```bash
source scripts/setup/env.sh
scripts/setup/check.sh
scripts/sim.sh labs/01_space_and_time/swap.sv
scripts/synth.sh labs/03_first_synthesis/fulladd4.sv
```

If you have both kinds of tool, choose the free one with a variable:

```bash
SIM=iverilog scripts/sim.sh labs/02_combinational/alu.sv
SYN=yosys scripts/synth.sh labs/02_combinational/alu.sv
```

## What is missing

Sessions 17 to 19 and 27 measure power or look at paths with PrimeTime, and there is no free replacement for it in this course. The scripts `power.sh` and `timing.sh` need Genus, ModelSim and PrimeTime. Session 28 needs all three as well. With the free tools you can read it, simulate the RTL with `scripts/sim.sh labs/28_hand_off/tb_reader.sv`, synthesize the chip with `scripts/synth.sh labs/28_hand_off/reader.sv` (30459 um<sup>2</sup> with Yosys), and do exercises 1 and 3. Everything else in these sessions works, and the guides print our numbers, so you can follow the comparisons.

## What is different

The numbers. We synthesized some designs of part A with both, always with a limit of 10 ns:

| Design | Genus area, um<sup>2</sup> | Genus delay, ns | Yosys area, um<sup>2</sup> | Yosys delay, ns |
|---|---|---|---|---|
| mux2 | 74 | 0.78 | 90 | 0.88 |
| fulladd4 | 73 | 3.29 | 98 | 2.35 |
| pick_then_add | 317 | 5.73 | 414 | 4.15 |
| alu | 995 | 7.41 | 1077 | 4.68 |
| sum4_time | 463 | 7.32 | 523 | 3.63 |
| gray (solution) | 1662 | 9.06 | 3221 | 8.00 |

Yosys gives larger circuits here. It doesn't use the full adder cells of the library, and it doesn't slow a circuit down as far as Genus does to save area. The comparisons in the guides mostly come out the same way, but the differences between two versions can be smaller or larger. For exercises with a budget, `synth.sh` allows 70% more area and delay when it uses Yosys.

The delay is measured by ABC, the part of Yosys that chooses the cells. For designs with registers it leaves out the time that the flip-flops need themselves.

Icarus sometimes prints `sorry: constant selects in always_* processes are not currently supported`. The script hides this message. The result is still right.
