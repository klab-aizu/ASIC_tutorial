// Solution for docs/01_rtl_simulation/06_write_a_testbench.md: a self-checking test for uart_tx
`timescale 1ns/1ps
module tb_uart_tx;
  localparam CPB = 10;                    // clock cycles per bit, small to keep the test short
  reg        clk = 0, rst_n = 0, tx_start = 0;
  reg  [7:0] tx_data = 0;
  wire       txd, tx_busy;
  integer    errors = 0, i;

  uart_tx #(.CLKS_PER_BIT(CPB)) dut (.clk(clk), .rst_n(rst_n), .tx_start(tx_start),
                                     .tx_data(tx_data), .txd(txd), .tx_busy(tx_busy));
  always #10 clk = ~clk;

  // Wait n clock cycles, then step past the edge so that all registers have settled
  task cycles(input integer n); begin repeat (n) @(posedge clk); #1; end endtask

  task check(input value, input expected, input integer bit_no);
    if (value !== expected) begin
      errors = errors + 1;
      $display("[%0t] ERROR byte %h bit %0d: got %b, expected %b", $time, tx_data, bit_no, value, expected);
    end
  endtask

  task send_and_check(input [7:0] c); integer n; begin
    tx_data = c; tx_start = 1; cycles(1); tx_start = 0;
    cycles(CPB/2);                        // the middle of the start bit
    check(txd, 1'b0, -1);
    for (n = 0; n < 8; n = n + 1) begin cycles(CPB); check(txd, c[n], n); end
    cycles(CPB); check(txd, 1'b1, 8);     // stop bit
    check(tx_busy, 1'b1, 8);
    cycles(CPB); check(tx_busy, 1'b0, 9); // ready for the next byte
  end endtask

  initial begin
    cycles(3); rst_n = 1; cycles(2);
    check(txd, 1'b1, -2);                 // the line rests at 1
    send_and_check(8'h55);
    send_and_check(8'h00);
    send_and_check(8'hFF);
    for (i = 0; i < 20; i = i + 1) send_and_check($random);
    if (errors == 0) $display("RESULT: PASS");
    else             $display("RESULT: FAIL (%0d errors)", errors);
    $finish;
  end
endmodule
