module shift #(parameter W = 16) (
  input  logic [W-1:0]         a,
  input  logic [$clog2(W)-1:0] n,
  output logic [W-1:0]         y
);
  assign y = a >> n;
endmodule
