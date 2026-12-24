module tb_sure;
  logic clk = 0, rst_n = 0, in_valid = 0, out_valid;
  logic signed [16:0] score = 0;
  logic [3:0] digit;
  int v [0:9], want [0:299], best, kind, got = 0, errors = 0;
  logic [15:0] margin = 500;
  logic is_sure;
  int second, lead [0:299], m;
  sure dut (.*);
  always #5 clk = ~clk;
  always @(posedge clk) if (rst_n && out_valid === 1) begin
    if (got < 300 && digit !== want[got]) begin errors++; if (errors <= 4) $display("set %0d: digit %0d, expected %0d", got, digit, want[got]); end
    m = margin;
    if (got < 300 && is_sure !== (lead[got] >= m)) begin errors++; if (errors <= 4) $display("set %0d: is_sure = %0d, but the lead is %0d and the margin %0d", got, is_sure, lead[got], m); end
    got = got + 1;
  end
  initial begin
    repeat (2) @(negedge clk);  rst_n = 1;
    for (int n = 0; n < 300; n++) begin
      if (n == 200) begin in_valid = 0;  repeat (3) @(negedge clk);  margin = 60000; end   // a very careful customer
      kind = (n < 3) ? 4 : (n % 9 == 8) ? 5 : n % 4;  best = 0;
      for (int d = 0; d < 10; d++) begin
        v[d] = (kind == 4) ? ((d == 3) ? 3000 : (d == 7) ? 2499 + n : d) : (kind == 5) ? ((d == n % 10) ? 65535 : -65536) : (kind == 0) ? $urandom_range(12000) - 6000 : (kind == 1) ? -1 - $urandom_range(65535) : (kind == 2) ? $urandom_range(3) : $urandom_range(131071) - 65536;
        if (v[d] > v[best]) best = d;                               // the first one wins if two are equal
      end
      second = -70000;
      for (int d = 0; d < 10; d++) if (d != best && v[d] > second) second = v[d];
      want[n] = best;  lead[n] = v[best] - second;
      for (int d = 0; d < 10; d++) begin
        while (n > 100 && $urandom_range(3) == 0) begin in_valid = 0;  score = $urandom;  @(negedge clk); end
        in_valid = 1;  score = v[d];  @(negedge clk);
      end
    end
    in_valid = 0;  repeat (10) @(negedge clk);
    if (got != 300) begin errors++; $display("%0d results came, there should be 300", got); end
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
