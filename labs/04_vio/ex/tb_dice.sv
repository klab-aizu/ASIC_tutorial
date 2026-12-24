module tb_dice;
  logic clk = 0, rst_n = 0, btn = 0;
  logic [2:0] value;
  int errors = 0, want = 1;

  dice dut (.*);
  always #5ns clk = ~clk;

  task check(input string what);
    if (value !== want) begin
      errors++;
      if (errors < 10) $display("%0t %s: value = %0d, but it should be %0d", $time, what, value, want);
    end
  endtask

  initial begin
    repeat (3) @(negedge clk);
    check("reset");
    rst_n = 1;
    for (int n = 0; n < 30; n++) begin
      btn = 1;
      repeat (n) begin @(negedge clk); want = want % 6 + 1; check("pressed"); end
      btn = 0;
      repeat (3) begin @(negedge clk); check("released"); end
    end
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
