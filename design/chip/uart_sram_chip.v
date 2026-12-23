// uart_sram with I/O pads. The power pads are added in Innovus.
`default_nettype none
module uart_sram_chip (
  inout wire clk, inout wire rst_n, inout wire rxd, inout wire txd
);
  wire clk_i, rst_n_i, rxd_i, txd_o;
  pad_in  p_clk   (.pad(clk),   .y(clk_i));
  pad_in  p_rst_n (.pad(rst_n), .y(rst_n_i));
  pad_in  p_rxd   (.pad(rxd),   .y(rxd_i));
  pad_out p_txd   (.pad(txd),   .a(txd_o));
  uart_sram u_core (.clk(clk_i), .rst_n(rst_n_i), .rxd(rxd_i), .txd(txd_o));
endmodule
`default_nettype wire
