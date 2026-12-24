// Choose one of N bits.
module mux #(
  parameter N = 16
) (
  input  logic [N-1:0]         d,
  input  logic [$clog2(N)-1:0] sel,
  output logic                 y
);
  assign y = d[sel];
endmodule
