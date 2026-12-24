module tb_traffic;
  logic clk = 0, rst_n = 0, error;
  logic [15:0] errors;

  traffic dut (.*);
  always #5ns clk = ~clk;

  initial begin
    repeat (3) @(negedge clk);
    rst_n = 1;
    repeat (1_000_000) @(negedge clk);
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
