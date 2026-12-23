# Run the simulation

```bash
source scripts/setup/env.sh
scripts/sim/run_rtl.sh
```

A few seconds later, after a long list of `Reading` and `Writing` messages from the RAM model, you should get:

```
# RESULT: PASS (173 reply bytes checked)
```

## What just happened

The script makes a library with `vlib`, compiles everything with `vlog` and runs it with `vsim -c`. The `-c` keeps ModelSim in the terminal, without opening a window. The log ends up in `work/sim_rtl`.

Besides our own Verilog, `vlog` also compiles the RAM model from the PDK. If you ever write your own script and forget that file, `vsim` gives up with `Module 'sky130_sram_1kbyte_1rw1r_32x256_8' is not defined`.

## What the testbench does

`design/tb/tb_uart_sram.v` pretends to be the PC. It wiggles `rxd` bit by bit, exactly as a serial cable would, decodes whatever comes back on `txd`, and compares it with its own copy of the memory.

It starts gently, with one write and one read. Then it tries the first and last address, and addresses 1, 2, 4, 8 up to 128, so that every address bit gets used. It overwrites a word, writes random values to random places, sends a command that doesn't exist and sends a byte with a broken stop bit. At the end it reads back every word it wrote. There's a story behind that last step, which we'll get to in [the fourth guide](04_test_the_testbench.md).

## If it fails

If you see lots of `wrong reply` or `no reply` errors, first check that both sides run at the same speed. `CLKS_PER_BIT` in the design has to match the clock and the bit time at the top of the testbench.

If you change the test and `dout0` turns into X, check that you wrote to that address first. The RAM starts out with unknown contents, just as the real one would when you switch it on.

Next we'll [look at the waveforms](03_waveforms.md).
