// needs: ram.sv
// Adds all N numbers in a memory. The write port fills the memory before.
module sum_ram #(parameter N = 16) (
  input  logic                   clk, rst_n,
  input  logic                   we,
  input  logic [$clog2(N)-1:0]   waddr,
  input  logic [7:0]             wdata,
  input  logic                   start,
  output logic                   done,
  output logic [$clog2(N)+7:0]   sum
);
  logic [$clog2(N)-1:0] raddr;
  logic                 reading;          // an address goes to the memory in this cycle
  logic                 valid, last;      // the same facts one cycle later: rdata is good
  logic [7:0]           rdata;

  ram #(8, N) mem (.clk, .en(we || reading), .we(we), .addr(we ? waddr : raddr), .wdata, .rdata);

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      reading <= 0;
      raddr   <= 0;
      valid   <= 0;
      last    <= 0;
      done    <= 0;
    end else begin
      if (start) begin
        reading <= 1;
        raddr   <= 0;
      end else if (reading) begin
        raddr <= raddr + 1;
        if (raddr == N - 1) reading <= 0;
      end
      valid <= reading;                    // the delay of the memory, copied for the control bits
      last  <= reading && (raddr == N - 1);
      done  <= last;
    end

  always_ff @(posedge clk)
    if (start)      sum <= 0;
    else if (valid) sum <= sum + rdata;
endmodule
