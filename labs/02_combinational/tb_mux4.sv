module tb_mux4;
  logic [7:0] a = 8'h11, b = 8'h22, c = 8'h33, d = 8'h44, y;
  logic [1:0] sel;
  mux4 dut (.*);

  initial begin
    for (int i = 0; i < 4; i++) begin
      sel = i;
      #10 $display("sel = %0d   y = %h", sel, y);
    end
    $finish;
  end
endmodule
