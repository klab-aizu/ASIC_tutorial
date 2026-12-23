# The design

```
          +---------+  bytes  +----------+  32-bit words  +-----------+
 rxd ---> | uart_rx | ------> |          | -------------> |  1 KB     |
          +---------+         | mem_ctrl |                |  SRAM     |
 txd <--- | uart_tx | <------ |          | <------------- |  256 x 32 |
          +---------+         +----------+                +-----------+
```

The chip runs at 50 MHz and talks at 115200 baud. It has four signal pins: `clk`, `rst_n`, `rxd` and `txd`.

| File in `design/rtl` | Job |
|---|---|
| `uart_rx.v` | Turns the serial input into bytes |
| `uart_tx.v` | Turns bytes into serial output |
| `mem_ctrl.v` | Reads the commands and drives the RAM |
| `uart_sram.v` | Connects everything, including the RAM macro |

## Commands

| PC sends | Chip answers |
|---|---|
| `W`, address, 4 data bytes | `K` |
| `R`, address | 4 data bytes |
| anything else, or a damaged byte | `?` |

The address picks one of 256 words. Data goes lowest byte first, so `DEADBEEF` travels as `EF BE AD DE`.

## UART timing

One bit lasts 50,000,000 / 115,200 = 434 clock cycles. The receiver waits for the line to go low, waits half a bit to reach the middle of the start bit, then samples every 434 cycles. Sampling in the middle leaves room for the two clocks to differ slightly.

`rxd` comes from outside and can change at any moment, so it passes through two flip-flops (`s1`, `s2`) before the logic uses it.

## Using the RAM

You don't describe the memory in Verilog. You instantiate the macro, as you would any other module:

```verilog
sky130_sram_1kbyte_1rw1r_32x256_8 u_ram (
  .clk0(clk), .csb0(ram_csb), .web0(ram_web), .wmask0(4'b1111),
  .addr0(ram_addr), .din0(ram_din), .dout0(ram_dout),
  .clk1(1'b0), .csb1(1'b1), .addr1(8'h00), .dout1());
```

It has two ports. Port 0 reads and writes. Port 1 only reads, and we don't need it, so its chip select is tied high (off).

`csb0` and `web0` are active low:

| `csb0` | `web0` | Action |
|---|---|---|
| 1 | any | nothing |
| 0 | 0 | write `din0` to `addr0` |
| 0 | 1 | read `addr0` |

The RAM takes its inputs on the rising clock edge, but `dout0` only appears after the **falling** edge. The logic that captures it gets about half a clock cycle instead of a full one. Remember this for the timing chapters.

`mem_ctrl` handles an access in three states:

| State | What happens |
|---|---|
| `ACCESS` (3) | Sets chip select low |
| `WAIT` (4) | The RAM takes the address at the end of this cycle |
| `CAPTURE` (5) | The data appears, and is stored at the end of this cycle |

Next: [run the simulation](02_run_simulation.md)
