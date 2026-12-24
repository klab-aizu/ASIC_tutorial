module tb_pipe_stall;
  logic clk = 0, rst_n = 0, in_valid = 0, in_ready, out_valid, out_ready = 0;
  logic [7:0] a = 0, b = 0, c = 0;
  logic [16:0] y, held;
  logic [16:0] list [0:9999];
  int sent = 0, got = 0, errors = 0, mode = 0, full;
  logic went = 0, stuck = 0;
  pipe_stall dut (.*);
  always #5 clk = ~clk;
  always @(posedge clk) if (rst_n) begin
    if (stuck && (out_valid !== 1 || y !== held)) begin errors++; if (errors <= 5) $display("%0.0f ns: the output changed while the receiver wasn't ready", $realtime); end
    if (out_valid && out_ready) begin
      if (y !== list[got]) begin errors++; if (errors <= 5) $display("%0.0f ns: result %0d is %0d, expected %0d", $realtime, got, y, list[got]); end
      got = got + 1;
    end
    stuck = out_valid && !out_ready;  held = y;
    went = in_valid && in_ready;
    if (went) begin list[sent] = (a + b) * c;  sent = sent + 1; end
  end
  always @(negedge clk) if (rst_n) begin
    if (went || !in_valid) begin in_valid = (mode == 0) ? 1 : (mode == 1) ? $urandom : 0;  a = $urandom;  b = $urandom;  c = $urandom; end
    went = 0;
    out_ready = (mode == 1) ? $urandom : 1;
  end
  initial begin
    repeat (2) @(negedge clk);  #1 rst_n = 1;
    repeat (1000) @(posedge clk);
    #1 full = got;  mode = 1;
    repeat (4000) @(posedge clk);
    mode = 2;
    repeat (20) @(posedge clk);
    #1 $display("%0d results in 1000 cycles without pauses", full);
    if (full < 990) begin errors++; $display("too slow"); end
    if (got != sent) begin errors++; $display("%0d went in, %0d came out", sent, got); end
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
