// Mean and variance of 16 samples, with a multiplier for each multiplication.
// mean = s1 / 16,  var = (16*s2 - s1*s1) / 256,  both rounded
module stats_two (
  input  logic        clk, rst_n,
  input  logic        in_valid,
  output logic        in_ready,
  input  logic [7:0]  x,
  output logic        out_valid,
  output logic [7:0]  mean,
  output logic [13:0] var_x
);
  logic [3:0]  n;                       // number of the sample in the block
  logic        take, sums_ready;
  logic [11:0] s1;                      // up to 16 * 255
  logic [19:0] s2;                      // up to 16 * 255 * 255
  logic [15:0] xx;
  logic [23:0] ss, d;

  assign in_ready = 1;
  assign take     = in_valid && in_ready;
  assign xx = x * x;
  assign ss = s1 * s1;
  assign d  = {s2, 4'b0} - ss + 128;

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      n          <= 0;
      sums_ready <= 0;
      out_valid  <= 0;
    end else begin
      if (take) n <= n + 1;             // 15 + 1 is 0 again
      sums_ready <= take && (n == 15);
      out_valid  <= sums_ready;
    end

  always_ff @(posedge clk) begin
    if (take) begin
      s1 <= (n == 0) ? x  : s1 + x;
      s2 <= (n == 0) ? xx : s2 + xx;
    end
    if (sums_ready) begin
      mean  <= (s1 + 8) >> 4;
      var_x <= d[21:8];
    end
  end
endmodule
