// A memory with one read port and one write port. Both can work in the same cycle.
// If they use the same address, the read port gives the old value.
module ram2 #(parameter W = 8, N = 64) (
  input  logic                 clk,
  input  logic                 we,
  input  logic [$clog2(N)-1:0] waddr,
  input  logic [W-1:0]         wdata,
  input  logic                 re,
  input  logic [$clog2(N)-1:0] raddr,
  output logic [W-1:0]         rdata      // one clock edge after raddr
);
  logic [W-1:0] mem [0:N-1];
  always_ff @(posedge clk) begin
    if (we) mem[waddr] <= wdata;
    if (re) rdata      <= mem[raddr];
  end
endmodule
