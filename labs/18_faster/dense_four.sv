// The second layer with 40 multipliers: four values times ten digits in each cycle
module dense_four (
  input  logic                    clk, rst_n,
  input  logic                    in_valid,
  input  logic [3:0][7:0]         x,
  output logic                    out_valid,
  output logic signed [9:0][16:0] score
);
  logic [159:0]    w, wr;                     // 40 weights with 4 bits
  logic [79:0]     bias;
  logic [5:0]      n;                         // 0 to 35
  logic [3:0][7:0] xr;
  logic            v1, v2, v3, first1, first2, first3, last1, last2, last3;

  weight_rom4 rom (.n, .w, .bias);

  always_ff @(posedge clk)
    if (!rst_n) begin
      n <= 0;
      {out_valid, v3, v2, v1} <= 0;
    end else begin
      if (in_valid) n <= (n == 35) ? 0 : n + 1;
      {v3, v2, v1} <= {v2, v1, in_valid};
      out_valid    <= v3 && last3;
    end

  always_ff @(posedge clk) begin
    wr <= w;                                  // stage 1: fetch the weights
    xr <= x;
    {first3, first2, first1} <= {first2, first1, n == 0};
    {last3, last2, last1}    <= {last2, last1, n == 35};
  end

  for (genvar d = 0; d < 10; d++) begin : digit
    logic signed [12:0] p [4];
    logic signed [14:0] four;
    logic signed [16:0] sum;
    logic signed [7:0]  start;

    assign start = bias[8*d +: 8];
    always_ff @(posedge clk) begin
      for (int i = 0; i < 4; i++)             // stage 2: multiply
        p[i] <= $signed(wr[40*i + 4*d +: 4]) * $signed({1'b0, xr[i]});
      four <= p[0] + p[1] + p[2] + p[3];      // stage 3: add the four products
      if (v3) sum <= (first3 ? 17'(start) : sum) + four;  // stage 4: add to the sum
    end
    assign score[d] = sum;
  end
endmodule
