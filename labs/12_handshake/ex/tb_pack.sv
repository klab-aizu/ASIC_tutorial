module tb_pack;
  logic clk = 0, rst_n = 0, in_valid = 0, in_ready, out_valid, out_ready = 0;
  logic [7:0] in_data = 0;
  logic [31:0] out_data, word, held;
  int errors = 0, sent = 0, words = 0, mode = 0, last_words;
  logic took = 0, stuck = 0;
  pack dut (.*);
  always #5 clk = ~clk;
  // byte number n is a mix of n, so that every byte is different from its neighbours
  function logic [7:0] byte_no(input int n);  byte_no = n * 37 + (n >> 8); endfunction

  always @(posedge clk) if (rst_n) begin
    if (stuck && (out_valid !== 1 || out_data !== held)) begin errors++; if (errors <= 5) $display("%0.0f ns: the output changed while the receiver wasn't ready", $realtime); end
    if (out_valid && out_ready) begin
      word = {byte_no(4*words + 3), byte_no(4*words + 2), byte_no(4*words + 1), byte_no(4*words)};
      if (out_data !== word) begin errors++; if (errors <= 5) $display("%0.0f ns: word %0d is %h, expected %h", $realtime, words, out_data, word); end
      words = words + 1;
    end
    stuck = out_valid && !out_ready;  held = out_data;
    took = in_valid && in_ready;  if (took) sent = sent + 1;
  end
  always @(negedge clk) if (rst_n) begin
    if (took || !in_valid) in_valid = (mode == 0) ? 1 : $urandom;
    took = 0;
    in_data = in_valid ? byte_no(sent) : $urandom;
    out_ready = (mode == 0) ? 1 : $urandom;
  end
  initial begin
    repeat (2) @(negedge clk);  #1 rst_n = 1;
    repeat (403) @(posedge clk);
    #1 if (words < 99) begin errors++; $display("full speed: only %0d words in 400 cycles, expected 99 or more", words); end
    mode = 1;  last_words = words;
    repeat (4000) @(posedge clk);
    #1 if (words - last_words < 200) begin errors++; $display("random stops: only %0d words", words - last_words); end
    $display("%0d words", words);
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
