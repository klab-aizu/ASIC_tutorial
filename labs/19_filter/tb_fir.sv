// needs: fir_direct.sv fir_folded.sv fir_transposed.sv fir_serial.sv
// The four filters get the same samples. +gap=n: at least n cycles from one sample to the next.
module tb_fir;
  logic clk = 0, rst_n = 0;
  always #5 clk = ~clk;
  int gap = 1;
  logic signed [7:0] c0, c1, c2, c3;
  logic [3:0] iv = 0, ir, ov, went = 0;
  logic signed [7:0]  x [0:3], list [0:999];
  logic signed [18:0] y [0:3];
  int sent [0:3], got [0:3], hold [0:3], t0 [0:3], first [0:3], t_end [0:3], errors = 0, cyc = 0;

  fir_direct     fir_direct     (.clk, .rst_n, .in_valid(iv[0]), .in_ready(ir[0]), .x(x[0]), .c0, .c1, .c2, .c3, .out_valid(ov[0]), .y(y[0]));
  fir_folded     fir_folded     (.clk, .rst_n, .in_valid(iv[1]), .in_ready(ir[1]), .x(x[1]), .c0, .c1, .c2, .c3, .out_valid(ov[1]), .y(y[1]));
  fir_transposed fir_transposed (.clk, .rst_n, .in_valid(iv[2]), .in_ready(ir[2]), .x(x[2]), .c0, .c1, .c2, .c3, .out_valid(ov[2]), .y(y[2]));
  fir_serial     fir_serial     (.clk, .rst_n, .in_valid(iv[3]), .in_ready(ir[3]), .x(x[3]), .c0, .c1, .c2, .c3, .out_valid(ov[3]), .y(y[3]));

  function int s(input int n);  s = (n < 0) ? 0 : list[n]; endfunction
  function int want(input int n);
    want = c0*(s(n) + s(n-7)) + c1*(s(n-1) + s(n-6)) + c2*(s(n-2) + s(n-5)) + c3*(s(n-3) + s(n-4));
  endfunction

  always @(posedge clk) if (rst_n) begin
    cyc = cyc + 1;
    for (int i = 0; i < 4; i++) begin
      if (ov[i]) begin
        if (y[i] !== want(got[i])) begin errors++; if (errors <= 5) $display("filter %0d, sample %0d: %0d, expected %0d", i + 1, got[i], y[i], want(got[i])); end
        if (got[i] == 0) first[i] = cyc - t0[i];
        got[i] = got[i] + 1;  t_end[i] = cyc;
      end
      went[i] = iv[i] && ir[i];
      if (went[i]) begin if (sent[i] == 0) t0[i] = cyc;  sent[i] = sent[i] + 1;  hold[i] = gap; end
      if (hold[i] > 0) hold[i] = hold[i] - 1;
    end
  end
  always @(negedge clk) if (rst_n)
    for (int i = 0; i < 4; i++) begin
      if (went[i]) iv[i] = 0;
      if (!iv[i] && hold[i] == 0 && sent[i] < 1000) begin iv[i] = 1;  x[i] = list[sent[i]]; end
    end

  initial begin
    if (!$value$plusargs("gap=%d", gap)) gap = 1;
    c0 = -3;  c1 = 9;  c2 = 40;  c3 = 82;
    for (int i = 0; i < 1000; i++) list[i] = (i < 20) ? (i < 10 ? -128 : 127) : $urandom;
    for (int i = 0; i < 4; i++) begin sent[i] = 0; got[i] = 0; hold[i] = 0; x[i] = 0; end
    repeat (2) @(negedge clk);  #1 rst_n = 1;
    while ((got[0] < 1000 || got[1] < 1000 || got[2] < 1000 || got[3] < 1000) && cyc < 20000) @(negedge clk);
    $display("                first result    1000 samples");
    $display("fir_direct      %3d cycles      %5d cycles", first[0], t_end[0] - t0[0]);
    $display("fir_folded      %3d cycles      %5d cycles", first[1], t_end[1] - t0[1]);
    $display("fir_transposed  %3d cycles      %5d cycles", first[2], t_end[2] - t0[2]);
    $display("fir_serial      %3d cycles      %5d cycles", first[3], t_end[3] - t0[3]);
    if (errors == 0 && cyc < 20000) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
