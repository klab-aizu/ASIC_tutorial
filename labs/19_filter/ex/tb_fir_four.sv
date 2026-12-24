module tb_fir_four;
  logic clk = 0, rst_n = 0, in_valid = 0, in_ready, out_valid, went = 0;
  logic signed [7:0] x = 0, c0, c1, c2, c3, list [0:1999];
  logic signed [18:0] y;
  int sent = 0, got = 0, errors = 0, cyc = 0, full = 0;
  fir_four dut (.*);
  always #5 clk = ~clk;
  function int s(input int n);  s = (n < 0) ? 0 : list[n]; endfunction
  function int want(input int n);
    want = c0*(s(n) + s(n-7)) + c1*(s(n-1) + s(n-6)) + c2*(s(n-2) + s(n-5)) + c3*(s(n-3) + s(n-4));
  endfunction
  always @(posedge clk) if (rst_n) begin
    cyc = cyc + 1;
    if (out_valid === 1) begin
      if (y !== want(got)) begin errors++; if (errors <= 5) $display("sample %0d: y = %0d, expected %0d", got, y, want(got)); end
      got = got + 1;  if (got == 500) full = cyc;
    end
    went = in_valid && in_ready === 1;  if (went) sent = sent + 1;
  end
  always @(negedge clk) if (rst_n) begin
    if (went) in_valid = 0;
    if (!in_valid) begin in_valid = sent < 1000 && (sent < 600 || $urandom_range(5) == 0);  x = in_valid ? list[sent] : $urandom; end
  end
  initial begin
    c0 = -128;  c1 = 127;  c2 = 40;  c3 = -82;
    for (int i = 0; i < 2000; i++) list[i] = (i < 20) ? (i < 10 ? -128 : 127) : $urandom;
    repeat (2) @(negedge clk);  #1 rst_n = 1;
    while (got < 1000 && cyc < 12000) @(negedge clk);
    if (got < 1000) begin errors++; $display("only %0d of 1000 results came", got); end
    else $display("500 samples in %0d cycles", full);
    if (full > 2010) begin errors++; $display("too slow: at most 2010 cycles are allowed"); end
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
