// Read a number from a memory and add it to a sum. With REG = 1 there is a register behind the memory.
module ram_add #(
  parameter REG = 0
) (
  input  logic        clk, we,
  input  logic [9:0]  waddr, raddr,
  input  logic [31:0] wdata,
  output logic [31:0] sum
);
  (* ram_style = "block" *) logic [31:0] mem [1024];
  logic [31:0] rdata, rdata2;

  always_ff @(posedge clk) begin
    if (we) mem[waddr] <= wdata;
    rdata  <= mem[raddr];
    rdata2 <= rdata;
    sum    <= sum + (REG ? rdata2 : rdata);
  end
endmodule
