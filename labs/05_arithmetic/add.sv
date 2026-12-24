module add #(parameter W = 16) (
  input  logic [W-1:0] a, b,
  output logic [W:0]   y
);
  assign y = a + b;
endmodule
