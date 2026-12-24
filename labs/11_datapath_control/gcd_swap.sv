// The same as gcd.sv with one subtractor. If the difference is negative, the two registers
// change places, and that costs a cycle.
module gcd_swap #(parameter W = 16) (
  input  logic         clk, rst_n,
  input  logic         start,
  input  logic [W-1:0] a, b,
  output logic         busy,
  output logic         done,
  output logic [W-1:0] result
);
  logic [W-1:0] x, y;
  logic [W:0]   diff;                         // one bit more, to see the sign
  assign diff   = x - y;
  assign result = y;

  typedef enum logic [1:0] {IDLE, RUN, FINISH} state_t;
  state_t state;

  always_ff @(posedge clk)
    if (state == IDLE) begin
      if (start) begin x <= a;  y <= b; end
    end else if (state == RUN && diff != 0) begin
      if (diff[W]) begin x <= y;  y <= x; end // x was smaller: swap
      else               x <= diff[W-1:0];
    end

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) state <= IDLE;
    else
      case (state)
        IDLE:    if (start)     state <= RUN;
        RUN:     if (diff == 0) state <= FINISH;
        default: state <= IDLE;
      endcase

  assign busy = (state != IDLE);
  assign done = (state == FINISH);
endmodule
