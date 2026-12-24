// needs: fifo.sv
// The camera sends 16 pixels in a row, then it pauses for 16 cycles. The receiver takes one
// pixel in every second cycle. How deep does the FIFO have to be?
module tb_burst;
  logic clk = 0, rst_n = 0;
  always #5 clk = ~clk;
  int t = 0;
  logic send, take;
  assign send = rst_n && (t % 32 < 16);
  assign take = t % 2;
  always @(posedge clk) if (rst_n) t <= t + 1;
  int lost [1:5];
  for (genvar k = 1; k <= 4; k++) begin : d
    logic ready, valid;
    logic [7:0] q;
    fifo #(8, 2**k) f (.clk, .rst_n, .in_valid(send), .in_ready(ready), .in_data(t[7:0]), .out_valid(valid), .out_ready(take), .out_data(q));
    initial lost[k] = 0;
    always @(posedge clk) if (send && !ready) lost[k] = lost[k] + 1;
  end
  initial begin
    repeat (2) @(negedge clk);  rst_n = 1;
    repeat (3200) @(negedge clk);
    for (int k = 1; k <= 4; k++) $display("depth %2d: %4d of 1600 pixels lost", 2**k, lost[k]);
    $finish;
  end
endmodule
