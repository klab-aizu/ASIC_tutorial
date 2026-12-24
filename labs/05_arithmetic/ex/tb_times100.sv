module tb_times100;
  logic [15:0] a;
  logic [22:0] y;
  int errors = 0;
  times100 dut (.*);
  initial begin
    for (int i = 0; i < 65536; i++) begin
      a = i;
      #1 if (y !== i * 100) begin
        errors++;
        if (errors <= 5) $display("a = %0d gives %0d, expected %0d", a, y, i * 100);
      end
    end
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d of 65536 products are wrong", errors);
    $finish;
  end
endmodule
