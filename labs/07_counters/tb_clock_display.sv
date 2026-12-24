// needs: counter.sv
// One "second" has only 5 clock cycles here. Nobody wants to simulate 50 million.
module tb_clock_display;
  logic clk = 0, rst_n = 0;
  logic [5:0] minutes, seconds;
  int errors = 0, t;
  clock_display #(.FAST(5)) dut (.*);
  always #10 clk = ~clk;

  initial begin
    @(negedge clk);  rst_n = 1;
    for (int i = 1; i <= 5 * 3700; i++) begin
      @(negedge clk);
      t = (i / 5) % 3600;
      if (seconds !== t % 60 || minutes !== t / 60) errors++;
      if (i % 5 == 0 && (t < 3 || t == 59 || t == 60 || t == 61 || t == 3599)) $display("after %4d s:  %0d min %0d s", i / 5, minutes, seconds);
    end
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
