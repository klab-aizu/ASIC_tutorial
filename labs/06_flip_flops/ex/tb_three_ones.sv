module tb_three_ones;
  logic clk = 0, rst_n = 0, noisy = 0, clean, want = 0;
  logic [2:0] last = 0;
  int errors = 0, level = 0;
  three_ones dut (.*);
  always #5 clk = ~clk;

  initial begin
    repeat (2) @(negedge clk);  rst_n = 1;
    for (int i = 0; i < 2000; i++) begin
      @(negedge clk);
      last = {last[1:0], noisy};             // the sample taken by the last edge
      if (last == 3'b111) want = 1;
      if (last == 3'b000) want = 0;
      if (clean !== want) begin
        errors++;
        if (errors <= 5) $display("cycle %0d: the last samples are %b, clean = %b, expected %b", i, last, clean, want);
      end
      if ($urandom_range(19) == 0) level = 1 - level;
      noisy = ($urandom_range(4) == 0) ? ~level[0] : level[0];
    end
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
