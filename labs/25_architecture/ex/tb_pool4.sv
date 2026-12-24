module tb_pool4;
  logic clk = 0, rst_n = 0, in_valid = 0, in_ready, out_valid, out_ready = 1, went = 0, held = 0;
  logic [7:0] value = 0, out, old;
  int v [0:2879], want [0:719], sent = 0, got = 0, errors = 0, cyc = 0, full = 0, m, a;      // 5 pictures
  pool4 dut (.*);
  always #5 clk = ~clk;
  always @(posedge clk) if (rst_n) begin
    cyc = cyc + 1;
    if (held && (out_valid !== 1 || out !== old)) begin errors++; if (errors <= 5) $display("cycle %0d: the output changed while out_ready was 0", cyc); end
    if (out_valid === 1 && out_ready) begin
      if (got < 720 && out !== want[got]) begin errors++; if (errors <= 5) $display("picture %0d, value %0d (channel %0d): %0d, expected %0d", got / 144, got % 144, got % 4, out, want[got]); end
      got = got + 1;  if (got == 288) full = cyc;
    end
    held = out_valid === 1 && !out_ready;  old = out;
    went = in_valid && in_ready === 1;  if (went) sent = sent + 1;
  end
  always @(negedge clk) if (rst_n) begin
    if (went) in_valid = 0;
    if (!in_valid) in_valid = (sent < 2880) && (sent < 1728 || $urandom_range(2) != 0);
    value = in_valid ? v[sent] : $urandom;
    out_ready = (got < 288) || $urandom_range(2) == 0;
  end
  initial begin
    for (int i = 0; i < 2880; i++) v[i] = (i < 576) ? (i / 48) * 10 + (i / 4) % 12 + 100 * (i % 4 == 1) : $urandom_range(255);
    for (int p = 0; p < 5; p++) for (int y = 0; y < 6; y++) for (int x = 0; x < 6; x++) for (int c = 0; c < 4; c++) begin
      m = 0;
      for (int r = 0; r < 2; r++) for (int k = 0; k < 2; k++) begin a = v[576*p + 48*(2*y+r) + 4*(2*x+k) + c];  if (a > m) m = a; end
      want[144*p + 24*y + 4*x + c] = m;
    end
    repeat (2) @(negedge clk);  #1 rst_n = 1;
    while (got < 720 && cyc < 20000) @(negedge clk);
    repeat (20) @(negedge clk);
    if (got != 720) begin errors++; $display("%0d results came, there should be 720", got); end
    if (full > 1160) begin errors++; $display("two pictures took %0d cycles. Without waiting it's one value per cycle, about 1152", full); end
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
