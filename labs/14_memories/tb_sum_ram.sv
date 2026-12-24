module tb_sum_ram;
  logic clk = 0, rst_n = 0, we = 0, start = 0, done;
  logic [3:0] waddr = 0;
  logic [7:0] wdata = 0;
  logic [11:0] sum;
  int errors = 0, want, cyc;
  sum_ram dut (.*);
  always #5 clk = ~clk;
  initial begin
    repeat (2) @(negedge clk);  rst_n = 1;
    for (int k = 0; k < 50; k++) begin
      want = 0;
      for (int i = 0; i < 16; i++) begin
        we = 1;  waddr = i;  wdata = (k == 0) ? 255 : $urandom;  want += wdata;
        @(negedge clk);
      end
      we = 0;  start = 1;  cyc = 0;
      do begin @(negedge clk);  start = 0;  cyc++; end while (done !== 1 && cyc < 100);
      if (k == 0) $display("16 numbers in %0d cycles, sum = %0d", cyc, sum);
      if (sum !== want) begin errors++; if (errors <= 5) $display("sum = %0d, expected %0d", sum, want); end
    end
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
