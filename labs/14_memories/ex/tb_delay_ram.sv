module tb_delay_ram;
  logic clk = 0, rst_n = 0, en = 0;
  logic [7:0] in = 0, out;
  int errors = 0, n = 0;
  logic [7:0] list [0:9999];
  delay_ram #(8, 64) dut (.*);
  always #5 clk = ~clk;
  initial begin
    repeat (2) @(negedge clk);  rst_n = 1;
    for (int i = 0; i < 6000; i++) begin
      en = (i < 200) ? 1 : $urandom;  in = $urandom;
      if (en) begin list[n] = in;  n++; end
      @(negedge clk);
      // n - 1 is the newest sample
      if (n > 64 && out !== list[n - 1 - 64]) begin errors++; if (errors <= 5) $display("after sample %0d (en = %b): out = %0d, expected %0d", n - 1, en, out, list[n - 65]); end
    end
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
