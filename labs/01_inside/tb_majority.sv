module tb_majority;
  logic a, b, c, y;
  int errors = 0;
  majority dut (.*);
  initial begin
    for (int i = 0; i < 8; i++) begin
      {c, b, a} = i; #10;
      $display("c b a = %b %b %b   y = %b", c, b, a, y);
      if (y !== (a + b + c >= 2'd2)) errors++;
    end
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
