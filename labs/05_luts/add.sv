// Add two numbers.
module add #(
  parameter W = 32
) (
  input  logic [W-1:0] a, b,
  output logic [W-1:0] sum
);
  assign sum = a + b;
endmodule
