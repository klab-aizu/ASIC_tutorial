`timescale 1ns/1ps
module tb_dot4;
  reg clk = 0, rst_n = 0, clear = 0, wr_valid = 0, wr_sel = 0, start = 0;
  reg [7:0] wr_data = 0, len = 0;
  wire busy, done; wire [25:0] result;
  dot4 dut (.clk(clk), .rst_n(rst_n), .clear(clear), .wr_valid(wr_valid), .wr_sel(wr_sel), .wr_data(wr_data),
            .start(start), .len(len), .busy(busy), .done(done), .result(result));
  always #5 clk = ~clk;
  reg signed [7:0] x [0:1023], w [0:1023];
  integer i, t, n, sum, bad = 0, seed = 1;
  task send(input sel, input [7:0] b); begin wr_valid <= 1; wr_sel <= sel; wr_data <= b; @(posedge clk); #1; end endtask
  initial begin
    repeat (4) @(posedge clk); #1 rst_n = 1;
    for (t = 0; t < 6; t = t + 1) begin
      n = (t == 0) ? 1 : (t == 5) ? 256 : 1 + ($unsigned($random(seed)) % 40);
      clear <= 1; @(posedge clk); #1 clear <= 0;
      sum = 0;
      for (i = 0; i < 4*n; i = i + 1) begin
        x[i] = (t == 5) ? -128 : $random(seed); w[i] = (t == 5) ? -128 : $random(seed); sum = sum + x[i]*w[i];
      end
      for (i = 0; i < 4*n; i = i + 1) send(0, x[i]);
      for (i = 0; i < 4*n; i = i + 1) send(1, w[i]);
      wr_valid <= 0; repeat (3) @(posedge clk); #1;
      len <= n - 1; start <= 1; @(posedge clk); #1 start <= 0;
      while (!done) @(negedge clk);
      if ($signed(result) !== sum) begin bad = bad + 1; $display("%0d words: got %0d, expected %0d", n, $signed(result), sum); end
      else $display("%0d words: %0d, correct", n, sum);
      @(posedge clk); #1;
    end
    $display(bad ? "RESULT: FAIL" : "RESULT: PASS"); $finish;
  end
  initial begin #2_000_000 $display("RESULT: FAIL, no answer"); $finish; end
endmodule
