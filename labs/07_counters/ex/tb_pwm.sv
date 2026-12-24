module tb_pwm;
  logic clk = 0, rst_n = 0, out;
  logic [7:0] duty = 0;
  int errors = 0, ones, changes;
  logic old;
  pwm dut (.*);
  always #5 clk = ~clk;

  initial begin
    repeat (3) @(negedge clk);
    for (int n = 0; n < 12; n++) begin
      case (n) 0: duty = 0; 1: duty = 1; 2: duty = 255; 3: duty = 128; default: duty = $urandom; endcase
      rst_n = 0;  #1 rst_n = 1;  ones = 0;  changes = 0;  #1 old = out;
      for (int i = 0; i < 512; i++) begin
        ones += (out === 1);  if (out !== old) changes++;  old = out;
        @(negedge clk);  #2;
      end
      if (n < 4 || ones != 2 * duty) $display("duty %3d: on for %0d of 512 cycles", duty, ones);
      if (ones != 2 * duty || changes > 4) errors++;
    end
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d of 12 settings are wrong", errors);
    $finish;
  end
endmodule
