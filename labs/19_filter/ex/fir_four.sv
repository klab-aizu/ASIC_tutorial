// Exercise 2: the filter of this session with one multiplier and four cycles for each sample.
// y[n] = c0*(x[n] + x[n-7]) + c1*(x[n-1] + x[n-6]) + c2*(x[n-2] + x[n-5]) + c3*(x[n-3] + x[n-4])
// in_ready and out_valid work as in fir_serial.sv.
// budget: 7000 um2, 10 ns, limit 10 ns
module fir_four (
  input  logic               clk, rst_n,
  input  logic               in_valid,
  output logic               in_ready,
  input  logic signed [7:0]  x,
  input  logic signed [7:0]  c0, c1, c2, c3,
  output logic               out_valid,
  output logic signed [18:0] y
);
  assign in_ready  = 0;   // TODO
  assign out_valid = 0;
  assign y         = 0;
endmodule
