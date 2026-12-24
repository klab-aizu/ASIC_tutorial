// Mean and variance of 16 samples, with one multiplier.
// In 16 cycles it squares the samples, in the 17th it squares s1.
module stats (
  input  logic        clk, rst_n,
  input  logic        in_valid,
  output logic        in_ready,
  input  logic [7:0]  x,
  output logic        out_valid,
  output logic [7:0]  mean,
  output logic [13:0] var_x
);
  logic [3:0]  n;
  logic        take, sums_ready;
  logic [11:0] s1, m;
  logic [19:0] s2;
  logic [23:0] mm, d;

  // controller
  assign in_ready = !sums_ready;        // the multiplier is busy with s1
  assign take     = in_valid && in_ready;
  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      n          <= 0;
      sums_ready <= 0;
      out_valid  <= 0;
    end else begin
      if (take) n <= n + 1;
      sums_ready <= take && (n == 15);
      out_valid  <= sums_ready;
    end

  // datapath
  assign m  = sums_ready ? s1 : x;
  assign mm = m * m;
  assign d  = {s2, 4'b0} - mm + 128;
  always_ff @(posedge clk) begin
    if (take) begin
      s1 <= (n == 0) ? x        : s1 + x;
      s2 <= (n == 0) ? mm[15:0] : s2 + mm[15:0];
    end
    if (sums_ready) begin
      mean  <= (s1 + 8) >> 4;
      var_x <= d[21:8];
    end
  end
endmodule
