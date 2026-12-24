// The design for exercise 3. It is correct. A FIFO with 4 places for 8 bits.
//  - After the reset it is empty: out_valid = 0, in_ready = 1.
//  - in_ready is 0 only while there are 4 items inside. out_valid is 0 only while it is empty.
//  - Items come out in the order in which they went in, none is lost, none comes twice.
//  - in_valid while in_ready = 0 changes nothing. out_ready while out_valid = 0 changes nothing.
//  - out_data stays the same until the receiver takes it.
module queue4 (
  input  logic       clk, rst_n,
  input  logic       in_valid,
  output logic       in_ready,
  input  logic [7:0] in_data,
  output logic       out_valid,
  input  logic       out_ready,
  output logic [7:0] out_data
);
  logic [7:0] mem [0:3];
  logic [2:0] wr, rd;
  assign out_valid = (wr != rd);
  assign in_ready  = (wr != {~rd[2], rd[1:0]});
  assign out_data  = mem[rd[1:0]];
  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      wr <= 0;
      rd <= 0;
    end else begin
      if (in_valid && in_ready)   wr <= wr + 1;
      if (out_valid && out_ready) rd <= rd + 1;
    end
  always_ff @(posedge clk) if (in_valid && in_ready) mem[wr[1:0]] <= in_data;
endmodule
