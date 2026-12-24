// Top level of the low power version: the RAM gets a clock edge only when the controller selects it
module uart_sram #(parameter CLKS_PER_BIT = 434) (   // 50 MHz / 115200 baud
  input  wire clk, rst_n,
  input  wire rxd,
  output wire txd
);
  wire [7:0]  rx_data, tx_data, ram_addr;
  wire        rx_valid, rx_err, tx_start, tx_busy, ram_csb, ram_web;
  wire [31:0] ram_din, ram_dout;

  uart_rx #(.CLKS_PER_BIT(CLKS_PER_BIT)) u_rx (.clk(clk), .rst_n(rst_n), .rxd(rxd),
    .rx_data(rx_data), .rx_valid(rx_valid), .rx_err(rx_err));
  uart_tx #(.CLKS_PER_BIT(CLKS_PER_BIT)) u_tx (.clk(clk), .rst_n(rst_n),
    .tx_start(tx_start), .tx_data(tx_data), .txd(txd), .tx_busy(tx_busy));
  mem_ctrl u_ctrl (.clk(clk), .rst_n(rst_n), .rx_data(rx_data), .rx_valid(rx_valid),
    .rx_err(rx_err), .tx_start(tx_start), .tx_data(tx_data), .tx_busy(tx_busy),
    .ram_csb(ram_csb), .ram_web(ram_web), .ram_addr(ram_addr), .ram_din(ram_din), .ram_dout(ram_dout));

  // Clock gate: a latch keeps GATE steady while the clock is high, so GCLK has no short pulses
  wire ram_clk;
  sky130_fd_sc_hd__dlclkp_4 u_ram_cg (.CLK(clk), .GATE(!ram_csb), .GCLK(ram_clk));

  // Port 0 is used for reads and writes. Port 1 (read only) is switched off.
  sky130_sram_1kbyte_1rw1r_32x256_8 u_ram (
    .clk0(ram_clk), .csb0(ram_csb), .web0(ram_web), .wmask0(4'b1111),
    .addr0(ram_addr), .din0(ram_din), .dout0(ram_dout),
    .clk1(1'b0), .csb1(1'b1), .addr1(8'h00), .dout1());
endmodule
