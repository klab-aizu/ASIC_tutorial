module tb_add_up;
  logic clk = 0, rst_n = 0;
  logic in_valid = 0, in_ready, in_last = 0, out_valid, out_ready = 0, out_last;
  logic [15:0] in_data = 0;
  logic [31:0] out_data, sum, old;
  logic [31:0] want [$];
  logic waited = 0;
  int errors = 0, got = 0, n, stops = 0, fast = 0;

  add_up dut (.*);
  always #5ns clk = ~clk;

  always @(negedge clk) out_ready = ($urandom_range(5) == 0);        // a slow receiver
  always @(posedge clk) if (rst_n) begin
    if (waited && (out_valid !== 1 || out_data !== old)) errors++;
    waited = out_valid && !out_ready;
    old = out_data;
    if (out_valid === 1 && out_ready) begin
      got++;
      if (want.size() == 0 || out_data !== want.pop_front() || out_last !== 1) errors++;
    end
    if (in_valid && !in_ready) stops++;
  end

  initial begin
    repeat (3) @(negedge clk);
    rst_n = 1;
    repeat (200) begin
      n = $urandom_range(12, 1); sum = 0;
      for (int i = 0; i < n; i++) begin
        in_valid = 1; in_data = $urandom; in_last = (i == n - 1); sum += in_data;
        if (in_last) want.push_back(sum);
        do @(posedge clk); while (!in_ready);
        @(negedge clk) in_valid = 0;
        if ($urandom_range(3) == 0) @(negedge clk);
      end
    end
    repeat (100) @(negedge clk);
    $display("%0d of 200 sums came, the sender had to wait in %0d cycles", got, stops);
    if (got != 200) errors++;
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
  initial #2ms begin $display("RESULT: FAIL, nothing happens any more"); $finish; end
endmodule
