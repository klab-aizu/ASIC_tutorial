// Sends 20 packets with random pauses on both sides. Checks the data, the order, "last", and the rules of the handshake.
module tb_bright;
  parameter BAD = 0;                          // 1 = test bright_bad
  localparam LANES = 4;
  logic clk = 0, rst_n = 0;
  logic [7:0] gain = 24;
  logic signed [8:0] offset = -30;
  logic in_valid = 0, in_ready, in_last = 0, out_valid, out_ready = 0, out_last;
  logic [31:0] in_data = 0, out_data;
  logic [32:0] want [$], first;
  int errors = 0, words = 0;

  if (BAD) begin bright_bad #(.LANES(LANES)) dut (.*); end
  else     begin bright     #(.LANES(LANES)) dut (.*); end
  always #5ns clk = ~clk;

  function logic [31:0] model(input logic [31:0] d);
    for (int i = 0; i < LANES; i++) begin
      automatic int v = d[8*i +: 8] * gain / 16;
      v = v + int'(offset);
      model[8*i +: 8] = v < 0 ? 0 : v > 255 ? 255 : v;
    end
  endfunction

  // the receiver
  logic waited = 0; logic [32:0] old;
  always @(negedge clk) out_ready = ($urandom_range(3) != 0);
  always @(posedge clk) if (rst_n) begin
    if (waited && (!out_valid || {out_last, out_data} !== old)) begin
      errors++; if (errors <= 3) $display("%t: valid or the data changed before ready came", $realtime);
    end
    waited = out_valid && !out_ready;
    old = {out_last, out_data};
    if (out_valid && out_ready) begin
      words++;
      if (want.size() == 0) begin errors++; if (errors <= 3) $display("%t: a word came that nobody has sent", $realtime); end
      else begin
        first = want.pop_front();
        if ({out_last, out_data} !== first) begin errors++; if (errors <= 3) $display("%t: got %h, but it should be %h", $realtime, {out_last, out_data}, first); end
      end
    end
  end

  // the sender
  initial begin
    repeat (3) @(negedge clk);
    rst_n = 1;
    for (int p = 0; p < 20; p++)
      for (int i = 0; i < 49; i++) begin
        while ($urandom_range(3) == 0) @(negedge clk);
        in_valid = 1; in_data = $urandom; in_last = (i == 48);
        do @(posedge clk); while (!in_ready);
        want.push_back({in_last, model(in_data)});
        @(negedge clk) in_valid = 0;
      end
    repeat (50) @(negedge clk);
    if (words != 20 * 49) errors++;
    $display("%0d words sent, %0d words received", 20 * 49, words);
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
