module tb_matvec;
  logic clk = 0, rst_n = 0, in_valid = 0, in_ready, out_valid, went = 0;
  logic signed [7:0] x = 0, w_data = 0, w [0:31];
  logic [4:0] w_addr;
  logic signed [18:0] y0, y1, y2, y3;
  int s [0:3], want [0:399], sent = 0, got = 0, errors = 0, cyc = 0, full = 0;
  matvec dut (.*);
  always #5 clk = ~clk;
  always @(posedge clk) begin
    if (rst_n) begin
      cyc = cyc + 1;
      if (out_valid === 1) begin
        if (got < 100 && (y0 !== want[4*got] || y1 !== want[4*got+1] || y2 !== want[4*got+2] || y3 !== want[4*got+3])) begin
          errors++;
          if (errors <= 3) $display("vector %0d: y = %0d %0d %0d %0d, expected %0d %0d %0d %0d", got, y0, y1, y2, y3, want[4*got], want[4*got+1], want[4*got+2], want[4*got+3]);
        end
        got = got + 1;  if (got == 50) full = cyc;
      end
      went = in_valid && in_ready === 1;
      if (went) begin
        for (int r = 0; r < 4; r++) begin
          if (sent % 8 == 0) s[r] = 0;
          s[r] = s[r] + x * w[(sent % 8) * 4 + r];
          want[(sent / 8) * 4 + r] = s[r];
        end
        sent = sent + 1;
      end
    end
    w_data <= w[w_addr];
  end
  always @(negedge clk) if (rst_n) begin
    if (went) in_valid = 0;
    if (!in_valid) begin in_valid = sent < 800 && (sent < 450 || $urandom_range(5) == 0);  x = (sent < 8) ? sent + 1 : (sent < 16) ? -128 : $urandom; end
  end
  initial begin
    for (int n = 0; n < 32; n++) w[n] = (n % 4 == 0) ? 1 : (n % 4 == 1) ? -128 : $urandom;
    repeat (2) @(negedge clk);  #1 rst_n = 1;
    while (got < 100 && cyc < 9000) @(negedge clk);
    repeat (10) @(negedge clk);
    if (got != 100) begin errors++; $display("%0d of 100 results came", got); end
    else $display("50 vectors in %0d cycles", full);
    if (full > 1610) begin errors++; $display("too slow: at most 1610 cycles are allowed"); end
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
