module tb_blend;
  logic clk = 0, rst_n = 0, in_valid = 0, out_valid;
  logic [7:0] a = 0, b = 0, alpha = 0, y;
  logic [7:0] list [0:4999];
  int sent = 0, got = 0, errors = 0;
  blend dut (.*);
  always #5 clk = ~clk;
  always @(posedge clk) if (rst_n) begin
    if (out_valid === 1) begin
      if (got > sent || y !== list[got]) begin errors++; if (errors <= 5) $display("%0.0f ns: pixel %0d is %0d, expected %0d", $realtime, got, y, list[got]); end
      got = got + 1;
    end
    if (in_valid) begin list[sent] = (a * alpha + b * (255 - alpha) + 128) / 256;  sent = sent + 1; end
  end
  initial begin
    repeat (2) @(negedge clk);  #1 rst_n = 1;
    for (int i = 0; i < 4000; i++) begin
      @(negedge clk);  in_valid = (i < 1000) ? 1 : $urandom;  a = $urandom;  b = $urandom;
      alpha = (i % 16 == 0) ? 0 : (i % 16 == 1) ? 255 : $urandom;
    end
    @(negedge clk) in_valid = 0;
    repeat (20) @(negedge clk);
    if (got != sent) begin errors++; $display("%0d pixels went in, %0d came out", sent, got); end
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
