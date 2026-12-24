// The same counter as a Gray code: only one bit changes in each step.
module count_gray (
  input  logic       clk_a, clk_b,
  output logic [7:0] count_b
);
  logic [7:0] count_a = 0, gray_a = 0, arrived;
  (* ASYNC_REG = "TRUE" *) logic [7:0] meta, gray_b;

  wires u_wires (.d(gray_a), .q(arrived));

  always_ff @(posedge clk_a) begin
    count_a <= count_a + 1;
    gray_a  <= count_a ^ (count_a >> 1);
  end

  always_ff @(posedge clk_b) begin
    meta   <= arrived;           // can be unstable for a short time
    gray_b <= meta;              // had a whole cycle to calm down
    for (int i = 0; i < 8; i++) count_b[i] <= ^(gray_b >> i);
  end
endmodule
