module tb_absdiff;
  logic [7:0] a, b, y;
  int want, errors = 0;
  absdiff dut (.*);
  initial begin
    for (int i = 0; i < 256; i++)
      for (int j = 0; j < 256; j++) begin
        a = i;  b = j;  want = (i > j) ? i - j : j - i;
        #1 if (y !== want) begin
          errors++;
          if (errors <= 5) $display("a=%0d b=%0d gives %0d, expected %0d", a, b, y, want);
        end
      end
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d of 65536 cases are wrong", errors);
    $finish;
  end
endmodule
