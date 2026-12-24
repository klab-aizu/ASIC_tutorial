module tb_uart_tx;
  localparam CLKS = 8;
  logic clk = 0, rst_n = 0, start = 0, tx, busy;
  logic [7:0] data = 0;
  logic [9:0] frame;
  int errors = 0;
  uart_tx #(.CLKS(CLKS)) dut (.*);
  always #5 clk = ~clk;

  task expect_line(input logic want_tx, input logic want_busy, input string where);
    if (tx !== want_tx || busy !== want_busy) begin
      errors++;
      if (errors <= 5) $display("%0.0f ns, %s: tx = %b, busy = %b, expected %b and %b", $realtime, where, tx, busy, want_tx, want_busy);
    end
  endtask

  initial begin
    repeat (2) @(negedge clk);  rst_n = 1;
    @(negedge clk);  expect_line(1, 0, "after the reset");
    for (int n = 0; n < 50; n++) begin
      data = (n == 0) ? 8'h55 : $urandom;  start = 1;  frame = {1'b1, data, 1'b0};
      for (int i = 0; i < 10; i++)
        for (int k = 0; k < CLKS; k++) begin
          @(negedge clk);
          if (i == 0) expect_line(frame[i], 1, "start bit");
          else if (i == 9) expect_line(frame[i], 1, "stop bit");
          else expect_line(frame[i], 1, "data bit");
          start = $urandom_range(3) == 0;  data = $urandom;      // must be ignored now
          if (i == 9 && k == CLKS - 1) start = 0;
        end
      repeat ($urandom_range(1) * $urandom_range(20)) begin @(negedge clk); expect_line(1, 0, "pause"); end
      @(negedge clk);  expect_line(1, 0, "pause");
    end
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
