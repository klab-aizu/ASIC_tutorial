// Exercise 3: rows go in, columns come out. 4x4 numbers with 8 bits.
// In each step (in_valid = 1) a row of the new matrix goes in, and a column of the matrix before it goes out.
// budget: 5500 um2, 10 ns, limit 10 ns
module transpose (
  input  logic        clk, rst_n,
  input  logic        in_valid,
  input  logic [31:0] row,               // column 0 is in [7:0]
  output logic        out_valid,         // 1 in each step, but not during the very first matrix
  output logic [31:0] col                // row 0 is in [7:0]. It belongs to the same cycle as the step
);
  assign out_valid = 0;   // TODO
  assign col       = 0;
endmodule
