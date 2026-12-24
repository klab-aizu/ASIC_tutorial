// Four numbers in, their sum out. Three adders, all working at the same time.
module sum4_space (
  input  logic [7:0] a, b, c, d,
  output logic [9:0] sum
);
  logic [8:0] left, right;

  assign left  = a + b;
  assign right = c + d;
  assign sum   = left + right;
endmodule
