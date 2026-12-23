# Look at the waveforms

Add `gui` to the same script. On a remote server, run it inside a VNC desktop.

```bash
scripts/sim/run_rtl.sh gui
```

ModelSim loads the signals in `scripts/sim/wave.do`, runs the whole test and shows the first 1.16 ms, which is one write and one read.

![Waveform of the first write and read](images/wave_overview.png)

On `rx_data`, `57` is the letter `W`. The address `00` and the bytes `ef be ad de` follow, and `ram_din` fills up as they arrive until it holds `deadbeef`.

The thin line on `ram_csb` and `ram_web` near 517 µs is the write. It lasts one clock cycle. `tx_data` then changes to `4b`, which is `K`, and `txd` sends it.

For the read, `52` (`R`) and the address come in, and `ram_csb` drops while `ram_web` stays high. The four bytes then take about a third of a millisecond to leave on `txd`.

## The read in detail

To zoom in on the second `ram_csb` pulse, type this in the transcript at the bottom:

```
wave zoom range 777126ns 777226ns
```

![One SRAM read](images/wave_sram_read.png)

`ram_csb` goes low at 777150 ns. The RAM takes the address on the next rising edge, at 777170. The clock falls at 777180 and the word appears on `ram_dout` 3 ns later. The controller stores it at 777190, and `ef` appears on `tx_data`.

Don't read anything into the 3 ns: a comment in the Verilog model calls it arbitrary. Synthesis uses the delay from the `.lib` file. The model also sets `ram_dout` back to X shortly after the clock edge, so a controller that captured one cycle late would store X and fail the test.

Quit ModelSim with File > Quit when you finish, to free the licence.

Next: [break the design on purpose](04_test_the_testbench.md)
