// Practice file for docs/01_rtl_simulation/02_how_simulation_works.md
// Two shift registers with three stages. The only difference is = and <=.
`timescale 1ns/1ps
module race;
  reg clk = 0, d = 0;
  reg a1 = 0, a2 = 0, a3 = 0;
  reg b1 = 0, b2 = 0, b3 = 0;
  always #5 clk = ~clk;

  always @(posedge clk) begin a1 = d;  a2 = a1;  a3 = a2;  end    // blocking
  always @(posedge clk) begin b1 <= d; b2 <= b1; b3 <= b2; end    // nonblocking

  initial begin
    $display("time  d | a1 a2 a3 | b1 b2 b3");
    $monitor("%4.0f  %b |  %b  %b  %b |  %b  %b  %b", $realtime, d, a1, a2, a3, b1, b2, b3);
    #12 d = 1;
    #40 $finish;
  end
endmodule
