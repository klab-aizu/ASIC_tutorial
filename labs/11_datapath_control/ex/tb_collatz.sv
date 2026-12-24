module tb_collatz;
  logic clk = 0, rst_n = 0, start = 0, busy, done;
  logic [7:0] n = 0, steps;
  int errors = 0, cyc, want, v;
  collatz dut (.*);
  always #5 clk = ~clk;
  initial begin
    repeat (2) @(negedge clk);  rst_n = 1;
    @(negedge clk);
    for (int i = 1; i < 256; i++) begin
      v = i;  want = 0;
      while (v != 1) begin v = (v % 2 == 0) ? v / 2 : 3 * v + 1;  want++; end
      n = i;  start = 1;  cyc = 0;
      do begin @(negedge clk);  start = 0;  n = $urandom;  cyc++; end while (done !== 1 && cyc < 300);
      if (done !== 1 || steps !== want || cyc > want + 3) begin
        errors++;
        if (errors <= 5) begin
          if (done !== 1) $display("n = %0d: no done after 300 cycles", i);
          else $display("n = %0d: %0d steps after %0d cycles, expected %0d steps", i, steps, cyc, want);
        end
      end
      @(negedge clk);
      if (done !== 0 || busy !== 0) begin errors++; if (errors <= 5) $display("one cycle after done: done = %b, busy = %b", done, busy); end
    end
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
