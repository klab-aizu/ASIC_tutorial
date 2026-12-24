// Bring one bit into the clock clk.
module sync (
  input  logic clk,
  input  logic d,
  output logic q
);
  (* ASYNC_REG = "TRUE" *) logic meta, stable;

  always_ff @(posedge clk) begin
    meta   <= d;
    stable <= meta;
  end

  assign q = stable;
endmodule
