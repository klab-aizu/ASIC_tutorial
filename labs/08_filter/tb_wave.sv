// A slow wave with a fast disturbance on it. Look at x, asic and fpga in the wave window.
module tb_wave;
  logic clk = 0, rst_n = 0;
  logic signed [15:0] x = 0, asic, fpga;
  logic signed [35:0] y_asic, y_fpga;

  fir_asic u_asic (.clk, .rst_n, .x, .y(y_asic));
  fir_fpga u_fpga (.clk, .x, .y(y_fpga));
  always #5ns clk = ~clk;

  // all coefficients together are 32768 = 2^15, so without the lowest 15 bits y has the size of x
  assign asic = y_asic[30:15];
  assign fpga = y_fpga[30:15];

  initial begin
    repeat (3) @(negedge clk);
    rst_n = 1;
    for (int n = 0; n < 400; n++) begin
      x = 16'($rtoi(12000.0 * $sin(6.28318 * n / 130.0) + 6000.0 * $sin(6.28318 * n / 3.3)));
      @(negedge clk);
    end
    $finish;
  end
endmodule
