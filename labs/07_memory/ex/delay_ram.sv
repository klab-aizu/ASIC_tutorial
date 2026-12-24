// The output is the input from N cycles ago, as in session 5, but for a long line of N 8-bit numbers.
// One BRAM is enough.
module delay_ram #(
  parameter N = 1920
) (
  input  logic       clk, rst_n,
  input  logic [7:0] d,
  output logic [7:0] q
);
  // your code
endmodule
