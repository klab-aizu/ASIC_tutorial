module tb_diff_mac;
  logic clk = 0, rst_n = 0, clear = 0;
  logic signed [15:0] a = 0, b = 0, c = 0;
  logic signed [47:0] total, want [4];
  int errors = 0;

  diff_mac dut (.*);
  always #5ns clk = ~clk;

  initial begin
    repeat (3) @(negedge clk);
    rst_n = 1; want = '{0, 0, 0, 0};
    for (int n = 0; n < 3000; n++) begin
      a = $urandom; b = $urandom; c = $urandom; clear = ($urandom_range(9) == 0);
      if (n < 20) begin a = -32768; b = 32767; end    // the largest difference
      for (int k = 3; k > 0; k--) want[k] = want[k-1];
      want[0] = clear ? (48'(a) - b) * c : want[0] + (48'(a) - b) * c;
      @(negedge clk);
      if (total !== want[3]) errors++;       // the result comes after 4 clock edges
    end
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
