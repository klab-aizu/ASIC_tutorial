# The design

```
          +---------+  bytes  +----------+  32-bit words  +-----------+
 rxd ---> | uart_rx | ------> |          | -------------> |  1 KB     |
          +---------+         | mem_ctrl |                |  SRAM     |
 txd <--- | uart_tx | <------ |          | <------------- |  256 x 32 |
          +---------+         +----------+                +-----------+
```

To store a word, the PC sends the letter `W`, an address and four data bytes. The chip answers `K`. To get the word back, it sends `R` and the address, and four bytes come back. If the chip gets something it doesn't understand, or a byte arrives damaged, it answers `?`.

There are 256 words, so one byte is enough for the address. Data goes lowest byte first: `DEADBEEF` travels as `EF BE AD DE`. It looks backwards the first time you see it in a waveform.

The code is in `design/rtl`. `uart_rx.v` and `uart_tx.v` handle the serial line, `mem_ctrl.v` understands the commands, and `uart_sram.v` wires it all together.

## The serial side

The clock is 50 MHz and the line runs at 115200 baud, so one bit lasts 434 clock cycles. When the receiver sees the line drop, it waits half a bit, which puts it in the middle of the start bit. From there it samples once every 434 cycles. The PC's clock is never exactly the same as ours, and sampling in the middle gives us some room for that.

`rxd` comes from outside the chip and can change right on our clock edge. That's why it goes through two flip-flops, `s1` and `s2`, before anything else looks at it.

## The RAM

If you've only worked with FPGAs, you may be used to writing `reg [31:0] mem [0:255]` and letting the tool find a block RAM. Genus won't do that. It would build all 8192 bits out of flip-flops. Here you instantiate the RAM block by name:

```verilog
sky130_sram_1kbyte_1rw1r_32x256_8 u_ram (
  .clk0(clk), .csb0(ram_csb), .web0(ram_web), .wmask0(4'b1111),
  .addr0(ram_addr), .din0(ram_din), .dout0(ram_dout),
  .clk1(1'b0), .csb1(1'b1), .addr1(8'h00), .dout1());
```

It has two ports, and the second one can only read. We don't need it, so its chip select is tied high and it stays asleep.

On port 0, `csb0` is chip select and `web0` is write enable, both active low. Pull `csb0` low for one cycle and the RAM does something. If `web0` is low as well, that something is a write; if it's high, it's a read.

There's one odd thing about this RAM. It takes the address on the rising edge, like you'd expect, but the data comes out after the *falling* edge. Whatever catches that data has half a cycle to do it. At 50 MHz there's plenty of time, but we'll meet this path again when we get to timing.

In `mem_ctrl.v` an access takes three states. `ACCESS` pulls chip select low, `WAIT` gives the RAM its clock edge, and `CAPTURE` stores what came out.

Now let's [run it](02_run_simulation.md).
