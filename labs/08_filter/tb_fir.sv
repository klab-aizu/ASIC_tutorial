// Sends random numbers through both filters and compares them with the formula.
module tb_fir;
  logic clk = 0, rst_n = 0;
  logic signed [15:0] x = 0;
  logic signed [35:0] y_asic, y_fpga;
  // a low-pass filter; the numbers are the same from both ends
  localparam logic signed [15:0] C [16] = '{-65, -189, -372, -229, 844, 3055, 5739, 7601, 7601, 5739, 3055, 844, -229, -372, -189, -65};

  localparam LAT_ASIC = 2, LAT_FPGA = 18;    // cycles from x to y
  logic signed [15:0] old [64];              // old[k] is x from k cycles ago
  int errors = 0;

  fir_asic u_asic (.clk, .rst_n, .x, .y(y_asic));
  fir_fpga u_fpga (.clk, .x, .y(y_fpga));
  always #5ns clk = ~clk;

  function automatic logic signed [35:0] want(input int lat);
    want = 0;
    for (int i = 0; i < 16; i++) want += old[lat + i] * C[i];
  endfunction

  initial begin
    foreach (old[i]) old[i] = 0;
    repeat (60) @(negedge clk);              // zeros, until everything is empty
    rst_n = 1;
    for (int n = 0; n < 5000; n++) begin
      x = (n < 100) ? 16'sh8000 : $urandom;  // first the largest negative number, then random ones
      for (int k = 63; k > 0; k--) old[k] = old[k-1];
      old[0] = x;
      #1ns;
      if (y_asic !== want(LAT_ASIC)) errors++;
      if (y_fpga !== want(LAT_FPGA)) errors++;
      @(negedge clk);
    end
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
