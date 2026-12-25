# FPGA design with Vivado and the KV260

[Tiếng Việt](README.vi.md)

A course for people who can write simple RTL and have never used an FPGA. You work in the Vivado window, step by step, with a picture for each step.

If SystemVerilog is new for you, do the [RTL design course](https://github.com/klab-aizu/ASIC_tutorial/tree/rtl-design-in-depth) first. Its Basics and parts A to C are enough.

## What you need

- Vivado 2022.1 on Windows or Linux. Another version works too, but some windows look different.
- The Kria KV260 board, from session 3 on. Sessions 1 and 2 only need a computer.

Get the files:

```bash
git clone --branch fpga-kv260 --single-branch https://github.com/klab-aizu/ASIC_tutorial.git fpga_kv260
```

Use a short path without spaces, such as `D:/fpga_kv260`. Make an empty folder `work` in it for your Vivado projects. Git ignores this folder.

## Sessions

**Part A: getting started**

1. [Inside the FPGA](docs/01_getting_started/01_inside_the_fpga.md): what a LUT is, and where five gates end up on the chip
2. [From RTL to the bitstream](docs/01_getting_started/02_first_bitstream.md): a blinking LED with a simulation, a clock from the processor, and a pin
3. [Your design on the board](docs/01_getting_started/03_the_board.md): Linux and PYNQ on the KV260, and a few lines of Python that load the bitstream
4. [Buttons and LEDs on the screen](docs/01_getting_started/04_vio.md): look into the running circuit from Vivado, and why a button is harder than it looks

**Part B: RTL for an FPGA** (no board needed)

5. [How your code becomes LUTs](docs/02_rtl_for_fpgas/05_code_to_luts.md): know the size of a circuit before Vivado tells you, and the price of a reset
6. [Multiply with DSPs](docs/02_rtl_for_fpgas/06_dsp.md): when Vivado takes a DSP, and how a calculation runs at 500 MHz
7. [Memories](docs/02_rtl_for_fpgas/07_memories.md): LUTs, block RAM or UltraRAM, and the mistakes that cost thousands of flip-flops
8. [A filter, for an ASIC and for an FPGA](docs/02_rtl_for_fpgas/08_filter.md): the same filter 8 times faster, only by changing its shape

**Part C: timing and debugging**

9. [Clocks and timing reports](docs/03_timing_and_debug/09_timing_reports.md): tell Vivado your clock, and read the slowest path line by line
10. [Repair the slow paths](docs/03_timing_and_debug/10_faster.md): from 100 to more than 400 MHz, and which medicine helps for which path
11. [More than one clock](docs/03_timing_and_debug/11_clocks.md): make new clocks, and bring signals safely from one to another
12. [Find an error on the running chip](docs/03_timing_and_debug/12_ila.md): an error that the simulation doesn't see, caught with the ILA (with the board)

**Part D: together with the ARM processor** (with the board)

13. [Your circuit as a Python object](docs/04_with_the_arm/13_axi_lite.md): registers with AXI-Lite, and the gcd circuit from the RTL course, called from Python
14. [A stream of data](docs/04_with_the_arm/14_axi_stream.md): AXI-Stream, and what happens if you ignore `ready` (in the simulator)
15. [Let the DMA carry the data](docs/04_with_the_arm/15_dma.md): send a whole photo through your circuit
16. [How fast is it?](docs/04_with_the_arm/16_performance.md): from 400 to more than 3600 MB/s, and why small transfers are slow

**Part E: read digits** (with the board)

17. [The digit reader on the chip](docs/05_digit_reader/17_reader.md): the neural network from the RTL course reads 200 handwritten digits
18. [Find what is slow](docs/05_digit_reader/18_faster.md): counters show the bottleneck, and a new structure makes it 24 times faster
19. [Sixteen readers](docs/05_digit_reader/19_many_readers.md): fill half of the chip and read 19.5 million digits in a second
20. [Was it worth it?](docs/05_digit_reader/20_compare.md): a fair race against the four ARM cores, in speed, energy and answering time

## Folders

| Folder | Content |
|---|---|
| `docs` | the guides |
| `labs` | the code for each session, and the exercises in `ex` |
| `docs/figures` | the sources of the pictures |
| `docs/vi` | the Vietnamese guides. `python scripts/lib/check_translation.py` lists those that no longer match the English ones |
