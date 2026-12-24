module tb_mac;
  logic clk = 0, rst_n = 0, clear = 0;
  logic signed [17:0] a = 0, b = 0;
  logic signed [47:0] total, want [3];
  int errors = 0;

  mac dut (.*);
  always #5ns clk = ~clk;

  initial begin
    repeat (3) @(negedge clk);
    rst_n = 1; want = '{0, 0, 0};
    repeat (3000) begin
      a = $urandom; b = $urandom; clear = ($urandom_range(9) == 0);
      want[2] = want[1]; want[1] = want[0];
      want[0] = clear ? a * 48'(b) : want[0] + a * 48'(b);
      @(negedge clk);
      if (total !== want[2]) errors++;       // the result comes after 3 clock edges
    end
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
