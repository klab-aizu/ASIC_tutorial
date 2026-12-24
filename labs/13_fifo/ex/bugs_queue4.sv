// Eight broken versions of queue4. grade_tb.sh compiles this file once with each value of BUG.
// Don't read it before your testbench is ready.
module queue4 (
  input  logic       clk, rst_n,
  input  logic       in_valid,
  output logic       in_ready,
  input  logic [7:0] in_data,
  output logic       out_valid,
  input  logic       out_ready,
  output logic [7:0] out_data
);
  localparam B = `BUG;
  logic [7:0] mem [0:3];
  logic [2:0] wr, rd, n;
  logic push, pop;
  assign n = wr - rd;
  assign out_valid = (B == 5) ? (n > 1) || (n == 1 && !in_valid) : (n != 0);
  assign in_ready  = (B == 1) ? (n < 3) : (B == 2) ? 1'b1 : (B == 6) ? (n != 4 || out_ready) : (n != 4);
  assign out_data  = (B == 7 && in_valid && n == 4) ? in_data : mem[rd[1:0]];
  assign push = in_valid && in_ready;
  assign pop  = out_ready && (out_valid || B == 3);
  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      wr <= 0;
      rd <= 0;
    end else begin
      if (push && !(B == 4 && pop && n == 1)) wr <= wr + 1;
      if (pop) rd <= rd + 1;
    end
  always_ff @(posedge clk) if (push) mem[wr[1:0]] <= (B == 8 && in_data == 8'hFF) ? 8'hFE : in_data;
endmodule
