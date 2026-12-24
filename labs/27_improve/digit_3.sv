// Version 3: the same as version 2, with 4 bits for pixels and values and 5 bits for the kernels
// needs: ../13_fifo/fifo.sv conv_three.sv dense_two.sv kernels_small.sv weight_rom_small.sv ../25_architecture/window3.sv ../25_architecture/kernels.sv ../25_architecture/weight_rom.sv
// needs: ../26_digit_reader/pool4.sv ../26_digit_reader/argmax.sv
// power: tb_digit_3/dut
module digit_3 #(parameter DEPTH = 2) (
  input  logic       clk, rst_n,
  input  logic       in_valid,
  output logic       in_ready,
  input  logic [7:0] pixel,
  output logic       out_valid,
  output logic [3:0] result
);
  localparam SMALL = 1, B = SMALL ? 4 : 8, S = SMALL ? 13 : 17;
  logic         c_valid, c_ready, p_valid, p_ready, q_valid, q_ready, s_valid;
  logic [B-1:0] c_data, p_data, q_data;
  logic signed [S-1:0] s_data;

  conv_three #(.SMALL(SMALL)) conv (.clk, .rst_n, .in_valid, .in_ready, .pixel(pixel[7:4]),
                                    .out_valid(c_valid), .out_ready(c_ready), .out(c_data));
  pool4 #(.B(B))              pool (.clk, .rst_n, .in_valid(c_valid), .in_ready(c_ready), .value(c_data),
                                    .out_valid(p_valid), .out_ready(p_ready), .out(p_data));
  fifo #(.W(B), .DEPTH(DEPTH)) queue (.clk, .rst_n, .in_valid(p_valid), .in_ready(p_ready), .in_data(p_data),
                                    .out_valid(q_valid), .out_ready(q_ready), .out_data(q_data));
  dense_two #(.SMALL(SMALL))  full (.clk, .rst_n, .in_valid(q_valid), .in_ready(q_ready), .x(q_data),
                                    .out_valid(s_valid), .score(s_data));
  argmax #(.B(S))             pick (.clk, .rst_n, .in_valid(s_valid), .score(s_data), .out_valid, .digit(result));
endmodule
