module tb_register;
  logic clk = 0, rst_n = 1, en = 0;
  logic [7:0] d = 0, q;
  register dut (.*);
  always #5 clk = ~clk;

  initial begin
    $display("time   rst_n en   d |   q");
    $monitor("%3.0f ns   %b   %b  %3d | %3d", $realtime, rst_n, en, d, q);
    #2  rst_n = 0;
    #10 rst_n = 1;  d = 11;
    #10 en = 1;
    #10 d = 22;
    #10 en = 0;  d = 33;
    #16 rst_n = 0;
    #10 $finish;
  end
endmodule
