module tb_rr_hold;
  logic clk = 0, rst_n = 0, last = 0;
  logic [3:0] req = 0, grant;
  int errors = 0, owner = -1, prev = 3, want;
  rr_hold dut (.*);
  always #5 clk = ~clk;
  initial begin
    repeat (2) @(negedge clk);  rst_n = 1;
    for (int i = 0; i < 5000; i++) begin
      req = (i < 40) ? 4'b1111 : $urandom;  last = $urandom_range(3) == 0;
      #1 want = owner;
      if (owner < 0) for (int k = 4; k >= 1; k--) if (req[(prev + k) % 4]) want = (prev + k) % 4;
      if (grant !== (want < 0 ? 0 : 1 << want)) begin
        errors++;
        if (errors <= 5) $display("%0.0f ns: req = %b, last = %b, last winner %0d, %s: grant = %b, expected %b", $realtime, req, last, prev, owner < 0 ? "free" : "taken", grant, (want < 0 ? 4'b0 : 4'(1 << want)));
      end
      if (want >= 0) begin prev = want;  owner = last ? -1 : want; end
      @(negedge clk);
    end
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
