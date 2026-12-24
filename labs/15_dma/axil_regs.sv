// Numbers for the processor, as in session 13, but for any circuit.
//   0x00, 0x04, ...  N_SET numbers that the processor writes and the circuit uses
//   0x40, 0x44, ...  N_GET numbers that the circuit gives and the processor reads
module axil_regs #(
  parameter N_SET = 2, N_GET = 2,
  parameter logic [32*N_SET-1:0] START = 0    // the values after the reset
) (
  input  logic        clk, rst_n,
  input  logic        awvalid, wvalid, bready,
  output logic        awready, wready, bvalid,
  input  logic [6:0]  awaddr,
  input  logic [31:0] wdata,
  input  logic        arvalid, rready,
  output logic        arready, rvalid,
  input  logic [6:0]  araddr,
  output logic [31:0] rdata,
  output logic [32*N_SET-1:0] set,
  output logic [N_SET-1:0]    written,        // 1 for one cycle after a write
  input  logic [32*N_GET-1:0] get
);
  logic write, read;

  assign write   = awvalid && wvalid && !bvalid;
  assign awready = write;
  assign wready  = write;
  assign read    = arvalid && !rvalid;
  assign arready = read;

  always_ff @(posedge clk)
    if (!rst_n) begin
      set     <= START;
      written <= 0;
      bvalid  <= 0;
      rvalid  <= 0;
    end else begin
      written <= 0;
      if (write)       bvalid <= 1;
      else if (bready) bvalid <= 0;
      if (read)        rvalid <= 1;
      else if (rready) rvalid <= 0;
      if (write && !awaddr[6])
        for (int i = 0; i < N_SET; i++)
          if (awaddr[5:2] == i) begin
            set[32*i +: 32] <= wdata;
            written[i]      <= 1;
          end
    end

  always_ff @(posedge clk)
    if (read) begin
      rdata <= 0;
      if (araddr[6]) begin
        for (int i = 0; i < N_GET; i++) if (araddr[5:2] == i) rdata <= get[32*i +: 32];
      end else
        for (int i = 0; i < N_SET; i++) if (araddr[5:2] == i) rdata <= set[32*i +: 32];
    end
endmodule
