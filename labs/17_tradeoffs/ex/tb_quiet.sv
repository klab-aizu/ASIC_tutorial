// in_valid is 1 in about one of ten cycles. a and b change in every cycle.
module tb_quiet;
  logic clk = 0, rst_n = 0, in_valid = 0, out_valid;
  logic [15:0] a = 0, b = 0;
  logic [31:0] p, w0 = 0, w1 = 0;
  logic [1:0] v = 0;
  int errors = 0;
  quiet dut (.*);
  always #5 clk = ~clk;
  initial begin
    repeat (2) @(negedge clk);  rst_n = 1;
    repeat (3000) begin
      in_valid = $urandom_range(9) == 0;  a = $urandom;  b = $urandom;
      @(negedge clk);
      if (out_valid !== v[0] || (v[0] && p !== w0)) begin errors++; if (errors <= 5) $display("%0.0f ns: out_valid = %b, p = %0d, expected %b and %0d", $realtime, out_valid, p, v[0], w0); end
      v = {1'b0, in_valid};  w0 = a * b;
    end
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
