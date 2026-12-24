// Way 1: the formula as it stands, with eight multipliers
// y[n] = c0*(x[n] + x[n-7]) + c1*(x[n-1] + x[n-6]) + c2*(x[n-2] + x[n-5]) + c3*(x[n-3] + x[n-4])
// power: tb_fir/fir_direct
module fir_direct (
  input  logic               clk, rst_n,
  input  logic               in_valid,
  output logic               in_ready,
  input  logic signed [7:0]  x,
  input  logic signed [7:0]  c0, c1, c2, c3,      // they don't change while the filter works
  output logic               out_valid,
  output logic signed [18:0] y
);
  logic signed [7:0] d [0:7];                     // the last eight samples, d[0] is the newest
  logic              v;
  assign in_ready = 1;

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      {out_valid, v} <= 0;
      for (int i = 0; i < 8; i++) d[i] <= 0;
    end else begin
      {out_valid, v} <= {v, in_valid};
      if (in_valid) begin
        d[0] <= x;
        for (int i = 1; i < 8; i++) d[i] <= d[i-1];
      end
    end

  always_ff @(posedge clk)
    if (v) y <= c0*d[0] + c1*d[1] + c2*d[2] + c3*d[3] + c3*d[4] + c2*d[5] + c1*d[6] + c0*d[7];
endmodule
