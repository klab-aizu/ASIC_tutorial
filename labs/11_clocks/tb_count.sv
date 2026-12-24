// The counter in clk_a goes up slowly, so in clk_b two numbers in a row are equal, or the second is 1 higher.
module tb_count;
  logic clk_a = 0, clk_b = 0;
  logic [7:0] bad, gray, bad_old, gray_old;
  int wrong_bad = 0, wrong_gray = 0;

  count_bad  u_bad  (.clk_a, .clk_b, .count_b(bad));
  count_gray u_gray (.clk_a, .clk_b, .count_b(gray));
  always #5ns     clk_a = ~clk_a;       // 100 MHz
  always #3.501ns clk_b = ~clk_b;       // about 143 MHz

  initial begin
    repeat (10) @(negedge clk_b);
    repeat (20000) begin
      bad_old = bad; gray_old = gray;
      @(negedge clk_b);
      if (bad != bad_old && bad != 8'(bad_old + 1)) begin
        wrong_bad++;
        if (wrong_bad <= 5) $display("%t: count_bad jumps from %0d to %0d", $realtime, bad_old, bad);
      end
      if (gray != gray_old && gray != 8'(gray_old + 1)) wrong_gray++;
    end
    $display("wrong steps: count_bad %0d, count_gray %0d", wrong_bad, wrong_gray);
    $finish;
  end
endmodule
