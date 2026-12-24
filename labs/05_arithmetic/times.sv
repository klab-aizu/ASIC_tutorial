// Multiply by the constant K.
module times #(parameter K = 10) (
  input  logic [15:0] a,
  output logic [31:0] y
);
  assign y = a * K;
endmodule
