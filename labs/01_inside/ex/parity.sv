// Exercise 3: y is 1 if the number of ones in a is odd. Change N and count the LUTs.
module parity #(
  parameter N = 6
) (
  input  logic [N-1:0] a,
  output logic         y
);
  assign y = ^a;
endmodule
