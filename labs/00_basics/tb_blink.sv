module tb_blink;
  logic clk, rst_n, lamp;

  blink dut (.clk(clk), .rst_n(rst_n), .lamp(lamp));

  initial clk = 0;
  always #5 clk = ~clk;                      // a new rising edge every 10 ns

  initial begin
    rst_n = 0;
    #12 rst_n = 1;
    repeat (6) begin
      #10 $display("%0.0f ns: lamp = %b", $realtime, lamp);
    end
    $finish;
  end
endmodule
