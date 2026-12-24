// Nobody wants to simulate 50 million cycles. Here the LED changes every 5 cycles.
module tb_blink;
  localparam HALF = 5;
  logic clk = 0, rst_n = 0, led;
  int errors = 0;

  blink #(.HALF(HALF)) dut (.*);
  always #5 clk = ~clk;                       // 10 ns, which is 100 MHz

  initial begin
    repeat (3) @(negedge clk);
    if (led !== 0) errors++;
    rst_n = 1;
    for (int i = 1; i <= 40; i++) begin
      @(negedge clk);
      if (led !== ((i / HALF) % 2 == 1)) begin
        errors++;
        $display("cycle %0d: led = %b is wrong", i, led);
      end
    end
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
