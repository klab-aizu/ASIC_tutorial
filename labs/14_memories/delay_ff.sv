// A delay of N samples made of N registers. Every sample moves in every step.
module delay_ff #(parameter W = 8, N = 64) (
  input  logic         clk,
  input  logic         en,
  input  logic [W-1:0] in,
  output logic [W-1:0] out
);
  logic [W-1:0] r [0:N-1];
  assign out = r[N-1];
  always_ff @(posedge clk)
    if (en) begin
      r[0] <= in;
      for (int i = 1; i < N; i++) r[i] <= r[i-1];
    end
endmodule
