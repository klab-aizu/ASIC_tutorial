module tb_sure;
  logic clk = 0, rst_n = 0, in_valid = 0, out_valid;
  logic signed [9:0][16:0] score = 0;
  logic [3:0]  digit;
  logic [17:0] margin;
  int errors = 0, v [10], best, second, want, n;

  argmax_sure dut (.*);
  always #5ns clk = ~clk;

  initial begin
    repeat (3) @(negedge clk);
    rst_n = 1;
    for (int t = 0; t < 1000; t++) begin
      for (int i = 0; i < 10; i++) begin
        if (t == 0)      v[i] = -65536 + i;             // all of them negative
        else if (t == 1) v[i] = (i == 0) ? 65535 : -65536;
        else if (t == 2) v[i] = 7;                      // all of them equal
        else             v[i] = $urandom_range(131071) - 65536;
        score[i] = v[i];
      end
      want = 0;
      for (int i = 1; i < 10; i++) if (v[i] > v[want]) want = i;
      best = v[want]; second = -1000000;
      for (int i = 0; i < 10; i++) if (i != want && v[i] > second) second = v[i];
      @(negedge clk) in_valid = 1;
      @(negedge clk) in_valid = 0;
      score = 'x;
      n = 0;
      while (!out_valid && n < 100) begin @(negedge clk); n++; end
      if (digit !== want || margin !== best - second) begin
        errors++; if (errors <= 3) $display("test %0d: got %0d and %0d, but it should be %0d and %0d", t, digit, margin, want, best - second);
      end
      repeat ($urandom_range(20)) @(negedge clk);
    end
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
