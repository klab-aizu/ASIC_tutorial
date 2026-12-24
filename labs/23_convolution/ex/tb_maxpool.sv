module tb_maxpool;
  logic clk = 0, rst_n = 0, in_valid = 0, out_valid;
  logic [7:0] pixel = 0, out;
  int img [0:1023], errors = 0, n = 0, got = 0, a, m;          // four images of 16 x 16
  maxpool dut (.*);
  always #5 clk = ~clk;
  task look;
    if (out_valid === 1) begin
      a = (got / 8) * 32 + (got % 8) * 2;  m = 0;
      for (int k = 0; k < 2; k++) for (int l = 0; l < 2; l++) if (got < 256 && img[a + 16*k + l] > m) m = img[a + 16*k + l];
      if (got < 256 && (out !== m || n < a + 18)) begin errors++; if (errors <= 5) $display("output %0d: %0d, expected %0d", got, out, m); end
      got++;
    end
  endtask
  initial begin
    for (int i = 0; i < 1024; i++) img[i] = (i < 32) ? i : $urandom_range(255);
    @(negedge clk);  rst_n = 1;
    while (n < 1024) begin
      in_valid = (n < 500) || ($urandom_range(2) != 0);  pixel = in_valid ? img[n] : $urandom;
      @(negedge clk);  if (in_valid) n++;
      look;
    end
    in_valid = 0;  repeat (10) begin @(negedge clk);  look; end
    if (got != 256) begin errors++; $display("%0d pixels came, expected 256", got); end
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
