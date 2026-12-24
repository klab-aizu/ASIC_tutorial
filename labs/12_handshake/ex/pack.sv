// Exercise 3: collect four bytes into one word of 32 bits. The first byte goes to out_data[7:0].
// Both sides use valid and ready. If nobody waits, a byte goes in at every clock edge without a pause.
// out_valid and out_data must not change while out_valid = 1 and out_ready = 0.
module pack (
  input  logic        clk, rst_n,
  input  logic        in_valid,
  output logic        in_ready,
  input  logic [7:0]  in_data,
  output logic        out_valid,
  input  logic        out_ready,
  output logic [31:0] out_data
);
  assign in_ready  = 0;   // TODO
  assign out_valid = 0;
  assign out_data  = 0;
endmodule
