module tb_signs;
  logic signed [7:0] a, b, sra, srl;
  logic [7:0] u;
  logic signed [8:0] good, bad, fixed;
  signs dut (.*);

  task try(int i, int j);
    a = i;  b = j;  u = j;
    #10 $display("a = %4d, b = u = %3d:  good = %4d  bad = %4d  fixed = %4d  sra = %4d  srl = %4d", a, b, good, bad, fixed, sra, srl);
  endtask

  initial begin
    try(20, 5);  try(-20, 5);  try(-128, 100);
    $finish;
  end
endmodule
