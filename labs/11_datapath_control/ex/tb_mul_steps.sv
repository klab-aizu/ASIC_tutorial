module tb_mul_steps;
  logic clk = 0, rst_n = 0, start = 0, busy, done;
  logic [15:0] a = 0, b = 0;
  logic [31:0] p, want;
  int errors = 0, cyc;
  mul_steps dut (.*);
  always #5 clk = ~clk;
  task run(input logic [15:0] x, input logic [15:0] y);
    a = x;  b = y;  want = x * y;  start = 1;  cyc = 0;
    do begin @(negedge clk);  start = 0;  a = $urandom;  b = $urandom;  cyc++; end while (done !== 1 && cyc < 25);
    if (done !== 1 || cyc > 20 || p !== want) begin
      errors++;
      if (errors <= 5) begin
        if (done !== 1) $display("%0d * %0d: no done after 25 cycles", x, y);
        else $display("%0d * %0d gives %0d after %0d cycles, expected %0d", x, y, p, cyc, want);
      end
    end
    @(negedge clk);
    if (done !== 0 || busy !== 0) begin errors++; if (errors <= 5) $display("one cycle after done: done = %b, busy = %b, expected 0 and 0", done, busy); end
  endtask
  initial begin
    repeat (2) @(negedge clk);  rst_n = 1;
    @(negedge clk);
    run(3, 5);  run(65535, 65535);  run(0, 1234);  run(32768, 2);
    repeat (500) run($urandom, $urandom);
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
