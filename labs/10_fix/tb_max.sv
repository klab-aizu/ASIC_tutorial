// Compares the three versions with a simple search. They only differ in the number of cycles.
module tb_max;
  logic clk = 0;
  logic [15:0] x [16], b0, b1, b2;
  logic [3:0]  p0, p1, p2;
  logic [19:0] want [6];              // want[k]: the right answer for the numbers from k cycles ago
  int errors = 0;

  find_max u_loop (.clk, .x, .best(b0), .place(p0));
  max_tree u_tree (.clk, .x, .best(b1), .place(p1));
  max_pipe u_pipe (.clk, .x, .best(b2), .place(p2));
  always #5ns clk = ~clk;

  initial begin
    for (int n = 0; n < 5000; n++) begin
      foreach (x[i]) x[i] = (n % 2) ? $urandom : $urandom_range(3);     // often two equal numbers
      for (int k = 5; k > 0; k--) want[k] = want[k-1];
      want[0] = {x[0], 4'd0};
      for (int i = 1; i < 16; i++) if (x[i] > want[0][19:4]) want[0] = {x[i], 4'(i)};
      @(negedge clk);
      if (n > 6) begin
        if ({b0, p0} !== want[1]) errors++;
        if ({b1, p1} !== want[1]) errors++;
        if ({b2, p2} !== want[4]) errors++;
      end
    end
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
