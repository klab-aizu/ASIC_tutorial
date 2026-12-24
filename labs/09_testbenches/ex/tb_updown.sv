// Exercise 2: a testbench for updown. Start from this one, which finds almost nothing.
// Check it with:  scripts/grade_tb.sh labs/09_testbenches/ex/tb_updown.sv
module tb_updown;
  logic clk = 0, rst_n = 0, enter = 0, leave = 0, set = 0, full;
  logic [7:0] value = 0, free;
  int errors = 0;
  updown dut (.*);
  always #5 clk = ~clk;

  initial begin
    repeat (2) @(negedge clk);  rst_n = 1;
    enter = 1;
    repeat (3) @(negedge clk);
    if (free !== 197) errors++;
    // TODO
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
