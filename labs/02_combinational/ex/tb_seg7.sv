module tb_seg7;
  logic [3:0] digit;
  logic blank;
  logic [6:0] seg, want;
  int errors = 0;
  // 16 bits for each segment, a on the right: bit n is 1 if the segment is on for digit n
  localparam logic [111:0] ON = {16'hEF7C, 16'hDF71, 16'hFD45, 16'h7B6D, 16'h2FFB, 16'h279F, 16'hD7ED};
  seg7 dut (.*);

  initial begin
    for (int b = 0; b < 2; b++)
      for (int i = 0; i < 16; i++) begin
        digit = i;  blank = b;
        for (int s = 0; s < 7; s++) want[s] = ON[16*s + i] & ~blank;
        #10;
        if (b == 0) begin
          $display("digit %h    %s", digit, seg[0] ? " _ " : "   ");
          $display("           %s%s%s", seg[5] ? "|" : " ", seg[6] ? "_" : " ", seg[1] ? "|" : " ");
          $display("           %s%s%s", seg[4] ? "|" : " ", seg[3] ? "_" : " ", seg[2] ? "|" : " ");
        end
        if (seg !== want) begin
          errors++;
          $display("wrong: digit %h, blank %b gives %b, expected %b", digit, blank, seg, want);
        end
      end
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d of 32 cases are wrong", errors);
    $finish;
  end
endmodule
