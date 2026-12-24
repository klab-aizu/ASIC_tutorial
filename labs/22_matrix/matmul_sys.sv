// needs: pe.sv wait_n.sv
// C = A * B for 4x4 matrices with a systolic array of 16 cells.
// The memories give one column of A and one row of B per cycle, and only four times.
module matmul_sys (
  input  logic               clk, rst_n,
  input  logic               start,
  output logic               busy,
  output logic        [1:0]  k,                   // which column of A and row of B
  input  logic        [31:0] a_data, b_data,      // four numbers, the first one in [7:0]
  output logic               done,                // all of C is ready and stays until the next start
  input  logic        [3:0]  c_addr,              // {row, column}
  output logic signed [17:0] c
);
  logic [3:0] t;                                  // counts from 0 to 10
  logic       valid;
  wire signed [7:0]  a [0:3][0:4], b [0:4][0:3];  // the wires between the cells
  wire signed [17:0] sum [0:15];

  assign k = t[1:0];
  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      busy  <= 0;
      t     <= 0;
      valid <= 0;
      done  <= 0;
    end else begin
      valid <= busy && (t < 4);
      done  <= busy && (t == 10);
      if (start) begin
        busy <= 1;
        t    <= 0;
      end else if (busy) begin
        t <= t + 1;
        if (t == 10) busy <= 0;
      end
    end

  genvar r, s;
  generate
    for (r = 0; r < 4; r++) begin : skew          // row r waits r cycles, column r too
      wait_n #(r) wa (.clk, .clear(start), .in(valid ? a_data[8*r +: 8] : 8'd0), .out(a[r][0]));
      wait_n #(r) wb (.clk, .clear(start), .in(valid ? b_data[8*r +: 8] : 8'd0), .out(b[0][r]));
    end
    for (r = 0; r < 4; r++) begin : row
      for (s = 0; s < 4; s++) begin : col
        pe cell_rs (.clk, .clear(start), .a_in(a[r][s]), .b_in(b[r][s]),
                    .a_out(a[r][s+1]), .b_out(b[r+1][s]), .sum(sum[4*r + s]));
      end
    end
  endgenerate

  assign c = sum[c_addr];
endmodule
