// needs: sqrt_try.sv sqrt.sv
module tb_sqrt;
  logic clk = 0, rst_n = 0, in_valid = 0;
  logic [4:0] in_ready, out_valid;
  logic [15:0] x = 0;
  logic [7:0] root [0:4];
  int errors = 0, want, cyc, took [0:4], seen;
  sqrt_try  s0 (.clk, .rst_n, .in_valid, .in_ready(in_ready[0]), .x, .out_valid(out_valid[0]), .root(root[0]));
  sqrt #(1) s1 (.clk, .rst_n, .in_valid, .in_ready(in_ready[1]), .x, .out_valid(out_valid[1]), .root(root[1]));
  sqrt #(2) s2 (.clk, .rst_n, .in_valid, .in_ready(in_ready[2]), .x, .out_valid(out_valid[2]), .root(root[2]));
  sqrt #(4) s3 (.clk, .rst_n, .in_valid, .in_ready(in_ready[3]), .x, .out_valid(out_valid[3]), .root(root[3]));
  sqrt #(8) s4 (.clk, .rst_n, .in_valid, .in_ready(in_ready[4]), .x, .out_valid(out_valid[4]), .root(root[4]));
  always #5 clk = ~clk;
  initial begin
    repeat (2) @(negedge clk);  rst_n = 1;
    for (int n = 0; n < 6000; n++) begin
      if (n < 2000) x = n; else if (n < 2100) x = 65535 - (n - 2000); else x = $urandom;
      want = 0;  while ((want + 1) * (want + 1) <= x) want++;
      in_valid = 1;  cyc = 0;  seen = 0;
      while (seen != 31 && cyc < 20) begin
        @(negedge clk);  in_valid = 0;  cyc++;
        for (int d = 0; d < 5; d++) if (out_valid[d] === 1) begin
          seen = seen | (1 << d);  took[d] = cyc;
          if (root[d] !== want) begin errors++; if (errors <= 5) $display("design %0d: the root of %0d is %0d, expected %0d", d, x, root[d], want); end
        end
      end
      if (seen != 31) errors++;
    end
    $display("sqrt_try:    result after %0d cycles", took[0]);
    for (int d = 1; d < 5; d++) $display("sqrt, K = %0d: result after %0d cycles", 1 << (d - 1), took[d]);
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
