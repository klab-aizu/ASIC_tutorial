// needs: window3.sv
// Convolution of an image with a 3x3 kernel. One pixel in and one pixel out in each cycle.
// out = (sum of nine products) / 2^shift, limited to 0..255
module conv3 #(parameter W = 64) (
  input  logic        clk, rst_n,
  input  logic        in_valid,
  input  logic [7:0]  pixel,
  input  logic [71:0] kernel,                    // nine signed numbers, in the order of the window
  input  logic [2:0]  shift,
  output logic        out_valid,
  output logic [7:0]  out
);
  logic [71:0] win;
  logic        v0, v1, v2;
  logic signed [16:0] p [0:8];                   // 0..255 times -128..127
  logic signed [18:0] r0, r1, r2;                // one sum for each line of the window
  logic signed [20:0] sum;

  window3 #(W) window (.clk, .rst_n, .in_valid, .pixel, .out_valid(v0), .win);

  always_ff @(posedge clk) begin
    for (int n = 0; n < 9; n++)                  // stage 1: nine products
      p[n] <= $signed({1'b0, win[8*n +: 8]}) * $signed(kernel[8*n +: 8]);
    r0 <= p[0] + p[1] + p[2];                    // stage 2: three sums
    r1 <= p[3] + p[4] + p[5];
    r2 <= p[6] + p[7] + p[8];
    out <= (sum < 0) ? 0 : (sum > 255) ? 255 : sum[7:0];   // stage 3: add, shift, limit
  end
  assign sum = (r0 + r1 + r2) >>> shift;

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) {out_valid, v2, v1} <= 0;
    else        {out_valid, v2, v1} <= {v2, v1, v0};
endmodule
