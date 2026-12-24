// needs: send_digits.sv
module tb_digit_2;
  logic clk, rst_n, in_valid, in_ready, out_valid;
  logic [7:0] pixel;
  logic [3:0] result;
  digit_2 dut (.*);
  send_digits #(.SMALL(0)) test (.*);
endmodule
