module tb_walk;
  localparam STEP = 4;
  logic clk = 0, rst_n = 0;
  logic [3:0] led, want;
  int errors = 0;
  int place [6] = '{0, 1, 2, 3, 2, 1};

  walk #(.STEP(STEP)) dut (.*);
  always #5 clk = ~clk;

  initial begin
    repeat (3) @(negedge clk);
    if (led !== 4'b0001) begin errors++; $display("during the reset: led = %b, expected 0001", led); end
    rst_n = 1;
    for (int i = 1; i <= 60; i++) begin
      @(negedge clk);
      want = 4'b0001 << place[(i / STEP) % 6];
      if (led !== want) begin
        errors++;
        if (errors < 10) $display("cycle %0d: led = %b, expected %b", i, led, want);
      end
    end
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
