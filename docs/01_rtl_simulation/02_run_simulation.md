# Run the simulation

## 1. Run it

```bash
source scripts/setup/env.sh
scripts/sim/run_rtl.sh
```

It finishes in a few seconds. Among the last lines you should see:

```
# RESULT: PASS (173 reply bytes checked)
```

The many `Reading` and `Writing` lines above it come from the RAM model, which reports every access.

## 2. What the script does

```bash
vlib work          # create a library for compiled files
vlog ... *.v       # compile
vsim -c ... -do "run -all; quit -f"
```

`vlog` gets three things: our RTL, the testbench, and the RAM model from the PDK. Leave out the last one and `vsim` stops, because it can't find the module `sky130_sram_1kbyte_1rw1r_32x256_8`.

The `-c` option means no window. Everything is written to `work/sim_rtl`.

## 3. What the testbench checks

`design/tb/tb_uart_sram.v` plays the part of the PC. It sends real serial frames into `rxd`, decodes `txd`, and keeps its own copy of the memory to compare against:

1. Write a word and read it back.
2. Use the first and last address.
3. Write to addresses 1, 2, 4, 8 and so on, which exercises each address bit.
4. Overwrite a word.
5. Write random data to random addresses.
6. Send an unknown command, then a byte with a bad stop bit. Both must return `?`.
7. Read every written word again.

It prints `PASS` or `FAIL` by itself. You shouldn't have to look at waveforms to know whether a design works.

## Common problems

**`dout0` is all X**: you read a word that was never written. Real RAM also starts with unknown contents, so write first.

**`no reply`**: check that `CLKS_PER_BIT` in the design matches the clock and baud rate in the testbench.

Next: [read the waveforms](03_waveforms.md)
