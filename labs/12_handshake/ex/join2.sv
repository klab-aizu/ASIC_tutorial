// Exercise 2: two senders, one receiver. out_data = a_data + b_data.
// A transfer happens on all three sides at the same clock edge, or on none of them.
// No registers are needed.
module join2 (
  input  logic       a_valid,
  output logic       a_ready,
  input  logic [7:0] a_data,
  input  logic       b_valid,
  output logic       b_ready,
  input  logic [7:0] b_data,
  output logic       out_valid,
  input  logic       out_ready,
  output logic [8:0] out_data
);
  assign out_data  = a_data + b_data;
  assign out_valid = a_valid;     // TODO: these three lines are wrong
  assign a_ready   = 1;
  assign b_ready   = 1;
endmodule
