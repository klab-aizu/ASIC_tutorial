// A FIFO for 16 numbers.
module fifo (
  input  logic        clk, rst_n,
  input  logic        in_valid,
  output logic        in_ready,
  input  logic [15:0] in_data,
  output logic        out_valid,
  input  logic        out_ready,
  output logic [15:0] out_data
);
  logic [15:0] mem [16];
  logic [3:0]  wptr, rptr;
  (* mark_debug = "true" *) logic [4:0] count;    // 0 to 16
  logic        full, write, read;

  assign full      = (count == 16);
  assign in_ready  = !full || out_ready;      // if one number leaves, there is a place for a new one
  assign out_valid = (count != 0);
  assign write     = in_valid && !full;
  assign read      = out_valid && out_ready;
  assign out_data  = mem[rptr];

  always_ff @(posedge clk)
    if (write) mem[wptr] <= in_data;

  always_ff @(posedge clk)
    if (!rst_n) begin
      wptr  <= 0;
      rptr  <= 0;
      count <= 0;
    end else begin
      if (write) wptr <= wptr + 1;
      if (read)  rptr <= rptr + 1;
      count <= count + write - read;
    end
endmodule
