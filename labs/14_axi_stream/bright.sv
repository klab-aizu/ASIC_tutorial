// Makes a picture brighter or darker: out = in * gain / 16 + offset, limited to 0..255.
// LANES pixels in each cycle. Two steps: multiply, then add and limit.
module bright #(
  parameter LANES = 4
) (
  input  logic               clk, rst_n,
  input  logic        [7:0]  gain,            // 16 = 1.0
  input  logic signed [8:0]  offset,
  input  logic               in_valid,
  output logic               in_ready,
  input  logic [8*LANES-1:0] in_data,
  input  logic               in_last,         // 1 with the last pixels of a packet
  output logic               out_valid,
  input  logic               out_ready,
  output logic [8*LANES-1:0] out_data,
  output logic               out_last
);
  logic               step, valid1, last1;
  logic        [15:0] product [LANES];
  logic signed [13:0] sum     [LANES];

  assign step     = !out_valid || out_ready;  // if the result can't leave, everything stands still
  assign in_ready = step;

  always_comb
    for (int i = 0; i < LANES; i++)
      sum[i] = $signed({2'b00, product[i][15:4]}) + offset;

  always_ff @(posedge clk)
    if (step)
      for (int i = 0; i < LANES; i++) begin
        product[i]         <= in_data[8*i +: 8] * gain;
        out_data[8*i +: 8] <= (sum[i] < 0) ? 0 : (sum[i] > 255) ? 255 : sum[i][7:0];
      end

  always_ff @(posedge clk)
    if (!rst_n) {out_valid, valid1} <= 0;
    else if (step) {out_valid, valid1} <= {valid1, in_valid};

  always_ff @(posedge clk)
    if (step) {out_last, last1} <= {last1, in_last};
endmodule
