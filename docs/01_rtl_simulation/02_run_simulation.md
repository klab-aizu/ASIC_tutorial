# Run the simulation

```bash
source scripts/setup/env.sh
scripts/sim/run_rtl.sh
```

This takes a few seconds. The RAM model prints a line for every access, and after those you should get:

```
# RESULT: PASS (173 reply bytes checked)
```

The script creates a library with `vlib`, compiles with `vlog` and runs the test with `vsim -c`, where `-c` means no window. The log is in `work/sim_rtl`.

`vlog` also has to compile the RAM model from the PDK. Without it, `vsim` stops with `Module 'sky130_sram_1kbyte_1rw1r_32x256_8' is not defined`.

## What the testbench does

`design/tb/tb_uart_sram.v` plays the PC. It drives `rxd` bit by bit, decodes the replies on `txd` and compares them with its own copy of the memory.

The first tests write and read single words: the first address, the last one, then 1, 2, 4, 8 up to 128 so that every address bit is used. One word is overwritten, and some random values go to random addresses. After that come an unknown command and a byte with a bad stop bit, which must both return `?`. At the end the testbench reads back every word it wrote, because [without that step it missed a bug](04_test_the_testbench.md).

## If it fails

Many `wrong reply` or `no reply` errors usually mean the two sides run at different speeds. `CLKS_PER_BIT` in the design has to match the clock and the bit time at the top of the testbench.

If you change the test and read back X, check that you wrote to that address first. The RAM contents are unknown until then, as in the real block.

Next: [look at the waveforms](03_waveforms.md)
