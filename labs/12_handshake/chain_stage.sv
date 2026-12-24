// needs: stage.sv
// N registers of the type stage in a row
module chain_stage #(parameter N = 4) (
  input  logic       clk, rst_n,
  input  logic       in_valid,
  output logic       in_ready,
  input  logic [7:0] in_data,
  output logic       out_valid,
  input  logic       out_ready,
  output logic [7:0] out_data
);
  logic [N:0] valid, ready;
  logic [7:0] data [0:N];
  assign valid[0]  = in_valid;
  assign in_ready  = ready[0];
  assign data[0]   = in_data;
  assign out_valid = valid[N];
  assign ready[N]  = out_ready;
  assign out_data  = data[N];

  for (genvar i = 0; i < N; i++) begin : link
    stage r (.clk, .rst_n, .in_valid(valid[i]),    .in_ready(ready[i]),    .in_data(data[i]),
              .out_valid(valid[i+1]), .out_ready(ready[i+1]), .out_data(data[i+1]));
  end
endmodule
