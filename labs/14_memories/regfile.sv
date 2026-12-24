// A small memory made of flip-flops: one write port, two read ports. Reading takes no clock edge.
module regfile #(parameter W = 16, N = 16) (
  input  logic                 clk,
  input  logic                 we,
  input  logic [$clog2(N)-1:0] waddr,
  input  logic [W-1:0]         wdata,
  input  logic [$clog2(N)-1:0] raddr1, raddr2,
  output logic [W-1:0]         rdata1, rdata2
);
  logic [W-1:0] mem [0:N-1];

  always_ff @(posedge clk)
    if (we) mem[waddr] <= wdata;

  assign rdata1 = mem[raddr1];
  assign rdata2 = mem[raddr2];
endmodule
