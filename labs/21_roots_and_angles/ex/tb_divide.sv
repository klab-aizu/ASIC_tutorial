module tb_divide;
  logic clk = 0, rst_n = 0, in_valid = 0, in_ready, out_valid;
  logic [15:0] a = 0, q;
  logic [7:0] b = 1, r;
  int errors = 0, cyc, most = 0, wa, wb;
  divide dut (.*);
  always #5 clk = ~clk;
  initial begin
    repeat (2) @(negedge clk);  rst_n = 1;
    for (int n = 0; n < 3000 && errors < 20; n++) begin
      wa = (n < 600) ? n : (n < 700) ? 65535 - n + 600 : $urandom_range(65535);
      wb = (n < 300) ? 1 + n % 20 : (n < 700) ? 255 - n % 3 : $urandom_range(255, 1);
      a = wa;  b = wb;  in_valid = 1;  cyc = 0;
      while (in_ready !== 1 && cyc < 40) begin @(negedge clk);  cyc++; end
      cyc = 0;
      do begin @(negedge clk);  in_valid = 0;  a = $urandom;  b = $urandom;  cyc++; end while (out_valid !== 1 && cyc < 40);
      if (cyc > most) most = cyc;
      if (out_valid !== 1 || q !== wa / wb || r !== wa % wb) begin
        errors++;  if (errors <= 5) $display("%0d / %0d: q = %0d, r = %0d, expected %0d and %0d", wa, wb, q, r, wa / wb, wa % wb);
      end
    end
    if (errors == 0) $display("result after %0d cycles", most);
    if (most > 18) begin errors++; $display("too slow: at most 18 cycles are allowed"); end
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
