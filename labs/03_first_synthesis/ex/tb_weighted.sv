module tb_weighted;
  logic [7:0] a, b, k;
  logic [16:0] y;
  int errors = 0;
  weighted dut (.*);
  initial begin
    for (int i = 0; i < 20000; i++) begin
      {a, b, k} = $urandom;
      if (i == 0) {a, b, k} = '1;             // the largest result
      #1 if (y !== a * k + b * k + 17'd0) errors++;
    end
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d of 20000 results are wrong", errors);
    $finish;
  end
endmodule
