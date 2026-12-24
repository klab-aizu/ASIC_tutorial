// needs: sync2.sv
// Exercise 2: a pulse goes from a fast clock to a slow one.
// in is 1 for one cycle of clk_a. out has to be 1 for exactly one cycle of clk_b for each of them.
// Two pulses are at least 4 cycles of clk_b apart.
module pulse_cross (
  input  logic clk_a, rst_a_n,
  input  logic in,
  input  logic clk_b, rst_b_n,
  output logic out
);
  sync2 s (.clk(clk_b), .rst_n(rst_b_n), .in(in), .out(out));   // TODO: this misses most of them
endmodule
