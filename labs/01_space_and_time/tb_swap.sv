module tb_swap;
  logic clk = 0, load = 1;
  logic [7:0] a, b;

  swap dut (.clk, .load, .a_in(8'd3), .b_in(8'd7), .a, .b);
  always #5 clk = ~clk;

  initial begin
    @(negedge clk);  $display("loaded:        a = %0d, b = %0d", a, b);  load = 0;
    @(negedge clk);  $display("1 cycle later: a = %0d, b = %0d", a, b);
    if (a == 7 && b == 3) $display("RESULT: PASS"); else $display("RESULT: FAIL");
    $finish;
  end
endmodule
