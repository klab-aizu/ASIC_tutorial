// Each press of the button adds step to the total.
module press (
  input  logic       clk, rst_n,
  input  logic       btn,
  input  logic [3:0] step,
  output logic [7:0] total
);
  logic btn_old;                         // the button one cycle ago

  always_ff @(posedge clk)
    if (!rst_n) begin
      btn_old <= 0;
      total   <= 0;
    end else begin
      btn_old <= btn;
      if (btn && !btn_old) total <= total + step;
    end
endmodule
