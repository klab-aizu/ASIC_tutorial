// needs: ../send_digits.sv
module tb_fast;
  logic clk, rst_n, in_valid, in_ready, out_valid;
  logic [7:0] pixel;
  logic [3:0] result;
  fast dut (.*);
  send_digits #(.LIMIT(1000)) test (.*);
endmodule
