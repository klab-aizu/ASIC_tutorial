// Exercise 2: this works, but it is larger than it has to be. Get it under the budget.
// budget: 2200 um2, 10 ns, limit 10 ns
module weighted (
  input  logic [7:0]  a, b, k,
  output logic [16:0] y
);
  assign y = a * k + b * k;
endmodule
