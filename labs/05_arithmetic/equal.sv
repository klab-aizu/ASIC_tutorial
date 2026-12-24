module equal #(parameter W = 16) (
  input  logic [W-1:0] a, b,
  output logic         y
);
  assign y = a == b;
endmodule
