// Square root of a 16-bit number, one bit of the result in each cycle.
// It tries every bit with a multiplication: is (root + bit)^2 still small enough?
module sqrt_try (
  input  logic        clk, rst_n,
  input  logic        in_valid,
  output logic        in_ready,
  input  logic [15:0] x,
  output logic        out_valid,
  output logic [7:0]  root
);
  logic [15:0] xr, square;
  logic [7:0]  bit_now, guess;        // bit_now has a single 1 that moves to the right
  logic        run, last;

  assign last     = run && bit_now[0];
  assign in_ready = !run;
  assign guess    = root | bit_now;
  assign square   = guess * guess;

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      run       <= 0;
      out_valid <= 0;
    end else begin
      out_valid <= last;
      if (in_valid && in_ready) run <= 1;
      else if (last)            run <= 0;
    end

  always_ff @(posedge clk)
    if (in_valid && in_ready) begin
      xr      <= x;
      root    <= 0;
      bit_now <= 8'b1000_0000;
    end else if (run) begin
      if (square <= xr) root <= guess;
      bit_now <= bit_now >> 1;
    end
endmodule
