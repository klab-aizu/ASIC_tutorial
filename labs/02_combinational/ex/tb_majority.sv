module tb_majority;
  logic a, b, c, y;
  int errors = 0;
  majority dut (.*);
  initial begin
    for (int i = 0; i < 8; i++) begin
      {a, b, c} = i;
      #10 $display("%b %b %b   y = %b", a, b, c, y);
      if (y !== (a + b + c + 2'd0 >= 2)) errors++;
    end
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d of 8 rows are wrong", errors);
    $finish;
  end
endmodule
