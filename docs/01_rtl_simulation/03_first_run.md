# A first run in ModelSim

In this guide you compile and run the chip by hand, and learn what each window is for.

You need a desktop, so work inside VNC if the server is remote.

```bash
cd ~/WORKSPACE/ASIC_tutorial          # or wherever your copy is
source scripts/setup/env.sh
mkdir -p work/sim_manual && cd work/sim_manual
vsim -gui
```

The Transcript at the bottom is the command line. Type the commands from this guide there. Most of them are in the menus too, and when you use a menu, the Transcript shows the command it ran. That is a good way to learn them.

## Compile and load

```tcl
vlib work
vlog -timescale 1ns/1ps {*}[glob $env(TUT_ROOT)/design/rtl/*.v]
vlog -timescale 1ns/1ps $env(SRAM)/verilog/$env(RAM_NAME).v $env(TUT_ROOT)/design/tb/tb_uart_sram.v
vsim -onfinish stop -voptargs=+acc work.tb_uart_sram
view structure
view objects
view wave
```

`-voptargs=+acc` keeps all signals visible. ModelSim normally removes some of them to run faster. `-onfinish stop` keeps the window open when the test ends.

![ModelSim after loading the design](images/modelsim_loaded.png)

| Window | What it shows |
|---|---|
| sim (left) | the modules, as a tree. `dut` is our chip, short for design under test. |
| Objects (middle) | the signals of the module you selected, with their values |
| Processes (below) | the blocks that are waiting to run |
| Wave (right) | signals over time, empty for now |
| Transcript (bottom) | commands and messages |

Open `dut` in the sim window and click `u_rx`. The Objects window now shows the signals of the receiver. They are all `x`, because no time has passed.

## Add signals and run

```tcl
add wave /tb_uart_sram/clk /tb_uart_sram/rst_n /tb_uart_sram/rxd /tb_uart_sram/txd
add wave -radix hexadecimal /tb_uart_sram/dut/rx_data /tb_uart_sram/dut/rx_valid
configure wave -signalnamewidth 1 -timelineunits us
run 100 us
wave zoom full
```

You can also drag signals from the Objects window to the Wave window.

![The first 100 us](images/first_byte.png)

You are looking at one byte on `rxd`. Compare it with the drawing of `W` in [guide 1](01_design.md). At about 83 us, `rx_data` changes to `57`, which is `W`. The stop bit isn't over at that point, because the receiver samples it in the middle.

## Run the whole test

```tcl
run -all
```

The Transcript fills with messages from the RAM model, one for each access. At the end you should see:

```
# RESULT: PASS (173 reply bytes checked)
```

ModelSim opens the testbench at the line with `$finish`, where the simulation stopped, and the file covers the waveform. Click the Wave tab below it, or type `view wave`, to get back.

The simulation ran until this line. That is about 32 ms of chip time.

## Change something and start again

After you edit a file, compile it again and restart. You keep the signals in the Wave window:

```tcl
vlog -timescale 1ns/1ps $env(TUT_ROOT)/design/rtl/uart_rx.v
restart -force
run 100 us
```

## The same without a window

```bash
cd $TUT_ROOT
scripts/sim/run_rtl.sh
```

This runs the same commands with `vsim -c` and prints the result after a few seconds. Use it when you only want to know if the test still passes. `scripts/sim/run_rtl.sh gui` opens the window with a prepared set of signals.

## Exercises

1. Click `u_ctrl` in the sim window and find `state` in the Objects window. Add it to the Wave window with a right click.
2. Make a typing error in a copy of `uart_rx.v` and compile it. What does the message tell you?
3. Type `restart -force`, then `run 100 ns` several times. At what time does `rst_n` go low, and when does it go high again? Find the line in the testbench that does this.

<details>
<summary>Answers</summary>

1. Right click on the signal and choose Add Wave. The Transcript shows the `add wave` command.
2. The file, the line number, and what `vlog` expected. The real mistake is often one line earlier, for example a missing semicolon.
3. Low at 3 ns and high at 103 ns: `#3 rst_n = 0; #(5*TCK) rst_n = 1;` with a clock period of 20 ns.

</details>

Next: [work with waveforms](04_waveforms.md)
