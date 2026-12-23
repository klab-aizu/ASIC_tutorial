# The design

```
          +---------+  bytes  +----------+  32-bit words  +-----------+
 rxd ---> | uart_rx | ------> |          | -------------> |  1 KB     |
          +---------+         | mem_ctrl |                |  SRAM     |
 txd <--- | uart_tx | <------ |          | <------------- |  256 x 32 |
          +---------+         +----------+                +-----------+
```

To store a word, the PC sends the letter `W`, an address and four data bytes, and the chip answers `K`. To read it, the PC sends `R` and the address, and the chip returns the four bytes. The answer to an unknown command or a damaged byte is `?`.

There are 256 words, so one byte is enough for the address. Data goes lowest byte first: `DEADBEEF` travels as `EF BE AD DE`.

The code is in `design/rtl`. `uart_rx.v` and `uart_tx.v` handle the serial line and `mem_ctrl.v` decodes the commands. The top level is `uart_sram.v`.

## Serial timing

The clock is 50 MHz and the line runs at 115200 baud, so one bit lasts 434 clock cycles. When the receiver sees the line drop, it waits half a bit to reach the middle of the start bit, then samples every 434 cycles. The PC's clock is never exactly the same as ours. Sampling in the middle of each bit leaves some margin for the difference.

`rxd` comes from outside the chip and can change right on our clock edge, so it first passes through two flip-flops, `s1` and `s2`.

## The RAM

On an FPGA you can write `reg [31:0] mem [0:255]` and the tool picks a block RAM. Genus would build those 8192 bits out of flip-flops, so here you have to instantiate the RAM block by name:

```verilog
sky130_sram_1kbyte_1rw1r_32x256_8 u_ram (
  .clk0(clk), .csb0(ram_csb), .web0(ram_web), .wmask0(4'b1111),
  .addr0(ram_addr), .din0(ram_din), .dout0(ram_dout),
  .clk1(1'b0), .csb1(1'b1), .addr1(8'h00), .dout1());
```

It has two ports. The second one can only read, and we switch it off by tying its chip select high.

On port 0, `csb0` is chip select and `web0` is write enable, both active low. With `csb0` low for one cycle, the RAM writes if `web0` is low and reads if it is high.

The RAM takes the address on the rising clock edge but puts the data out after the falling edge. That leaves the data half a cycle, 10 ns at 50 MHz, to reach the flip-flops in the controller. The timing chapter comes back to this path.

In `mem_ctrl.v` an access takes three states. `ACCESS` pulls chip select low. The RAM sees that on the clock edge at the end of `WAIT`, and `CAPTURE` stores the data.

Next: [run the simulation](02_run_simulation.md)
