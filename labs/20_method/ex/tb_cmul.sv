module tb_cmul;
  logic clk = 0, rst_n = 0, in_valid = 0, in_ready, out_valid, went = 0;
  logic signed [7:0] a = 0, b = 0, c = 0, d = 0;
  logic signed [16:0] re, im;
  int qr [0:1023], qi [0:1023], sent = 0, got = 0, errors = 0, cyc = 0, full = 0;
  cmul dut (.*);
  always #5 clk = ~clk;
  always @(posedge clk) if (rst_n) begin
    cyc = cyc + 1;
    if (out_valid === 1) begin
      if (got >= sent) begin errors++; if (errors <= 5) $display("a result came without an input"); end
      else if (re !== qr[got] || im !== qi[got]) begin errors++; if (errors <= 5) $display("number %0d: %0d %0di, expected %0d %0di", got, re, im, qr[got], qi[got]); end
      got = got + 1;  if (got == 500) full = cyc;
    end
    went = in_valid && in_ready === 1;
    if (went) begin qr[sent] = a*c - b*d;  qi[sent] = a*d + b*c;  sent = sent + 1; end
  end
  always @(negedge clk) if (rst_n) begin
    if (went) in_valid = 0;
    if (!in_valid) begin
      in_valid = sent < 1000 && (sent < 600 || $urandom_range(3) == 0);
      a = $urandom;  b = $urandom;  c = $urandom;  d = $urandom;
      if (sent < 16) begin a = sent[0] ? -128 : 127;  b = sent[1] ? -128 : 127;  c = sent[2] ? -128 : 127;  d = sent[3] ? -128 : 127; end
    end
  end
  initial begin
    repeat (2) @(negedge clk);  #1 rst_n = 1;
    while (got < 1000 && cyc < 12000) @(negedge clk);
    repeat (5) @(negedge clk);
    if (got != 1000) begin errors++; $display("%0d results came for 1000 inputs", got); end
    else $display("500 results in %0d cycles", full);
    if (full > 2010) begin errors++; $display("too slow: at most 2010 cycles are allowed"); end
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
