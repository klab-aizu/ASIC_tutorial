module tb_sobel;
  logic clk = 0, rst_n = 0, in_valid = 0, out_valid;
  logic [71:0] win = 0;
  logic [7:0] out;
  int w [0:8], want [0:4095], sent = 0, got = 0, errors = 0, gx, gy, base;
  sobel dut (.*);
  always #5 clk = ~clk;
  always @(posedge clk) if (rst_n) begin
    if (out_valid === 1) begin
      if (got >= sent) begin errors++; if (errors <= 5) $display("a result came without a window"); end
      else if (out !== want[got]) begin errors++; if (errors <= 5) $display("window %0d: %0d, expected %0d", got, out, want[got]); end
      got = got + 1;
    end
    if (in_valid) begin
      gx = (w[2] + 2*w[5] + w[8]) - (w[0] + 2*w[3] + w[6]);  gy = (w[6] + 2*w[7] + w[8]) - (w[0] + 2*w[1] + w[2]);
      if (gx < 0) gx = -gx;
      if (gy < 0) gy = -gy;
      want[sent] = (gx + gy > 255) ? 255 : gx + gy;  sent = sent + 1;
    end
  end
  initial begin
    @(negedge clk);  #1 rst_n = 1;
    for (int n = 0; n < 3000; n++) begin
      @(negedge clk);  in_valid = (n < 1500) || $urandom_range(1);
      base = $urandom_range(215);
      for (int i = 0; i < 9; i++) begin
        w[i] = (n < 20) ? ((i % 3 == 2) ? 255 : 0) : (n < 40) ? ((i / 3 == 0) ? 255 : 0) : (n % 4) ? base + $urandom_range(40) : $urandom_range(255);
        win[8*i +: 8] = w[i];
      end
    end
    @(negedge clk);  in_valid = 0;  repeat (30) @(negedge clk);
    if (got != sent) begin errors++; $display("%0d results for %0d windows", got, sent); end
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
