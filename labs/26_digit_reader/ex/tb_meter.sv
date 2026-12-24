module tb_meter;
  logic clk = 0, rst_n = 0, clear = 0, valid = 0, ready = 0;
  logic [15:0] moved, stalled, idle, longest;
  int m = 0, s = 0, i = 0, l = 0, row = 0, errors = 0, how;
  meter dut (.*);
  always #5 clk = ~clk;
  initial begin
    repeat (2) @(negedge clk);  rst_n = 1;
    for (int n = 0; n < 6000; n++) begin
      how   = (n / 200) % 4;                                       // four kinds of traffic
      valid = (how == 0) ? 1 : (how == 1) ? $urandom_range(3) != 0 : $urandom_range(1);
      ready = (how == 0) ? (n % 7 == 0) : (how == 2) ? $urandom_range(9) == 0 : $urandom_range(1);
      clear = (n % 900 == 899) || (n == 905);
      @(negedge clk);
      if (clear) begin m = 0; s = 0; i = 0; l = 0; row = 0; end
      else if (!valid)  begin i = i + 1; row = 0; end
      else if (ready)   begin m = m + 1; row = 0; end
      else begin s = s + 1; row = row + 1; if (row > l) l = row; end
      if (moved !== m || stalled !== s || idle !== i || longest !== l) begin
        errors++;
        if (errors <= 3) $display("after cycle %0d: moved %0d, stalled %0d, idle %0d, longest %0d, expected %0d %0d %0d %0d", n, moved, stalled, idle, longest, m, s, i, l);
      end
      if (n == 899 - 1) $display("cycles 0 to 898: moved %0d, stalled %0d, idle %0d, longest stall %0d", m, s, i, l);
    end
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
