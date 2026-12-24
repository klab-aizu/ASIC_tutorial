module tb_dense_skip;
  localparam PICS = 30, PAUSE = 25, LIMIT = 960;           // from picture PAUSE on, the values come with pauses
  logic clk = 0, rst_n = 0, in_valid = 0, in_ready, out_valid, went = 0;
  logic [7:0] x = 0;
  logic signed [16:0] score;
  int v [0:144*PICS-1], want [0:10*PICS-1], sent = 0, got = 0, errors = 0, cyc = 0, full = 0, file, r, a;
  dense_skip dut (.*);
  always #5 clk = ~clk;
  function int number();  r = $fscanf(file, "%d", a);  number = a; endfunction
  always @(posedge clk) if (rst_n) begin
    cyc = cyc + 1;
    if (out_valid === 1) begin
      if (got < 10*PICS && score !== want[got]) begin errors++; if (errors <= 5) $display("picture %0d, digit %0d: score %0d, expected %0d", got / 10, got % 10, score, want[got]); end
      got = got + 1;  if (got == 10*PAUSE) full = cyc;
    end
    went = in_valid && in_ready === 1;  if (went) sent = sent + 1;
  end
  always @(negedge clk) if (rst_n) begin
    if (went) in_valid = 0;
    if (!in_valid) in_valid = (sent < 144*PICS) && (sent < 144*PAUSE || $urandom_range(12) == 0);
    x = in_valid ? v[sent] : $urandom;
  end
  initial begin
    file = $fopen("vectors.txt", "r");
    for (int p = 0; p < PICS; p++) begin
      for (int i = 0; i < 144; i++) v[144*p+i] = number();
      for (int i = 0; i < 10; i++)  want[10*p+i] = number();
    end
    repeat (2) @(negedge clk);  #1 rst_n = 1;
    while (got < 10*PICS && cyc < 3000*PICS) @(negedge clk);
    repeat (30) @(negedge clk);
    if (got != 10*PICS) begin errors++; $display("%0d scores came, there should be %0d", got, 10*PICS); end
    $display("%0d pictures in %0d cycles, that's %0d for each", PAUSE, full, full / PAUSE);
    if (full > LIMIT*PAUSE + 20) begin errors++; $display("too slow: at most %0d cycles per picture are allowed", LIMIT); end
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
