// Exercise 3: a testbench for queue4. This one sends one item and finds almost nothing.
// Check it with:  scripts/grade_tb.sh labs/13_fifo/ex/tb_queue4.sv
module tb_queue4;
  logic clk = 0, rst_n = 0, in_valid = 0, in_ready, out_valid, out_ready = 0;
  logic [7:0] in_data = 0, out_data;
  int errors = 0;
  queue4 dut (.*);
  always #5 clk = ~clk;

  initial begin
    repeat (2) @(negedge clk);  rst_n = 1;
    in_valid = 1;  in_data = 42;
    @(negedge clk);
    in_valid = 0;
    #1 if (out_valid !== 1 || out_data !== 42) errors++;
    // TODO
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
