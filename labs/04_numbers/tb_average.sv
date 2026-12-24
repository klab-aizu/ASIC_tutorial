module tb_average;
  logic [7:0] a, b, y1, y2, y3, y4;
  average dut (.*);

  task try(int i, int j);
    a = i;  b = j;
    #10 $display("%3d and %3d: y1 = %3d   y2 = %3d   y3 = %3d   y4 = %3d   expected %3d", a, b, y1, y2, y3, y4, (i + j) / 2);
  endtask

  initial begin
    try(10, 20);  try(100, 150);  try(200, 100);  try(255, 255);
    $finish;
  end
endmodule
