// Square root of a 16-bit number without a multiplier. K = how many bits of the result in one cycle.
module sqrt #(parameter K = 1) (
  input  logic        clk, rst_n,
  input  logic        in_valid,
  output logic        in_ready,
  input  logic [15:0] x,
  output logic        out_valid,
  output logic [7:0]  root
);
  logic [15:0] xr, xr_n;              // the pairs of x that are not used yet, the next one on the left
  logic [9:0]  rem, rem_n;            // what is left after subtracting root * root
  logic [7:0]  root_n;
  logic [3:0]  left;                  // how many bits are missing
  logic        run, last;

  assign last     = run && (left == K);
  assign in_ready = !run;

  always_comb begin
    rem_n  = rem;
    xr_n   = xr;
    root_n = root;
    for (int i = 0; i < K; i++) begin
      rem_n = {rem_n[7:0], xr_n[15:14]};          // bring down the next two bits
      xr_n  = xr_n << 2;
      if (rem_n >= {root_n, 2'b01}) begin
        rem_n  = rem_n - {root_n, 2'b01};
        root_n = {root_n[6:0], 1'b1};
      end else
        root_n = {root_n[6:0], 1'b0};
    end
  end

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
      xr   <= x;
      rem  <= 0;
      root <= 0;
      left <= 8;
    end else if (run) begin
      xr   <= xr_n;
      rem  <= rem_n;
      root <= root_n;
      left <= left - K;
    end
endmodule
