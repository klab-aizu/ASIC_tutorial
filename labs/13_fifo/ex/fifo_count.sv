// Exercise 2: a FIFO with any depth, also one that isn't a power of two, and with a counter.
// level is the number of items inside, from 0 to DEPTH. almost_full is 1 when two or fewer places are free.
module fifo_count #(parameter W = 8, DEPTH = 6) (
  input  logic                   clk, rst_n,
  input  logic                   in_valid,
  output logic                   in_ready,
  input  logic [W-1:0]           in_data,
  output logic                   out_valid,
  input  logic                   out_ready,
  output logic [W-1:0]           out_data,
  output logic [$clog2(DEPTH+1)-1:0] level,
  output logic                   almost_full
);
  assign in_ready    = 0;   // TODO
  assign out_valid   = 0;
  assign out_data    = 0;
  assign level       = 0;
  assign almost_full = 0;
endmodule
