// needs: moving_avg.sv
// Samples and expected results come from a file that gen_moving_avg_file.py writes.
module tb_moving_avg_file;
  logic clk = 0, rst_n = 0, in_valid = 0, out_valid;
  logic [7:0] in = 0, out, want;
  int file, errors = 0, tests = 0;
  moving_avg dut (.*);
  always #5 clk = ~clk;

  initial begin
    file = $fopen("vectors.txt", "r");
    if (file == 0) begin $display("RESULT: FAIL, there is no vectors.txt"); $finish; end
    repeat (2) @(negedge clk);  rst_n = 1;  in_valid = 1;
    while ($fscanf(file, "%h %h", in, want) == 2) begin
      @(negedge clk);  tests++;
      if (out !== want) begin errors++; if (errors <= 5) $display("line %0d: %h, expected %h", tests, out, want); end
    end
    $display("%0d lines, %0d errors", tests, errors);
    if (errors == 0 && tests == 1000) $display("RESULT: PASS"); else $display("RESULT: FAIL");
    $finish;
  end
endmodule
