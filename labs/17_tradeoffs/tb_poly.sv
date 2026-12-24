// needs: poly_fast.sv poly_shared.sv
// Both designs get the same 1000 numbers. +gap=n: at least n cycles from one number to the next.
module tb_poly;
  logic clk = 0, rst_n = 0;
  always #5 clk = ~clk;
  logic [7:0] list [0:3999];
  int gap = 1, errors = 0, cyc = 0;
  logic [1:0] iv = 0, ir, ov;
  logic [23:0] y [0:1];
  logic [7:0] x [0:1], a [0:1], b [0:1], c [0:1];
  int sent [0:1], got [0:1], wait_for [0:1], t0 [0:1], lat [0:1], t_end [0:1];
  logic [1:0] went = 0;

  poly_fast   fast   (.clk, .rst_n, .in_valid(iv[0]), .in_ready(ir[0]), .x(x[0]), .a(a[0]), .b(b[0]), .c(c[0]), .out_valid(ov[0]), .y(y[0]));
  poly_shared shared (.clk, .rst_n, .in_valid(iv[1]), .in_ready(ir[1]), .x(x[1]), .a(a[1]), .b(b[1]), .c(c[1]), .out_valid(ov[1]), .y(y[1]));

  function int want(input int k);
    want = list[4*k+1] * list[4*k] * list[4*k] + list[4*k+2] * list[4*k] + list[4*k+3];
  endfunction

  always @(posedge clk) if (rst_n) begin
    cyc = cyc + 1;
    for (int i = 0; i < 2; i++) begin
      if (ov[i]) begin
        if (y[i] !== want(got[i])) begin errors = errors + 1; if (errors < 6) $display("design %0d, number %0d: y = %0d, expected %0d", i, got[i], y[i], want(got[i])); end
        if (got[i] == 0) lat[i] = cyc - t0[i];
        got[i] = got[i] + 1;  t_end[i] = cyc;
      end
      went[i] = iv[i] && ir[i];
      if (went[i]) begin if (sent[i] == 0) t0[i] = cyc;  sent[i] = sent[i] + 1;  wait_for[i] = gap; end
      if (wait_for[i] > 0) wait_for[i] = wait_for[i] - 1;
    end
  end
  always @(negedge clk) if (rst_n)
    for (int i = 0; i < 2; i++) begin
      if (went[i]) iv[i] = 0;
      if (!iv[i] && wait_for[i] == 0 && sent[i] < 1000) begin
        iv[i] = 1;  x[i] = list[4*sent[i]];  a[i] = list[4*sent[i]+1];  b[i] = list[4*sent[i]+2];  c[i] = list[4*sent[i]+3];
      end
    end
  initial begin
    for (int i = 0; i < 4000; i++) list[i] = $urandom;
    for (int i = 0; i < 2; i++) begin sent[i] = 0; got[i] = 0; wait_for[i] = 0; x[i] = 0; a[i] = 0; b[i] = 0; c[i] = 0; end
    if (!$value$plusargs("gap=%d", gap)) gap = 1;
    repeat (2) @(negedge clk);  #1 rst_n = 1;
    while ((got[0] < 1000 || got[1] < 1000) && cyc < 50000) @(negedge clk);
    $display("poly_fast:   first result after %0d cycles, 1000 results in %0d cycles", lat[0], t_end[0] - t0[0]);
    $display("poly_shared: first result after %0d cycles, 1000 results in %0d cycles", lat[1], t_end[1] - t0[1]);
    if (errors == 0 && got[0] == 1000 && got[1] == 1000) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
