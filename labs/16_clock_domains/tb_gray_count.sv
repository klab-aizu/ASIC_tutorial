// A counter in one clock domain, read in another one. The wires have different lengths,
// so the bits arrive between 0.1 and 0.8 ns after the clock edge.
module tb_gray_count;
  logic clk_a = 0, clk_b = 0, rst_n = 0;
  logic [3:0] bin, gray, bin_w, gray_w, bin_b, gray_b, old_b, old_g, from_gray;
  int jumps_bin = 0, jumps_gray = 0, n = 0;
  always #5 clk_a = ~clk_a;
  always #3.7 clk_b = ~clk_b;
  gray_count dut (.clk(clk_a), .rst_n, .en(1'b1), .bin, .gray);
  assign #0.1 bin_w[0] = bin[0];   assign #0.1 gray_w[0] = gray[0];
  assign #0.5 bin_w[1] = bin[1];   assign #0.5 gray_w[1] = gray[1];
  assign #0.3 bin_w[2] = bin[2];   assign #0.3 gray_w[2] = gray[2];
  assign #0.8 bin_w[3] = bin[3];   assign #0.8 gray_w[3] = gray[3];

  assign from_gray = {gray_b[3], ^gray_b[3:2], ^gray_b[3:1], ^gray_b[3:0]};
  logic [3:0] step;
  initial begin
    for (int i = 0; i < 9; i++) begin
      $display("%2d   binary %b   Gray %b", i, i[3:0], i[3:0] ^ (i[3:0] >> 1));
    end
    #12 rst_n = 1;
    #100 old_b = bin_w;
    repeat (20000) begin
      @(posedge clk_b);
      bin_b = bin_w;  gray_b = gray_w;  #0.01;
      if (n > 0) begin
        step = bin_b - old_b;      // clk_b is faster, so the counter moved by 0 or 1
        if (step > 1) begin
          jumps_bin++;
          if (jumps_bin <= 3) $display("%0.1f ns: binary counter read as %0d, then %0d", $realtime, old_b, bin_b);
        end
        step = from_gray - old_g;
        if (step > 1) jumps_gray++;
      end
      old_b = bin_b;  old_g = from_gray;  n++;
    end
    $display("20000 samples: %0d wrong jumps in binary, %0d in Gray code", jumps_bin, jumps_gray);
    if (jumps_gray == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL");
    $finish;
  end
endmodule
