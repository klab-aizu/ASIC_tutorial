// Adds up all numbers of a packet. When the last one is in, the sum goes out as a packet with one word.
module add_up (
  input  logic        clk, rst_n,
  input  logic        in_valid,
  output logic        in_ready,
  input  logic [15:0] in_data,
  input  logic        in_last,
  output logic        out_valid,
  input  logic        out_ready,
  output logic [31:0] out_data,
  output logic        out_last
);
  // your code
  assign in_ready  = 1;
  assign out_valid = 0;
  assign out_data  = 0;
  assign out_last  = 1;
endmodule
