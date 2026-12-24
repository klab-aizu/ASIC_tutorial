// The first layer with all four kernels at the same time: 36 multiplications in each cycle
module conv_four (
  input  logic            clk, rst_n,
  input  logic            in_valid,
  input  logic [71:0]     win,
  output logic            out_valid,
  output logic [3:0][7:0] out
);
  logic v1, v2, v3;

  always_ff @(posedge clk)
    if (!rst_n) {out_valid, v3, v2, v1} <= 0;
    else        {out_valid, v3, v2, v1} <= {v3, v2, v1, in_valid};

  for (genvar k = 0; k < 4; k++) begin : channel
    logic        [71:0] kernel;
    logic signed [13:0] bias;
    logic signed [16:0] p [9];
    logic signed [18:0] r [3];
    logic signed [20:0] sum, scaled;

    kernels rom (.k(2'(k)), .kernel, .bias);  // k never changes, so the numbers are constants
    assign scaled = sum >>> 8;

    always_ff @(posedge clk) begin
      for (int n = 0; n < 9; n++)
        p[n] <= $signed({1'b0, win[8*n +: 8]}) * $signed(kernel[8*n +: 8]);
      for (int n = 0; n < 3; n++)
        r[n] <= p[3*n] + p[3*n+1] + p[3*n+2];
      sum    <= r[0] + r[1] + r[2] + bias;
      out[k] <= (scaled < 0) ? 0 : (scaled > 255) ? 255 : scaled[7:0];
    end
  end
endmodule
