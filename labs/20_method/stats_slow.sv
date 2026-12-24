// Mean and variance of 16 samples. s1*s1 is needed only once in 16 cycles,
// so it's calculated bit by bit in 12 cycles, while the next samples come in.
module stats_slow (
  input  logic        clk, rst_n,
  input  logic        in_valid,
  output logic        in_ready,
  input  logic [7:0]  x,
  output logic        out_valid,
  output logic [7:0]  mean,
  output logic [13:0] var_x
);
  logic [3:0]  n, left;                 // left: how many bits of s1 are still to do
  logic        take, sums_ready;
  logic [11:0] s1, bits;
  logic [19:0] s2;
  logic [15:0] xx;
  logic [22:0] part;                    // s1, moved one place to the left in each cycle
  logic [23:0] d;                       // starts with 16*s2 + 128 and loses s1*s1 piece by piece

  // controller
  assign in_ready = 1;
  assign take     = in_valid && in_ready;
  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      n          <= 0;
      left       <= 0;
      sums_ready <= 0;
      out_valid  <= 0;
    end else begin
      if (take) n <= n + 1;
      sums_ready <= take && (n == 15);
      if (sums_ready)     left <= 12;
      else if (left != 0) left <= left - 1;
      out_valid <= (left == 1);
    end

  // datapath
  assign xx = x * x;
  always_ff @(posedge clk) begin
    if (take) begin
      s1 <= (n == 0) ? x  : s1 + x;
      s2 <= (n == 0) ? xx : s2 + xx;
    end
    if (sums_ready) begin
      mean <= (s1 + 8) >> 4;
      d    <= {s2, 4'b0} + 128;
      part <= s1;
      bits <= s1;
    end else if (left != 0) begin
      if (bits[0]) d <= d - part;
      part <= part << 1;
      bits <= bits >> 1;
    end
  end
  assign var_x = d[21:8];
endmodule
