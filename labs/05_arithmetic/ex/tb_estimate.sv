module tb_estimate;
  logic [7:0] a, b, c;
  logic [16:0] y;
  int errors = 0, want;
  estimate dut (.*);
  initial begin
    for (int i = 0; i < 5000; i++) begin
      a = $urandom;  b = $urandom;  c = $urandom;
      if (i == 0) begin a = 255; b = 255; c = 255; end
      want = a + a + a + int'(b) * int'(c);
      #1 if (y !== want) begin errors++; if (errors <= 5) $display("a = %0d, b = %0d, c = %0d: y = %0d, expected %0d", a, b, c, y, want); end
    end
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
