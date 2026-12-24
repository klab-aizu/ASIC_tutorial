// needs: fixed.sv
module tb_round_robin;
  logic clk = 0, rst_n = 0;
  logic [3:0] req = 0, grant, grant_f;
  int errors = 0, last = 3, want;
  int f [0:3], r [0:3];
  round_robin rr (.*);
  fixed       fx (.req, .grant(grant_f));
  always #5 clk = ~clk;

  task cycle(input logic [3:0] x);
    req = x;
    #1 want = -1;
    for (int k = 4; k >= 1; k--) if (x[(last + k) % 4]) want = (last + k) % 4;      // the nearest one after the last
    if (grant !== (want < 0 ? 0 : 1 << want)) begin errors++; $display("req = %b after %0d: grant = %b", x, last, grant); end
    if (want >= 0) last = want;
    for (int i = 0; i < 4; i++) begin f[i] += grant_f[i];  r[i] += grant[i]; end
    @(negedge clk);
  endtask
  task clear();
    for (int i = 0; i < 4; i++) begin f[i] = 0;  r[i] = 0; end
  endtask
  task show(input string what);
    $display("%s", what);
    $display("   fixed        %4d %4d %4d %4d", f[0], f[1], f[2], f[3]);
    $display("   round robin  %4d %4d %4d %4d", r[0], r[1], r[2], r[3]);
  endtask
  initial begin
    repeat (2) @(negedge clk);  rst_n = 1;
    clear();  repeat (1000) cycle(4'b1111);                                       show("all four ask all the time, 1000 cycles:");
    clear();  repeat (1000) cycle(4'b1010);                                       show("only 1 and 3 ask:");
    clear();  repeat (1000) cycle($urandom);                                      show("each one asks in half of the cycles:");
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
