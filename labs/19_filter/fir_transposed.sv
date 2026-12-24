// Way 3: turn it around. The registers are between the additions, and nobody stores old samples
// y[n] = c0*(x[n] + x[n-7]) + c1*(x[n-1] + x[n-6]) + c2*(x[n-2] + x[n-5]) + c3*(x[n-3] + x[n-4])
// power: tb_fir/fir_transposed
module fir_transposed (
  input  logic               clk, rst_n,
  input  logic               in_valid,
  output logic               in_ready,
  input  logic signed [7:0]  x,
  input  logic signed [7:0]  c0, c1, c2, c3,      // they don't change while the filter works
  output logic               out_valid,
  output logic signed [18:0] y
);
  logic signed [7:0]  xr;
  logic               v;
  logic signed [15:0] p0, p1, p2, p3;             // each product is used twice
  logic signed [18:0] r [1:7];                    // sums that are not complete yet
  assign in_ready = 1;

  assign p0 = xr * c0;
  assign p1 = xr * c1;
  assign p2 = xr * c2;
  assign p3 = xr * c3;

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      {out_valid, v} <= 0;
      for (int i = 1; i < 8; i++) r[i] <= 0;
    end else begin
      {out_valid, v} <= {v, in_valid};
      if (v) begin
        r[7] <= p0;
        r[6] <= r[7] + p1;
        r[5] <= r[6] + p2;
        r[4] <= r[5] + p3;
        r[3] <= r[4] + p3;
        r[2] <= r[3] + p2;
        r[1] <= r[2] + p1;
      end
    end

  always_ff @(posedge clk) begin
    if (in_valid) xr <= x;
    if (v)        y  <= r[1] + p0;
  end
endmodule
