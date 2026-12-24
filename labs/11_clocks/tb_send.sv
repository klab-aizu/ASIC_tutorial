module tb_send;
  logic clk_a = 0, clk_b = 0, start_a = 0, ready_a, valid_b;
  logic [15:0] data_a = 0, data_b, want [$];
  int errors = 0, got = 0;

  send dut (.*);
  always #5ns     clk_a = ~clk_a;
  always #3.501ns clk_b = ~clk_b;

  always @(negedge clk_b) if (valid_b === 1) begin
    got++;
    if (want.size() == 0 || data_b !== want.pop_front()) errors++;
  end

  initial begin
    repeat (5) @(negedge clk_a);
    repeat (500) begin
      while (!ready_a) @(negedge clk_a);
      data_a = $urandom; start_a = 1; want.push_back(data_a);
      @(negedge clk_a) start_a = 0; data_a = $urandom;
      repeat ($urandom_range(5)) @(negedge clk_a);
    end
    #500ns;
    if (got != 500) errors++;
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors, %0d of 500 numbers", errors, got);
    $finish;
  end
endmodule
