module tb_rom;
  logic              clk = 0;
  logic        [9:0] addr = 0;
  logic signed [7:0] data;

  rom dut (.*);
  always #5ns clk = ~clk;
  always @(negedge clk) addr <= addr + 1;

  initial #40us $finish;            // about four periods of the sine wave
endmodule
