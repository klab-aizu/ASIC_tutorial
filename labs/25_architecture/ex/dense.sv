// Exercise 3: the second layer with one multiplier. 144 values in, ten scores out.
// needs: ../weight_rom.sv
// budget: 14000 um2, 10 ns, limit 10 ns
module dense (
  input  logic               clk, rst_n,
  input  logic               in_valid,
  output logic               in_ready,
  input  logic        [7:0]  x,
  output logic               out_valid,
  output logic signed [16:0] score
);
  logic [7:0]  n;         // number of the value
  logic [39:0] w;
  logic [79:0] bias;
  weight_rom rom (.n, .w, .bias);

  assign n         = 0;   // TODO
  assign in_ready  = 0;
  assign out_valid = 0;
  assign score     = 0;
endmodule
