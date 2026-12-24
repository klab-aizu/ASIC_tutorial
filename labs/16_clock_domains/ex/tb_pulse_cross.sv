module tb_pulse_cross;
  logic clk_a = 0, clk_b = 0, rst_a_n = 0, rst_b_n = 0, in = 0, out, old = 0;
  int sent = 0, got = 0, errors = 0, long_ones = 0;
  pulse_cross dut (.*);
  always #2 clk_a = ~clk_a;            // 250 MHz
  always #7.3 clk_b = ~clk_b;          // 68 MHz
  always @(negedge clk_b) if (rst_b_n) begin
    if (out === 1'b1) got = got + 1;
    if (out === 1'b1 && old) long_ones = long_ones + 1;
    old = out;
  end
  initial begin
    #33 rst_a_n = 1;  rst_b_n = 1;
    #40;
    repeat (500) begin
      @(negedge clk_a) in = 1;  sent++;
      @(negedge clk_a) in = 0;
      repeat (16 + $urandom_range(20)) @(negedge clk_a);
    end
    #100 $display("%0d pulses sent, %0d cycles with out = 1, %0d of them longer than one cycle", sent, got, long_ones);
    if (got == sent && long_ones == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL");
    $finish;
  end
endmodule
