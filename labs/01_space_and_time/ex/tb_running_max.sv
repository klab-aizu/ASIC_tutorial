module tb_running_max;
  logic clk = 0, start;
  logic [7:0] x, max, want = 0;
  int errors = 0;
  running_max dut (.*);
  always #5 clk = ~clk;

  initial begin
    for (int i = 0; i < 1000; i++) begin
      @(negedge clk);
      if (i > 0 && max !== want) begin
        errors++;
        if (errors <= 5) $display("cycle %0d: x = %0d, start = %b, max is %0d, expected %0d", i, x, start, max, want);
      end
      start = (i == 0) || ($urandom_range(9) == 0);
      x = $urandom;
      if (start || x > want) want = x;
    end
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d of 1000 cycles are wrong", errors);
    $finish;
  end
endmodule
