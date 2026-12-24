// Exercise 2: y = W * x with a 4x8 matrix W and one multiplier.
// x[0] to x[7] come one after the other and stay until in_ready is 1.
// W is in a memory outside: w_data belongs to the address of the cycle before.
// budget: 6500 um2, 10 ns, limit 10 ns
module matvec (
  input  logic               clk, rst_n,
  input  logic               in_valid,
  output logic               in_ready,
  input  logic signed [7:0]  x,
  output logic        [4:0]  w_addr,              // {column, row}: column 0 to 7, row 0 to 3
  input  logic signed [7:0]  w_data,
  output logic               out_valid,
  output logic signed [18:0] y0, y1, y2, y3       // all four together
);
  assign in_ready  = 0;   // TODO
  assign w_addr    = 0;
  assign out_valid = 0;
  assign y0 = 0;
  assign y1 = 0;
  assign y2 = 0;
  assign y3 = 0;
endmodule
