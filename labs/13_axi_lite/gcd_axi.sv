// The GCD circuit with an AXI-Lite port. For the processor it looks like four numbers in the memory:
//   0x00  control: write 1 to start. Read: bit 0 = finished
//   0x04  a
//   0x08  b
//   0x0C  result (read only)
module gcd_axi (
  input  logic        clk, rst_n,
  // write address, write data, write answer
  input  logic        awvalid, wvalid, bready,
  output logic        awready, wready, bvalid,
  input  logic [5:0]  awaddr,
  input  logic [31:0] wdata,
  // read address, read data
  input  logic        arvalid, rready,
  output logic        arready, rvalid,
  input  logic [5:0]  araddr,
  output logic [31:0] rdata
);
  logic        write, read, start, done, finished;
  logic [15:0] a, b, result;

  gcd gcd (.clk, .rst_n, .start, .a, .b, .busy(), .done, .result);

  // ---- write: wait until address and data are both here, then take them together ----
  assign write   = awvalid && wvalid && !bvalid;
  assign awready = write;
  assign wready  = write;

  always_ff @(posedge clk)
    if (!rst_n) begin
      bvalid   <= 0;
      start    <= 0;
      finished <= 0;
      a        <= 1;
      b        <= 1;
    end else begin
      if (write)       bvalid <= 1;           // "I have it"
      else if (bready) bvalid <= 0;

      start <= 0;
      if (done) finished <= 1;
      if (write)
        case (awaddr[5:2])
          0: if (wdata[0]) begin start <= 1; finished <= 0; end
          1: a <= wdata[15:0];
          2: b <= wdata[15:0];
          default: ;
        endcase
    end

  // ---- read: take the address, give the data in the next cycle ----
  assign read    = arvalid && !rvalid;
  assign arready = read;

  always_ff @(posedge clk)
    if (!rst_n) rvalid <= 0;
    else if (read) rvalid <= 1;
    else if (rready) rvalid <= 0;

  always_ff @(posedge clk)
    if (read)
      case (araddr[5:2])
        0: rdata <= 32'(finished);
        1: rdata <= 32'(a);
        2: rdata <= 32'(b);
        3: rdata <= 32'(result);
        default: rdata <= 0;
      endcase
endmodule
