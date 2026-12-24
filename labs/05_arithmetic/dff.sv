module dff #(parameter W = 16) (
  input  logic         clk,
  input  logic [W-1:0] a,
  output logic [W-1:0] y
);
  always_ff @(posedge clk) y <= a;
endmodule
