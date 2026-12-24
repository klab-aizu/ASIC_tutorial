// needs: counter.sv
// Bits come in one after another, highest bit first. After eight of them, valid is 1 for one cycle.
module ser2par (
  input  logic       clk, rst_n,
  input  logic       en,        // 1: there is a new bit
  input  logic       bit_in,
  output logic [7:0] data,
  output logic       valid
);
  logic [2:0] count;
  logic       last;
  counter #(8) bits (.clk, .rst_n, .en, .count, .last);

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n)  data <= 0;
    else if (en) data <= {data[6:0], bit_in};

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) valid <= 0;
    else        valid <= last;
endmodule
