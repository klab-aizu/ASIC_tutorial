// Version 1: the design of session 26. Nine multipliers in the first layer, one in the second one
// needs: ../25_architecture/window3.sv ../25_architecture/kernels.sv ../25_architecture/weight_rom.sv ../25_architecture/conv_layer.sv
// needs: ../26_digit_reader/pool4.sv ../26_digit_reader/dense.sv ../26_digit_reader/argmax.sv ../26_digit_reader/digit.sv
// power: tb_digit_1/dut
module digit_1 (
  input  logic       clk, rst_n,
  input  logic       in_valid,
  output logic       in_ready,
  input  logic [7:0] pixel,
  output logic       out_valid,
  output logic [3:0] result
);
  digit chip (.*);
endmodule
