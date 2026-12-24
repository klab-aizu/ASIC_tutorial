// needs: reset_sync.sv ../13_fifo/fifo.sv ../25_architecture/window3.sv ../25_architecture/kernels.sv ../25_architecture/weight_rom.sv ../26_digit_reader/pool4.sv ../26_digit_reader/argmax.sv ../27_improve/kernels_small.sv ../27_improve/weight_rom_small.sv ../27_improve/conv_three.sv ../27_improve/dense_two.sv ../27_improve/digit_3.sv 
// The chip that we hand over: version 3 of the digit reader, with a clean reset
module reader (
  input  logic       clk, rst_n,         // rst_n may change at any time
  input  logic       in_valid,
  output logic       in_ready,
  input  logic [7:0] pixel,
  output logic       out_valid,
  output logic [3:0] result
);
  logic rst_sync_n;
  reset_sync sync (.clk, .rst_n_in(rst_n), .rst_n(rst_sync_n));
  digit_3    core (.clk, .rst_n(rst_sync_n), .in_valid, .in_ready, .pixel, .out_valid, .result);
endmodule
