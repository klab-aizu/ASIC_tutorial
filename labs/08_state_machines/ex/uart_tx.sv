// Exercise 3: send a byte over one wire. The line is 1 when nothing happens.
// A frame is: start bit 0, data[0], data[1], ... data[7], stop bit 1. Every bit lasts CLKS clock cycles.
// start = 1 while busy = 0 takes data at the clock edge, and the start bit begins right after that edge.
// busy is 1 from then until the end of the stop bit. start is ignored while busy is 1.
module uart_tx #(parameter CLKS = 8) (
  input  logic       clk, rst_n,
  input  logic       start,
  input  logic [7:0] data,
  output logic       tx,
  output logic       busy
);
  assign tx   = 1;   // TODO
  assign busy = 0;
endmodule
