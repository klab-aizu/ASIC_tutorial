module tb_regfile_bypass;
  logic clk = 0, we = 0;
  logic [2:0] waddr = 0, raddr1 = 0, raddr2 = 0;
  logic [15:0] wdata = 0, rdata1, rdata2, w1, w2;
  int errors = 0;
  logic [15:0] m [0:7];
  regfile_bypass dut (.*);
  always #5 clk = ~clk;
  function logic [15:0] want(input logic [2:0] a);
    if (a == 0) want = 0; else if (we && waddr == a) want = wdata; else want = m[a];
  endfunction
  initial begin
    m[0] = 0;
    @(negedge clk);
    for (int i = 0; i < 3000; i++) begin
      we = (i < 8) ? 1 : $urandom;  waddr = i < 8 ? i : $urandom;  wdata = $urandom;
      raddr1 = i < 8 ? 0 : $urandom;  raddr2 = i < 8 ? i : $urandom;
      #1 w1 = want(raddr1);  w2 = want(raddr2);
      if (rdata1 !== w1) begin errors++; if (errors <= 5) $display("we = %b, waddr = %0d, wdata = %h: register %0d reads %h, expected %h", we, waddr, wdata, raddr1, rdata1, w1); end
      if (rdata2 !== w2) begin errors++; if (errors <= 5) $display("we = %b, waddr = %0d, wdata = %h: register %0d reads %h, expected %h", we, waddr, wdata, raddr2, rdata2, w2); end
      if (we && waddr != 0) m[waddr] = wdata;
      @(negedge clk);
    end
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
