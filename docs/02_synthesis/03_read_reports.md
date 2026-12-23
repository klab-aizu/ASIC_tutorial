# Read the reports

The reports are in `work/syn/rpt`. Your numbers may differ a little if you use another Genus version.

## Timing

`timing.rpt` starts with the slowest path. Here it is without some of the columns:

```
Path 1: MET (7856 ps) Setup Check with Pin u_ctrl/out_reg[6]/CLK->D
     Startpoint: (F) u_ram/clk0
       Endpoint: (F) u_ctrl/out_reg[6]/D

                     Capture       Launch
        Clock Edge:+   20000        10000

             Setup:-     298
       Uncertainty:-     250
     Required Time:=   19452
      Launch Clock:-   10000
         Data Path:-    1596
             Slack:=    7856

  u_ram/dout0[6]        sky130_sram_1kbyte_1rw1r_32x256_8    344
  u_ctrl/g3681__5526/X  sky130_fd_sc_hd__or2_0               453
  u_ctrl/g3661__7098/X  sky130_fd_sc_hd__a22o_1              435
  u_ctrl/g3506__1881/Y  sky130_fd_sc_hd__mux2i_1             227
  u_ctrl/g3477__6131/Y  sky130_fd_sc_hd__nor2_1              137
```

The path goes from the RAM to the register that holds the byte for the UART. It launches at 10000 ps instead of 0 because the RAM puts its data out after the falling edge, so only half of the 20 ns cycle is left.

The RAM takes 344 ps and the four gates after it 1252 ps, which adds up to the 1596 ps on the `Data Path` line. After the setup time and the uncertainty, 7856 ps remain.

The 344 ps comes from the RAM's typical corner while the gates are slow. A slow RAM would take longer, and this report can't tell you how much. With almost 8 ns to spare that is unlikely to matter at 50 MHz, but it would at a much faster clock.

## Area

```
     Type      Instances    Area    Area %
-------------------------------------------
timing_model           1 190712.550   96.9
sequential           140   3525.882    1.8
inverter               6     22.522    0.0
logic                301   2479.878    1.3
```

`timing_model` is the RAM. It covers 0.19 mm², and all of our logic together only 0.006 mm². The floorplan in the next chapter is mostly about where to put the RAM.

Check the 140 flip-flops against what you expect from the Verilog. If you see thousands, Genus has built a memory out of them.

## Power

`power.rpt` gives 1.33 mW, 73% of it in the RAM. Genus had to guess how often each signal switches, so only use the number to compare two versions of the design. The [power guide](../05_timing_power/02_power.md) uses the activity from a simulation, and also explains why the RAM number is too high.

## Design rules

`drv.rpt` checks that no signal edge is too slow and no output drives too much. All three lines should say `no violations`.

## Files for the next step

Innovus needs the netlist `uart_sram.v` and the constraints `uart_sram.sdc`, both in `work/syn/out`.

Next: [the floorplan](../03_place_and_route/01_floorplan.md)
