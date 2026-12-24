# RTL design: from the first gate to an accelerator

[Tiếng Việt](README.vi.md)

A course in digital design for people who can program a little and have never designed a circuit. At the end you take an algorithm, decide how the hardware should look, write it in SystemVerilog, prove that it works, and synthesize it.

The first five guides teach the language and the tools from zero. After that, every design gets a price in square microns and nanoseconds, and most sessions ask you to guess it first. This is how you learn to see the circuit behind the code.

The tools are ModelSim and Genus with the open SKY130 cells, and from session 17 on also PrimeTime for timing and power. Without a licence, [the free route](docs/appendix/free_tools.md) runs the same commands with Icarus Verilog and Yosys.

## Sessions

Start with the [setup](docs/00_setup/01_setup.md). Then work through the sessions in order. If you already know Verilog, ModelSim and Genus, skip the Basics, but read number 5, which shows how the exercises work.

**Basics: for total beginners**

1. [Your first circuit](docs/00_basics/01_first_circuit.md): write eight lines of SystemVerilog and compile them
2. [Simulate it in ModelSim](docs/00_basics/02_modelsim.md): a testbench, the window, the waves
3. [The language in small pieces](docs/00_basics/03_the_language.md): numbers, operators, `always_comb`, `always_ff`
4. [Gates from Genus](docs/00_basics/04_genus.md): synthesis step by step, and how to read the reports
5. [How to do an exercise](docs/00_basics/05_an_exercise.md): one exercise from beginning to end

**Part A: thinking in hardware**

1. [Space and time](docs/01_hardware_thinking/01_space_and_time.md): everything works at once, and what a clock is for
2. [Combinational logic](docs/01_hardware_thinking/02_combinational.md): gates, multiplexers, and your first own circuits
3. [From code to gates](docs/01_hardware_thinking/03_first_synthesis.md): area, delay, and what the tool does for you
4. [Numbers](docs/01_hardware_thinking/04_numbers.md): widths, signs, overflow, fixed point
5. [What arithmetic costs](docs/01_hardware_thinking/05_arithmetic.md): adders, multipliers, and a price list

**Part B: time and state**

6. [Flip-flops and the clock](docs/02_time_and_state/01_flip_flops.md): registers, reset, and how fast a clock can be
7. [Counters and shift registers](docs/02_time_and_state/02_counters.md): wait, count, and collect bits
8. [State machines](docs/02_time_and_state/03_state_machines.md): from words to a diagram to code
9. [Testbenches](docs/02_time_and_state/04_testbenches.md): models, random tests, and testing the test
10. [Debugging](docs/02_time_and_state/05_debugging.md): a method, and five bugs to use it on

**Part C: building blocks**

11. [Datapath and controller](docs/03_building_blocks/01_datapath_control.md): from a loop to a circuit
12. [Handshakes](docs/03_building_blocks/02_handshakes.md): valid and ready, and what they cost
13. [FIFOs](docs/03_building_blocks/03_fifo.md): queues, and how deep they have to be
14. [Memories](docs/03_building_blocks/04_memories.md): register files, SRAM, and the late answer
15. [Arbiters](docs/03_building_blocks/05_arbiters.md): several users, one unit
16. [Clock domains](docs/03_building_blocks/06_clock_domains.md): how signals get from one clock to another

**Part D: trade-offs**

17. [Throughput, latency, area and power](docs/04_trade_offs/01_trade_offs.md): four numbers for every design, and how to measure them
18. [Pipelining](docs/04_trade_offs/02_pipelining.md): a faster clock, and its price
19. [One filter in four ways](docs/04_trade_offs/03_filter.md): the same formula as four circuits

**Part E: from algorithm to RTL**

20. [The method](docs/05_algorithm_to_rtl/01_method.md): seven steps from a formula to a circuit
21. [Square roots and angles](docs/05_algorithm_to_rtl/02_roots_and_angles.md): find the result bit by bit, and unroll loops
22. [Matrix multiplication](docs/05_algorithm_to_rtl/03_matrix.md): one multiplier, four, and a systolic array
23. [Image convolution](docs/05_algorithm_to_rtl/04_convolution.md): process a picture while it streams through

**Part F: the accelerator**

24. [A network that reads digits](docs/06_accelerator/01_network.md): what a neural network calculates, and how many bits it needs
25. [The architecture](docs/06_accelerator/02_architecture.md): from a time limit to a plan with blocks
26. [The complete chip](docs/06_accelerator/03_chip.md): connect the blocks, read your own digits, find four bugs
27. [Make it better](docs/06_accelerator/04_better.md): balance, bursts, smaller numbers, and energy

**Part G: the hand-off**

28. [The hand-off](docs/07_hand_off/01_hand_off.md): constraints, the full synthesis, four corners, and a simulation of the finished gates

After the last session you can go on with the [backend course](https://github.com/klab-aizu/ASIC_tutorial/tree/backend-in-depth). There you turn the digit reader into a layout.

## Quick start

```bash
git clone -b rtl-design-in-depth --single-branch https://github.com/klab-aizu/ASIC_tutorial.git rtl_design
cd rtl_design
cp scripts/setup/site.example.sh scripts/setup/site.sh   # edit this one, see the setup guide
source scripts/setup/env.sh
scripts/setup/get_pdk.sh
scripts/sim.sh labs/01_space_and_time/swap.sv
```

The designs and exercises are in `labs/`, the guides in `docs/`. The tools write to `work/`, which Git ignores and you can delete at any time.

## Contributing

`python3 scripts/lib/test_solutions.py --synth` runs all solutions of the guides through their testbenches and budgets. Run it after every change. `python3 scripts/lib/check_translation.py` lists the Vietnamese guides in `docs/vi/` that no longer match the English ones. [docs/figures](docs/figures/README.md) explains how the pictures are made.

This repository is public. Keep PDK files, tool logs and licence settings out of it, and check `git status` before you commit.
