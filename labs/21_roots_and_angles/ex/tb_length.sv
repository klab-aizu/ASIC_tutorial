module tb_length;
  logic clk = 0, rst_n = 0, in_valid = 0, in_ready, out_valid;
  logic signed [9:0] x = 0, y = 0;
  logic [9:0] len;
  int errors = 0, cyc, most = 0, wx, wy;
  real want, e, worst = 0;
  length dut (.*);
  always #5 clk = ~clk;
  initial begin
    repeat (2) @(negedge clk);  rst_n = 1;
    for (int n = 0; n < 6000 && errors < 20; n++) begin
      wx = $urandom_range(1022) - 511;  wy = $urandom_range(1022) - 511;
      if (n < 9) begin wx = (n % 3 - 1) * 511;  wy = (n / 3 - 1) * 511; end
      else if (n < 800) begin wx = $urandom_range(20) - 10;  wy = $urandom_range(20) - 10; end
      x = wx;  y = wy;  in_valid = 1;  cyc = 0;
      while (in_ready !== 1 && cyc < 40) begin @(negedge clk);  cyc++; end
      cyc = 0;
      do begin @(negedge clk);  in_valid = 0;  x = $urandom;  y = $urandom;  cyc++; end while (out_valid !== 1 && cyc < 40);
      if (cyc > most) most = cyc;
      want = $sqrt(1.0 * wx * wx + 1.0 * wy * wy);  e = len - want;  if (e < 0) e = -e;
      if (e > worst) worst = e;
      if (out_valid !== 1 || !(e <= 1.0)) begin errors++; if (errors <= 5) $display("x = %0d, y = %0d: length %0d, expected about %0.1f", wx, wy, len, want); end
    end
    if (errors == 0) $display("largest error %0.2f, result after %0d cycles", worst, most);
    if (most > 12) begin errors++; $display("too slow: at most 12 cycles are allowed"); end
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
