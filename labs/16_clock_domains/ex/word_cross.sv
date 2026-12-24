// needs: sync2.sv
// Exercise 3: bring words of 16 bits from clk_a to clk_b without a FIFO.
// Side a: in_valid and in_ready as in session 12. Side b: out_valid is 1 for one cycle for each word.
// Only single bits may go through sync2. The word itself must not change while side b reads it.
module word_cross (
  input  logic        clk_a, rst_a_n,
  input  logic        in_valid,
  output logic        in_ready,
  input  logic [15:0] in_data,
  input  logic        clk_b, rst_b_n,
  output logic        out_valid,
  output logic [15:0] out_data
);
  assign in_ready  = 0;   // TODO
  assign out_valid = 0;
  assign out_data  = 0;
endmodule
