// needs: window3.sv kernels.sv
// The first layer: 196 pixels in, 12 x 12 windows, and four values out for each window, one after the other.
// value = (sum of nine products + bias) / 256, limited to 0..255
module conv_layer (
  input  logic       clk, rst_n,
  input  logic       in_valid,
  output logic       in_ready,
  input  logic [7:0] pixel,
  output logic       out_valid,
  input  logic       out_ready,
  output logic [7:0] out
);
  logic [71:0] win, kernel;
  logic        fresh, waiting, have;             // is there a window that still needs work?
  logic [1:0]  k;                                // the kernel that works on it
  logic        step, v1, v2;
  logic signed [13:0] bias, bias1, bias2;
  logic signed [16:0] p [0:8];
  logic signed [18:0] r0, r1, r2;
  logic signed [20:0] sum;

  window3 window (.clk, .rst_n, .in_valid(in_valid && in_ready), .pixel, .out_valid(fresh), .win);
  kernels rom (.k, .kernel, .bias);

  assign step     = !out_valid || out_ready;     // if the last value can't leave, everything stands still
  assign have     = fresh || waiting;
  assign in_ready = !have || (step && k == 3);   // the next pixel would move the window

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      waiting           <= 0;
      k                 <= 0;
      {out_valid, v2, v1} <= 0;
    end else begin
      waiting <= have && !(step && k == 3);
      if (have && step) k <= k + 1;
      if (step) {out_valid, v2, v1} <= {v2, v1, have};
    end

  always_ff @(posedge clk)
    if (step) begin
      for (int n = 0; n < 9; n++)                                              // stage 1
        p[n] <= $signed({1'b0, win[8*n +: 8]}) * $signed(kernel[8*n +: 8]);
      bias1 <= bias;
      r0    <= p[0] + p[1] + p[2];                                             // stage 2
      r1    <= p[3] + p[4] + p[5];
      r2    <= p[6] + p[7] + p[8];
      bias2 <= bias1;
      out   <= (sum < 0) ? 0 : (sum > 255) ? 255 : sum[7:0];                   // stage 3
    end
  assign sum = (r0 + r1 + r2 + bias2) >>> 8;
endmodule
