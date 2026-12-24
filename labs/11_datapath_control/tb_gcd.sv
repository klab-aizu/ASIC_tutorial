// needs: gcd_swap.sv
module tb_gcd;
  logic clk = 0, rst_n = 0, start = 0, busy, done, busy2, done2;
  logic [15:0] a = 0, b = 0, result, result2;
  int errors = 0, t1, t2, cyc, want;
  gcd      one (.*);
  gcd_swap two (.clk, .rst_n, .start, .a, .b, .busy(busy2), .done(done2), .result(result2));
  always #5 clk = ~clk;

  function int model(input int p, input int q);
    int r;
    while (q != 0) begin r = p % q;  p = q;  q = r; end
    model = p;
  endfunction

  task run(input int p, input int q, input bit show);
    a = p;  b = q;  start = 1;  want = model(p, q);  t1 = 0;  t2 = 0;  cyc = 0;
    while ((t1 == 0 || t2 == 0) && cyc < 200000) begin
      @(negedge clk);  start = 0;  a = $urandom;  b = $urandom;  cyc++;
      if (done  && t1 == 0) begin t1 = cyc;  if (result  !== want) begin errors++; $display("gcd(%0d, %0d) = %0d, expected %0d", p, q, result, want); end end
      if (done2 && t2 == 0) begin t2 = cyc;  if (result2 !== want) begin errors++; $display("gcd_swap(%0d, %0d) = %0d, expected %0d", p, q, result2, want); end end
    end
    if (cyc >= 200000) begin errors++; $display("no answer for %0d, %0d", p, q); end
    if (show) $display("%5d %5d | %5d | %6d %9d", p, q, want, t1, t2);
    @(negedge clk);
  endtask

  initial begin
    repeat (2) @(negedge clk);  rst_n = 1;
    $display("    a     b |   gcd | cycles: gcd  gcd_swap");
    run(48, 18, 1);  run(18, 48, 1);  run(7, 7, 1);  run(1000, 999, 1);  run(1, 1000, 1);  run(65535, 1, 1);
    repeat (200) run($urandom_range(500, 1), $urandom_range(500, 1), 0);
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
