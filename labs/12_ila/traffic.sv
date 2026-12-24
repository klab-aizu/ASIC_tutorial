// Sends 0, 1, 2, 3, ... through the FIFO, with random pauses on both sides, and checks what comes out.
module traffic (
  input  logic        clk, rst_n,
  (* mark_debug = "true" *)
  output logic        error,           // 1 for one cycle when a wrong number comes out
  output logic [15:0] errors
);
  // mark_debug: we want to see these signals in the ILA, so the synthesis must keep them
  (* mark_debug = "true" *) logic        in_valid, in_ready, out_valid, out_ready;
  (* mark_debug = "true" *) logic [15:0] in_data, out_data;
  logic [15:0] want;
  logic [31:0] r1, r2;

  random #(.START(32'h1234_5678)) u_r1 (.clk, .rst_n, .value(r1));
  random #(.START(32'hcafe_f00d)) u_r2 (.clk, .rst_n, .value(r2));

  assign in_valid  = r1[12];                    // 1 in half of the cycles
  assign out_ready = r2[20] | r2[9];            // 1 in three quarters of the cycles

  fifo u_fifo (.*);

  always_ff @(posedge clk)
    if (!rst_n)                    in_data <= 0;
    else if (in_valid && in_ready) in_data <= in_data + 1;

  always_ff @(posedge clk)
    if (!rst_n) begin
      want   <= 0;
      error  <= 0;
      errors <= 0;
    end else begin
      error <= 0;
      if (out_valid && out_ready) begin
        want <= out_data + 1;
        if (out_data != want) begin
          error  <= 1;
          errors <= errors + 1;
        end
      end
    end
endmodule
