// LANES fast digit readers side by side. Reader i gets byte i of each word. Registers for the processor:
//   0x00 pictures in one packet (a write also starts everything afresh)
//   0x40 pictures finished
//   0x44 cycles from the first pixel to the last result
//   0x48 cycles in which a pixel had to wait for the circuit
//   0x4C cycles in which the circuit had to wait for a pixel
module fast_axi #(
  parameter LANES = 1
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
  input  logic        in_valid,
  output logic        in_ready,
  input  logic [8*LANES-1:0]  in_data,
  input  logic        in_last,                // not needed, we count the pictures
  output logic        out_valid,
  input  logic        out_ready,
  output logic [8*LANES-1:0]  out_data,
  output logic        out_last
);
  logic [31:0] pictures, sent, cycles, full, empty;
  logic        restart, clean_n;              // clean_n: the reset for the circuit
  logic        take, give, circuit_ready, result_valid, first, running;
  logic [7:0]  place;                         // number of the pixel in the picture, 0 to 195
  logic [4:0]  open;                          // pictures that are inside, or waiting in the queue
  logic [8*LANES-1:0] result;
  logic [LANES-1:0]   valid;

  axil_regs #(.N_SET(1), .N_GET(4), .START(32'd1)) regs (.*,
    .set(pictures), .written(restart), .get({empty, full, cycles, sent}));

  always_ff @(posedge clk) clean_n <= rst_n && !restart;

  assign circuit_ready = 1;                   // a pixel in each cycle, always
  assign result_valid  = valid[0];            // all readers work in step
  for (genvar i = 0; i < LANES; i++) begin : lane
    digit_fast digit (.clk, .rst_n(clean_n), .in_valid(take), .pixel(in_data[8*i +: 8]),
                      .out_valid(valid[i]), .result(result[8*i +: 4]));
    assign result[8*i+4 +: 4] = 0;
  end

  // ---- the queue for the results. It has 16 places, so there may be 16 open pictures ----
  fifo #(.W(8*LANES), .DEPTH(16)) queue (.clk, .rst_n(clean_n),
    .in_valid(result_valid), .in_ready(), .in_data(result),
    .out_valid, .out_ready, .out_data);

  assign first    = (place == 0);
  assign in_ready = circuit_ready && clean_n && !(first && open == 16);
  assign take     = in_valid && in_ready;
  assign give     = out_valid && out_ready;
  assign out_last = (sent == pictures - 1);

  always_ff @(posedge clk)
    if (!clean_n) begin
      place <= 0;
      open  <= 0;
      sent  <= 0;
    end else begin
      if (take) place <= (place == 195) ? 0 : place + 1;
      open <= open + 5'(take && first) - 5'(give);
      if (give) sent <= sent + 1;
    end

  // ---- the counters for session 18 ----
  always_ff @(posedge clk)
    if (!clean_n) begin
      running <= 0;
      cycles  <= 0;
      full    <= 0;
      empty   <= 0;
    end else begin
      if (take)                running <= 1;
      if (give && out_last)    running <= 0;
      if (running || take)     cycles <= cycles + 1;
      if (in_valid && !in_ready) full <= full + 1;
      if (running && in_ready && !in_valid) empty <= empty + 1;
    end
endmodule
