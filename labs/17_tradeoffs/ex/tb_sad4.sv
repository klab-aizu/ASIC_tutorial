module tb_sad4;
  logic clk = 0, rst_n = 0, in_valid = 0, in_ready, out_valid;
  logic [31:0] a = 0, b = 0;
  logic [9:0] sum;
  int errors = 0, sent = 0, got = 0, cyc = 0, full;
  int want [0:1999];
  logic went = 0;
  sad4 dut (.*);
  always #5 clk = ~clk;
  function int model(input logic [31:0] p, input logic [31:0] q);
    model = 0;
    for (int i = 0; i < 4; i++) model += (p[8*i +: 8] > q[8*i +: 8]) ? p[8*i +: 8] - q[8*i +: 8] : q[8*i +: 8] - p[8*i +: 8];
  endfunction
  always @(posedge clk) if (rst_n) begin
    cyc = cyc + 1;
    if (out_valid === 1) begin
      if (got >= sent + (in_valid && in_ready) || sum !== want[got]) begin errors++; if (errors <= 5) $display("result %0d is %0d, expected %0d", got, sum, want[got]); end
      got = got + 1;
    end
    went = in_valid && in_ready === 1;
    if (went) sent = sent + 1;
  end
  always @(negedge clk) if (rst_n) begin
    if (went) in_valid = 0;
    if (!in_valid) begin
      a = (sent == 0) ? 32'hFFFFFFFF : $urandom;  b = (sent == 0) ? 0 : $urandom;
      in_valid = sent < 1500 && (sent < 500 || $urandom_range(2) == 0);
      if (in_valid) want[sent] = model(a, b);
    end
  end
  initial begin
    repeat (2) @(negedge clk);  #1 rst_n = 1;
    while (got < 500 && cyc < 5000) @(negedge clk);
    full = cyc;
    while (got < 1500 && cyc < 20000) @(negedge clk);
    $display("500 results in %0d cycles", full);
    if (got < 1500) begin errors++; $display("only %0d of 1500 results came", got); end
    if (full > 2010) begin errors++; $display("too slow: at most 2010 cycles are allowed"); end
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
