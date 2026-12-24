// needs: dot_1.sv dot_2.sv dot_3.sv
module tb_dot;
  logic clk = 0, rst_n = 0, in_valid = 0;
  logic [7:0] a = 0, b = 0, c = 0, d = 0;
  logic [2:0] ov;
  logic [16:0] y [0:2];
  logic [16:0] list [0:1999];
  int sent = 0, got [0:2], first [0:2], cyc = 0, t0 = 0, errors = 0;
  always #5 clk = ~clk;
  dot_1 d1 (.clk, .rst_n, .in_valid, .a, .b, .c, .d, .out_valid(ov[0]), .y(y[0]));
  dot_2 d2 (.clk, .rst_n, .in_valid, .a, .b, .c, .d, .out_valid(ov[1]), .y(y[1]));
  dot_3 d3 (.clk, .rst_n, .in_valid, .a, .b, .c, .d, .out_valid(ov[2]), .y(y[2]));

  always @(posedge clk) if (rst_n) begin
    cyc = cyc + 1;
    if (in_valid) begin
      if (sent == 0) t0 = cyc;
      list[sent] = a * b + c * d;  sent = sent + 1;
    end
    for (int i = 0; i < 3; i++) if (ov[i]) begin
      if (got[i] == 0) first[i] = cyc - t0;
      if (y[i] !== list[got[i]]) begin errors++; if (errors <= 5) $display("dot_%0d, result %0d: %0d, expected %0d", i + 1, got[i], y[i], list[got[i]]); end
      got[i] = got[i] + 1;
    end
  end
  initial begin
    for (int i = 0; i < 3; i++) begin got[i] = 0; first[i] = 0; end
    repeat (2) @(negedge clk);  #1 rst_n = 1;
    repeat (1000) begin
      @(negedge clk);  in_valid = 1;  a = $urandom;  b = $urandom;  c = $urandom;  d = $urandom;
    end
    repeat (300) begin @(negedge clk);  in_valid = $urandom;  a = $urandom;  b = $urandom;  c = $urandom;  d = $urandom; end
    @(negedge clk) in_valid = 0;
    repeat (6) @(negedge clk);
    for (int i = 0; i < 3; i++) begin
      $display("dot_%0d: first result after %0d cycles, %0d results", i + 1, first[i], got[i]);
      if (got[i] != sent) errors++;
    end
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
