// UART transmitter: 1 start bit, 8 data bits (LSB first), 1 stop bit
module uart_tx #(parameter CLKS_PER_BIT = 434) (
  input  wire       clk, rst_n,
  input  wire       tx_start,      // one-cycle pulse: send tx_data
  input  wire [7:0] tx_data,
  output reg        txd,
  output wire       tx_busy
);
  localparam IDLE = 2'd0, START = 2'd1, DATA = 2'd2, STOP = 2'd3;
  reg [1:0] state;
  reg [9:0] cnt;                   // clock cycles inside the current bit
  reg [2:0] idx;                   // bit being sent
  reg [7:0] sh;
  wire last = (cnt == CLKS_PER_BIT-1);
  assign tx_busy = (state != IDLE);

  always @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      state <= IDLE; cnt <= 0; idx <= 0; sh <= 0; txd <= 1'b1;
    end else case (state)
      IDLE:  begin
        txd <= 1'b1; cnt <= 0; idx <= 0;
        if (tx_start) begin sh <= tx_data; txd <= 1'b0; state <= START; end
      end
      START: if (last) begin cnt <= 0; txd <= sh[0]; state <= DATA; end
             else cnt <= cnt + 1'b1;
      DATA:  if (last) begin
               cnt <= 0; sh <= {1'b0, sh[7:1]}; idx <= idx + 1'b1;
               if (idx == 3'd7) begin txd <= 1'b1; state <= STOP; end
               else txd <= sh[1];
             end else cnt <= cnt + 1'b1;
      STOP:  if (last) begin cnt <= 0; state <= IDLE; end
             else cnt <= cnt + 1'b1;
    endcase
endmodule
