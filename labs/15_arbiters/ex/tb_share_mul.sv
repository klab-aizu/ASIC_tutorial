module tb_share_mul;
  logic clk = 0, rst_n = 0;
  logic [1:0] valid = 0, ready, p_valid, got, exp_valid = 0;
  logic [7:0] a0 = 0, b0 = 0, a1 = 0, b1 = 0;
  logic [15:0] p, exp_p = 0;
  int errors = 0, n0, n1;
  share_mul dut (.*);
  always #5 clk = ~clk;
  task cycle(input logic [1:0] ask);
    // a client that is waiting keeps its request and its numbers
    if (!valid[0]) begin valid[0] = ask[0];  a0 = $urandom;  b0 = $urandom; end
    if (!valid[1]) begin valid[1] = ask[1];  a1 = $urandom;  b1 = $urandom; end
    #1;
    got = valid & ready;
    if (got === 2'b11) begin errors++; if (errors <= 5) $display("%0.0f ns: both were accepted, but there is only one multiplier", $realtime); end
    if (valid != 0 && got === 0) begin errors++; if (errors <= 5) $display("%0.0f ns: valid = %b, and nobody was accepted", $realtime, valid); end
    if (p_valid !== exp_valid || (exp_valid != 0 && p !== exp_p)) begin errors++; if (errors <= 5) $display("%0.0f ns: p_valid = %b, p = %0d, expected %b and %0d", $realtime, p_valid, p, exp_valid, exp_p); end
    exp_valid = got;  exp_p = got[0] ? a0 * b0 : a1 * b1;
    n0 += got[0];  n1 += got[1];
    @(negedge clk);
    valid = valid & ~got;
  endtask
  initial begin
    repeat (2) @(negedge clk);  rst_n = 1;
    n0 = 0;  n1 = 0;
    repeat (1000) cycle(2'b11);
    $display("both ask all the time: client 0 got %0d, client 1 got %0d", n0, n1);
    if (n0 < 499 || n1 < 499) begin errors++; $display("this is not fair"); end
    repeat (3000) cycle($urandom);
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
