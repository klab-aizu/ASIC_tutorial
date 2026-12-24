module tb_clz8;
  logic [7:0] x;
  logic [3:0] n;
  int want, errors = 0;
  clz8 dut (.*);
  initial begin
    for (int i = 0; i < 256; i++) begin
      x = i;  want = 8;
      for (int v = i; v > 0; v = v / 2) want--;
      #10;
      if (n !== want) begin
        errors++;
        if (errors <= 5) $display("x = %b gives %0d, expected %0d", x, n, want);
      end
    end
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d of 256 inputs are wrong", errors);
    $finish;
  end
endmodule
