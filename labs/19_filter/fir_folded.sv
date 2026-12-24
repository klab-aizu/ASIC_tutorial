// Way 2: add the two samples with the same coefficient first, then multiply. Four multipliers, three stages
// y[n] = c0*(x[n] + x[n-7]) + c1*(x[n-1] + x[n-6]) + c2*(x[n-2] + x[n-5]) + c3*(x[n-3] + x[n-4])
// power: tb_fir/fir_folded
module fir_folded (
  input  logic               clk, rst_n,
  input  logic               in_valid,
  output logic               in_ready,
  input  logic signed [7:0]  x,
  input  logic signed [7:0]  c0, c1, c2, c3,      // they don't change while the filter works
  output logic               out_valid,
  output logic signed [18:0] y
);
  logic signed [7:0]  d [0:7];
  logic signed [8:0]  s0, s1, s2, s3;             // stage 1: the sums of two samples
  logic signed [16:0] p0, p1, p2, p3;             // stage 2: the products
  logic               v0, v1, v2;
  assign in_ready = 1;

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      {out_valid, v2, v1, v0} <= 0;
      for (int i = 0; i < 8; i++) d[i] <= 0;
    end else begin
      {out_valid, v2, v1, v0} <= {v2, v1, v0, in_valid};
      if (in_valid) begin
        d[0] <= x;
        for (int i = 1; i < 8; i++) d[i] <= d[i-1];
      end
    end

  always_ff @(posedge clk) begin
    if (v0) begin
      s0 <= d[0] + d[7];   s1 <= d[1] + d[6];
      s2 <= d[2] + d[5];   s3 <= d[3] + d[4];
    end
    if (v1) begin
      p0 <= s0 * c0;   p1 <= s1 * c1;
      p2 <= s2 * c2;   p3 <= s3 * c3;
    end
    if (v2) y <= (p0 + p1) + (p2 + p3);
  end
endmodule
