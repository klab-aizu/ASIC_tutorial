// Like argmax_ten, but it also says how sure the network is: the largest score minus the second largest.
module argmax_sure (
  input  logic                    clk, rst_n,
  input  logic                    in_valid,
  input  logic signed [9:0][16:0] score,
  output logic                    out_valid,
  output logic [3:0]              digit,
  output logic [17:0]             margin      // valid together with digit
);
  logic [9:0][16:0]   s;
  logic signed [16:0] now, best;
  logic [3:0]         n;
  logic               busy;

  assign now = s[0];

  always_ff @(posedge clk)
    if (in_valid)  s <= score;
    else if (busy) s <= s >> 17;

  always_ff @(posedge clk)
    if (busy && (n == 0 || now > best)) begin
      best  <= now;
      digit <= n;
    end

  always_ff @(posedge clk)
    if (!rst_n) begin
      busy      <= 0;
      n         <= 0;
      out_valid <= 0;
    end else begin
      out_valid <= busy && (n == 9);
      if (in_valid)  busy <= 1;
      else if (n == 9) busy <= 0;
      if (busy) n <= (n == 9) ? 0 : n + 1;
    end

  assign margin = 0;                          // your code
endmodule
