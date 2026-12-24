# The design

After this guide you know what the chip does, and you can predict what its signals should look like. You need that to judge a simulation.

![The receiver and the transmitter on the left, the controller in the middle, the RAM on the right](images/block_diagram.svg)

*Fig. 1. Block diagram of the chip.*

To store a word, the PC sends the letter `W`, an address and four data bytes, and the chip answers `K`. To read it, the PC sends `R` and the address, and the chip returns the four bytes. The answer to an unknown command or a damaged byte is `?`.

![The bytes of a write and a read, in both directions](images/protocol.svg)

*Fig. 2. Bytes on the serial line: (a) writing `DEADBEEF` to address `00`, (b) reading it back.*

There are 256 words, so one byte is enough for the address. Data goes lowest byte first: `DEADBEEF` travels as `EF BE AD DE`.

The code is in `design/rtl`. `uart_rx.v` and `uart_tx.v` handle the serial line and `mem_ctrl.v` decodes the commands. The top level is `uart_sram.v`.

## One byte on the wire

The line rests at 1. A byte starts with a 0 (the start bit), then come the eight data bits with the lowest one first, and a 1 at the end (the stop bit). This is the letter `W`, `57` in hex or `01010111` in binary:

![The letter W on the serial line](images/uart_byte.svg)

*Fig. 3. The letter `W` (57 hexadecimal, 01010111 binary) on the serial line. The start bit is 0, the lowest data bit follows first, and the stop bit is 1. One bit lasts 434 clock cycles.*

Read the data bits from right to left and you get `01010111` again.

## Serial timing

The clock is 50 MHz and the line runs at 115200 baud, so one bit lasts 434 clock cycles. When the receiver sees the line drop, it waits half a bit to reach the middle of the start bit, then samples every 434 cycles. The PC's clock is never exactly the same as ours. Sampling in the middle of each bit leaves some margin for the difference.

![The receiver samples in the middle of each bit](images/sampling.svg)

*Fig. 4. The receiver waits half a bit after the falling edge and then samples every 434 clock cycles, always in the middle of a bit.*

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

![A read from the RAM, edge by edge](images/ram_timing.svg)

*Fig. 5. A read from the RAM. (1) The controller pulls `ram_csb` low. (2) The RAM takes the address. (3) After the falling edge it puts the data out. (4) The controller stores the data. The hatched output is unknown.*

## Exercises

1. Draw the letter `K` (`4b`) on the wire, with start and stop bit.
2. How long does one byte take at 115200 baud? How long does a complete write take, from the first bit of `W` to the end of `K`?
3. Which bytes does the PC send to store `12345678` at address `FF`?

<details>
<summary>Answers</summary>

1. `4b` is `01001011`. On the wire: 0 (start), 1 1 0 1 0 0 1 0, 1 (stop).
2. Ten bits of 8.68 us each, so 86.8 us. A write has six bytes to the chip and one back, about 608 us.
3. `57 FF 78 56 34 12`. The lowest byte goes first.

</details>

Next: [how a simulator works](02_how_simulation_works.md)
