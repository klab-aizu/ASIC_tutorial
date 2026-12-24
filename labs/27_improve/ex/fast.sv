// Exercise 3: a digit reader that takes at most 1000 cycles for a picture. This is the wiring of session 26.
// needs: ../dense_two.sv ../conv_three.sv ../kernels_small.sv ../weight_rom_small.sv ../../13_fifo/fifo.sv
// needs: ../../25_architecture/window3.sv ../../25_architecture/kernels.sv ../../25_architecture/weight_rom.sv
// needs: ../../25_architecture/conv_layer.sv
// needs: ../../26_digit_reader/pool4.sv ../../26_digit_reader/dense.sv ../../26_digit_reader/argmax.sv
// budget: 58500 um2, 10 ns, limit 10 ns
module fast (
  input  logic       clk, rst_n,
  input  logic       in_valid,
  output logic       in_ready,
  input  logic [7:0] pixel,
  output logic       out_valid,
  output logic [3:0] result
);
  logic       c_valid, c_ready, p_valid, p_ready, s_valid;
  logic [7:0] c_data, p_data;
  logic signed [16:0] s_data;

  conv_layer conv (.clk, .rst_n, .in_valid, .in_ready, .pixel,
                   .out_valid(c_valid), .out_ready(c_ready), .out(c_data));
  pool4      pool (.clk, .rst_n, .in_valid(c_valid), .in_ready(c_ready), .value(c_data),
                   .out_valid(p_valid), .out_ready(p_ready), .out(p_data));
  dense      full (.clk, .rst_n, .in_valid(p_valid), .in_ready(p_ready), .x(p_data),
                   .out_valid(s_valid), .score(s_data));
  argmax     pick (.clk, .rst_n, .in_valid(s_valid), .score(s_data), .out_valid, .digit(result));
endmodule
