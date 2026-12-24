# FPGA design with Vivado and the KV260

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

This course is still being written. A session without a link isn't ready yet.

**Part A: getting started**

1. [Inside the FPGA](docs/01_getting_started/01_inside_the_fpga.md): what a LUT is, and where five gates end up on the chip
2. [From RTL to the bitstream](docs/01_getting_started/02_first_bitstream.md): a blinking LED with a simulation, a clock from the processor, and a pin
3. [Your design on the board](docs/01_getting_started/03_the_board.md): Linux and PYNQ on the KV260, and a few lines of Python that load the bitstream
4. [Buttons and LEDs on the screen](docs/01_getting_started/04_vio.md): look into the running circuit from Vivado, and why a button is harder than it looks

## Folders

| Folder | Content |
|---|---|
| `docs` | the guides |
| `labs` | the code for each session, and the exercises in `ex` |
| `docs/figures` | the sources of the pictures |
