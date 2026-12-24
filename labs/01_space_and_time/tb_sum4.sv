// Gives the same four numbers to both circuits and prints what they do.
// needs: sum4_space.sv sum4_time.sv
module tb_sum4;
  logic clk = 0, start = 0;
  logic [7:0] a = 0, b = 0, c = 0, d = 0, x = 0;
  logic [9:0] sum_space, sum_time;

  sum4_space u_space (.a, .b, .c, .d, .sum(sum_space));
  sum4_time  u_time  (.clk, .start, .x, .sum(sum_time));

  always #5 clk = ~clk;                 // a clock cycle of 10 ns

  initial begin
    $display("time     x  start | sum_time   sum_space");
    @(negedge clk);  a = 10; b = 20; c = 30; d = 40;     // all four at once
    x = 10; start = 1;                                   // the first one
    @(negedge clk);  show();  x = 20; start = 0;
    @(negedge clk);  show();  x = 30;
    @(negedge clk);  show();  x = 40;
    @(negedge clk);  show();
    if (sum_space == 100 && sum_time == 100) $display("RESULT: PASS");
    else                                     $display("RESULT: FAIL");
    $finish;
  end

  task show();
    $display("%2.0f ns  %3d    %b   |   %3d        %3d", $realtime, x, start, sum_time, sum_space);
  endtask
endmodule
