module tb_transpose;
  logic clk = 0, rst_n = 0, in_valid = 0, out_valid;
  logic [31:0] row = 0, col, want;
  logic [7:0] old [0:15], now [0:15];
  int errors = 0, step = 0;
  transpose dut (.*);
  always #5 clk = ~clk;
  initial begin
    @(negedge clk);  rst_n = 1;
    while (step < 800) begin
      in_valid = (step < 400) || ($urandom_range(2) != 0);
      for (int c = 0; c < 4; c++) begin
        row[8*c +: 8] = (step < 4) ? 10 * (step + 1) + c + 1 : $urandom;
        now[4*(step % 4) + c] = in_valid ? row[8*c +: 8] : now[4*(step % 4) + c];
        want[8*c +: 8] = old[4*c + step % 4];
      end
      #2;
      if (out_valid !== (in_valid && step >= 4)) begin errors++; if (errors <= 5) $display("step %0d: out_valid = %b", step, out_valid); end
      else if (out_valid && col !== want) begin errors++; if (errors <= 5) $display("step %0d: col = %0d %0d %0d %0d, expected %0d %0d %0d %0d", step, col[7:0], col[15:8], col[23:16], col[31:24], want[7:0], want[15:8], want[23:16], want[31:24]); end
      @(negedge clk);
      if (in_valid) begin
        step++;
        if (step % 4 == 0) for (int n = 0; n < 16; n++) old[n] = now[n];
      end
    end
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
