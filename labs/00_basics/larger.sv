// Gives the larger one of two numbers.
module larger (
  input  logic [7:0] a,
  input  logic [7:0] b,
  output logic [7:0] y
);
  always_comb
    if (a > b) y = a;
    else       y = b;
endmodule
