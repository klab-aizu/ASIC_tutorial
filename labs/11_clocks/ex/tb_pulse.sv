module tb_pulse;
  logic clk_a = 0, in_a = 0, clk_fast = 0, clk_slow = 0, out_fast, out_slow;
  int sent = 0, fast = 0, slow = 0;

  pulse u_fast (.clk_a, .clk_b(clk_fast), .in_a, .out_b(out_fast));
  pulse u_slow (.clk_a, .clk_b(clk_slow), .in_a, .out_b(out_slow));
  always #5ns      clk_a    = ~clk_a;
  always #1.501ns  clk_fast = ~clk_fast;
  always #23.017ns clk_slow = ~clk_slow;

  always @(negedge clk_fast) if (out_fast === 1) fast++;
  always @(negedge clk_slow) if (out_slow === 1) slow++;

  initial begin
    repeat (30) @(negedge clk_a);
    repeat (300) begin
      in_a = 1; sent++;
      @(negedge clk_a) in_a = 0;
      repeat (20 + $urandom_range(9)) @(negedge clk_a);
    end
    #500ns;
    $display("pulses: %0d sent, %0d in the fast clock, %0d in the slow clock", sent, fast, slow);
    if (fast == sent && slow == sent) $display("RESULT: PASS"); else $display("RESULT: FAIL");
    $finish;
  end
endmodule
