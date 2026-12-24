module tb_sat_add;
  logic signed [7:0] a, b, y;
  int want, errors = 0;
  sat_add dut (.*);
  initial begin
    for (int i = -128; i < 128; i++)
      for (int j = -128; j < 128; j++) begin
        a = i;  b = j;  want = i + j;
        if (want > 127) want = 127;
        if (want < -128) want = -128;
        #1;
        if (y !== want) begin
          errors++;
          if (errors % 3000 == 1) $display("%0d + %0d gives %0d, expected %0d", i, j, y, want);
        end
      end
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d of 65536 sums are wrong", errors);
    $finish;
  end
endmodule
