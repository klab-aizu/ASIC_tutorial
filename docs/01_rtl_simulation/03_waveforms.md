# Look at the waveforms

Run the same script with `gui` at the end. You need a desktop for this, so use VNC if you're on a remote server.

```bash
scripts/sim/run_rtl.sh gui
```

ModelSim opens, adds the signals listed in `scripts/sim/wave.do`, runs the whole test and zooms in on the first millisecond or so. That covers one write and one read.

![Waveform of the first write and read](images/wave_overview.png)

Follow `rx_data` from the left. `57` is the letter `W`, then comes address `00`, then `ef be ad de`. While those four bytes arrive, you can watch `ram_din` fill up until it says `deadbeef`.

Around 517 µs there's a thin line on `ram_csb` and `ram_web`. That's the write, all of it, one clock cycle long. Right after it `tx_data` turns to `4b`, a `K`, and `txd` starts moving.

The read comes next: `52` is `R`, followed by the address. This time `ram_csb` drops and `ram_web` stays high. The word comes out and goes back over the serial line one byte at a time.

It's a bit funny to see how unbalanced this is. The RAM is busy for one cycle, and then everyone waits a third of a millisecond for the UART to send four bytes.

## Zooming in on the read

That second thin line is worth a closer look. Type this in the transcript at the bottom:

```
wave zoom range 777126ns 777226ns
```

![One SRAM read](images/wave_sram_read.png)

`ram_csb` goes low at 777150 ns. The next rising edge is at 777170, and that's when the RAM takes the address. Nothing shows up on `ram_dout` until the clock falls at 777180, and then 3 ns later the word is there. At 777190 the controller stores it, and `ef` appears on `tx_data`.

Two things to know about this model. The 3 ns is made up; the Verilog file even has a comment saying so. The real delay is in the `.lib` file, and we'll see it in synthesis. Also, `ram_dout` goes back to X shortly after the clock edge. If the controller came one cycle late, it would store X and the test would fail loudly.

When you've seen enough, quit ModelSim with **File > Quit** so that somebody else can have the licence.

Last one in this chapter: [breaking the design on purpose](04_test_the_testbench.md).
