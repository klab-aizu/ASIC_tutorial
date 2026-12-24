// Multiply and accumulate: total = total + a * b. clear starts a new sum with the current a * b.
module mac (
  input  logic               clk, rst_n,
  input  logic               clear,
  input  logic signed [17:0] a, b,
  output logic signed [47:0] total
);
  logic signed [17:0] a1, b1;
  logic signed [35:0] m;
  logic               clear1, clear2;

  always_ff @(posedge clk)
    if (!rst_n) begin
      {a1, b1, m, total} <= 0;
      {clear1, clear2}   <= 0;
    end else begin
      a1     <= a;       b1     <= b;        clear1 <= clear;
      m      <= a1 * b1;                     clear2 <= clear1;
      total  <= clear2 ? m : total + m;
    end
endmodule
