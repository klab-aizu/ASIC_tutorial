// One period of a sine wave, read from a file.
module rom (
  input  logic              clk,
  input  logic        [9:0] addr,
  output logic signed [7:0] data
);
  logic signed [7:0] mem [1024];

  initial $readmemh("sine.mem", mem);

  always_ff @(posedge clk) data <= mem[addr];
endmodule
