// Practice file for docs/01_rtl_simulation/05_debugging.md: a UART receiver with one bug
module uart_rx #(parameter CLKS_PER_BIT = 434) (
  input  wire       clk, rst_n,
  input  wire       rxd,           // asynchronous input
  output reg  [7:0] rx_data,
  output reg        rx_valid,      // one-cycle pulse: rx_data is a new byte
  output reg        rx_err         // one-cycle pulse: bad stop bit
);
  localparam IDLE = 2'd0, START = 2'd1, DATA = 2'd2, STOP = 2'd3;
  reg [1:0] state;
  reg [9:0] cnt;
  reg [2:0] idx;
  reg [7:0] sh;
  reg       s1, s2;                // two-stage synchronizer
  wire last = (cnt == CLKS_PER_BIT-1);
  wire half = (cnt == CLKS_PER_BIT/2-1);

  always @(posedge clk or negedge rst_n)
    if (!rst_n) begin s1 <= 1'b1; s2 <= 1'b1; end
    else        begin s1 <= rxd;  s2 <= s1;   end

  always @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      state <= IDLE; cnt <= 0; idx <= 0; sh <= 0;
      rx_data <= 0; rx_valid <= 1'b0; rx_err <= 1'b0;
    end else begin
      rx_valid <= 1'b0; rx_err <= 1'b0;
      case (state)
        IDLE:  begin cnt <= 0; idx <= 0; if (!s2) state <= START; end
        START: if (half) begin cnt <= cnt + 1'b1; state <= s2 ? IDLE : DATA; end
               else cnt <= cnt + 1'b1;
        DATA:  if (last) begin
                 cnt <= 0; sh <= {s2, sh[7:1]}; idx <= idx + 1'b1;
                 if (idx == 3'd7) state <= STOP;
               end else cnt <= cnt + 1'b1;
        STOP:  if (last) begin
                 cnt <= 0; state <= IDLE;
                 if (s2) begin rx_data <= sh; rx_valid <= 1'b1; end
                 else rx_err <= 1'b1;
               end else cnt <= cnt + 1'b1;
      endcase
    end
endmodule
