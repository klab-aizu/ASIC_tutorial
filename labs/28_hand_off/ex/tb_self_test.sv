// needs: ../../13_fifo/fifo.sv ../../25_architecture/window3.sv ../../25_architecture/kernels.sv ../../25_architecture/weight_rom.sv ../../26_digit_reader/pool4.sv ../../26_digit_reader/argmax.sv ../../27_improve/kernels_small.sv ../../27_improve/weight_rom_small.sv ../../27_improve/conv_three.sv ../../27_improve/dense_two.sv ../../27_improve/digit_3.sv 
module tb_self_test;
  logic clk = 0, rst_n = 0, start = 0, in_valid, in_ready, out_valid, done, ok;
  logic [7:0] pixel, p;
  logic [3:0] result;
  int errors = 0, sent = 0, cyc = 0;
  self_test #(.EXPECT(16'h5522)) dut (.*);
  digit_3 reader (.*);
  always #5 clk = ~clk;
  always @(posedge clk) if (rst_n) begin
    if (start) begin sent = 0; p = 1; end
    else if (in_valid === 1 && in_ready) begin
      if (pixel !== p) begin errors++; if (errors <= 5) $display("pixel %0d is %0d, expected %0d", sent, pixel, p); end
      p = {p[6:0], p[7] ^ p[5] ^ p[4] ^ p[3]};  sent = sent + 1;
    end
  end
  task run(input string name, input logic good);
    start = 1;  @(negedge clk);  start = 0;  @(negedge clk);  cyc = 0;
    if (done !== 0) begin errors++; $display("%s: done must be 0 after a start", name); end
    while (done !== 1 && cyc < 10000) begin @(negedge clk);  cyc = cyc + 1; end
    if (done !== 1) begin errors++; $display("%s: no answer after %0d cycles", name, cyc); end
    else begin
      $display("%-31s ok = %0d after %0d cycles", name, ok, cyc);
      if (ok !== good) begin errors++; $display("  this is wrong"); end
      if (sent != 784 && cyc < 8000) begin errors++; $display("  %0d pixels were sent, there should be 784", sent); end
    end
    repeat (50) @(negedge clk);
    if (in_valid !== 0) begin errors++; $display("%s: there are still pixels after the end", name); end
  endtask
  initial begin
    repeat (2) @(negedge clk);  rst_n = 1;  repeat (20) @(negedge clk);
    if (in_valid !== 0) begin errors++; $display("pixels come before the start"); end
    run("healthy chip", 1);
    run("the same once more", 1);
    force reader.conv.first1 = 0;  run("the sums never start again", 0);  release reader.conv.first1;
    force reader.pick.better = 0;  run("argmax never sees a better one", 0);  release reader.pick.better;
    force reader.conv.bias = 0;  run("all kernels without a bias", 0);  release reader.conv.bias;
    force reader.full.first = 0;  run("a bug that the test misses", 1);  release reader.full.first;
    force reader.conv.line = 0;  run("a chip that hangs", 0);  release reader.conv.line;
    if (errors == 0) $display("RESULT: PASS"); else $display("RESULT: FAIL, %0d errors", errors);
    $finish;
  end
endmodule
