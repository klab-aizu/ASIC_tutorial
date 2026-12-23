# Read the waveforms

## 1. Open the GUI

```bash
scripts/sim/run_rtl.sh gui
```

You need a desktop for this, for example over VNC. The script loads `scripts/sim/wave.do`, which adds the useful signals and runs the test.

## 2. The first write and read

![Waveform of the first write and read](images/wave_overview.png)

Read it from left to right:

1. `rx_data` shows the command arriving: `57` is `W`, then address `00`, then `ef be ad de`.
2. `ram_din` fills up one byte at a time until it holds `deadbeef`.
3. `ram_csb` and `ram_web` go low together for one cycle. At this zoom it is only a thin line. That is the write.
4. `tx_data` becomes `4b`, which is `K`.
5. `52` (`R`) and the address arrive. `ram_csb` goes low again while `ram_web` stays high, so this one is a read.
6. The four bytes go out on `txd`: `ef be ad de`.

Notice how little time the RAM takes. The serial line needs hundreds of microseconds and the memory access takes a few clock cycles.

## 3. One RAM read, up close

Click in the wave window near the second `ram_csb` pulse and zoom in with the magnifier buttons, or type this in the transcript:

```
wave zoom range 777126ns 777226ns
```

![One SRAM read](images/wave_sram_read.png)

| Time | Event |
|---|---|
| 777150 ns | `ram_csb` goes low |
| 777170 ns | Rising edge: the RAM takes the address |
| 777180 ns | Falling edge: the RAM starts to output the word |
| 777183 ns | `ram_dout` is valid |
| 777190 ns | Rising edge: the controller stores it, and `tx_data` shows `ef` |

The 3 ns delay is a fixed number in the Verilog model, and a comment there says it is arbitrary. The real delay comes from the `.lib` file, which synthesis will use.

`ram_dout` is only valid for a short time and then turns to X again. If the controller captured one cycle later, it would store X. The model does this on purpose to expose that mistake.

## 4. Close it

Use **File > Quit** when you finish, so the licence is free again.

Next: [test the testbench](04_test_the_testbench.md)
