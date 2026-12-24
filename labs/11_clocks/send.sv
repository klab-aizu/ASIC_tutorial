// Send a number from clk_a to clk_b. The number stands still while a single bit (req) crosses.
module send (
  input  logic        clk_a, clk_b,
  input  logic        start_a,          // for one cycle of clk_a, only when ready_a is 1
  input  logic [15:0] data_a,
  output logic        ready_a,
  output logic        valid_b,          // for one cycle of clk_b, together with data_b
  output logic [15:0] data_b
);
  logic [15:0] hold;
  logic req = 0, req_b, req_old = 0, ack_a;     // req changes its value for each new number

  always_ff @(posedge clk_a)
    if (start_a && ready_a) begin
      hold <= data_a;
      req  <= ~req;
    end

  sync u_req (.clk(clk_b), .d(req), .q(req_b));

  always_ff @(posedge clk_b) begin
    req_old <= req_b;
    valid_b <= (req_b != req_old);
    if (req_b != req_old) data_b <= hold;       // hold has not changed for at least two cycles
  end

  sync u_ack (.clk(clk_a), .d(req_old), .q(ack_a));
  assign ready_a = (ack_a == req);
endmodule
