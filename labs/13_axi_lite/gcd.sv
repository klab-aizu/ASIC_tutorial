// The greatest common divisor of two numbers, by subtracting.
// start = 1 takes a and b. When the result is there, done is 1 for one cycle.
// a and b must not be 0.
module gcd #(parameter W = 16) (
  input  logic         clk, rst_n,
  input  logic         start,
  input  logic [W-1:0] a, b,
  output logic         busy,
  output logic         done,
  output logic [W-1:0] result
);
  // ---- the datapath: registers and arithmetic ----
  logic [W-1:0] x, y;
  logic         load, sub_x, sub_y;           // orders from the controller
  logic         equal, x_larger;              // answers to the controller

  assign equal    = (x == y);
  assign x_larger = (x > y);
  assign result   = x;

  always_ff @(posedge clk)
    if (load) begin
      x <= a;
      y <= b;
    end else begin
      if (sub_x) x <= x - y;
      if (sub_y) y <= y - x;
    end

  // ---- the controller: a state machine ----
  typedef enum logic [1:0] {IDLE, RUN, FINISH} state_t;
  state_t state;

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) state <= IDLE;
    else
      case (state)
        IDLE:    if (start) state <= RUN;
        RUN:     if (equal) state <= FINISH;
        default: state <= IDLE;
      endcase

  assign load  = (state == IDLE) && start;
  assign sub_x = (state == RUN) && !equal && x_larger;
  assign sub_y = (state == RUN) && !equal && !x_larger;
  assign busy  = (state != IDLE);
  assign done  = (state == FINISH);
endmodule
