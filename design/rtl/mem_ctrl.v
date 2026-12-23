// Turns UART bytes into SRAM accesses.
//   write: 'W' addr d0 d1 d2 d3   ->  'K'
//   read:  'R' addr               ->  d0 d1 d2 d3      (d0 = bits 7:0)
//   anything else, or a bad stop bit -> '?'
module mem_ctrl (
  input  wire        clk, rst_n,
  input  wire [7:0]  rx_data,
  input  wire        rx_valid, rx_err,
  output reg         tx_start,
  output wire [7:0]  tx_data,
  input  wire        tx_busy,
  output reg         ram_csb,      // active low
  output reg         ram_web,      // active low
  output reg  [7:0]  ram_addr,
  output reg  [31:0] ram_din,
  input  wire [31:0] ram_dout
);
  localparam IDLE = 3'd0, ADDR = 3'd1, WDATA = 3'd2, ACCESS = 3'd3,
             WAIT = 3'd4, CAPTURE = 3'd5, SEND = 3'd6, SENDING = 3'd7;
  reg [2:0]  state;
  reg        is_write;
  reg [1:0]  n;                    // bytes left, minus one
  reg [31:0] out;                  // reply bytes, lowest byte goes first
  assign tx_data = out[7:0];

  always @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      state <= IDLE; is_write <= 1'b0; n <= 0; out <= 0; tx_start <= 1'b0;
      ram_csb <= 1'b1; ram_web <= 1'b1; ram_addr <= 0; ram_din <= 0;
    end else begin
      tx_start <= 1'b0;
      if (rx_err) begin
        ram_csb <= 1'b1; out <= "?"; n <= 0; state <= SEND;
      end else case (state)
        IDLE: if (rx_valid) begin
          is_write <= (rx_data == "W");
          if (rx_data == "W" || rx_data == "R") state <= ADDR;
          else begin out <= "?"; n <= 0; state <= SEND; end
        end
        ADDR: if (rx_valid) begin
          ram_addr <= rx_data; n <= 2'd3; state <= is_write ? WDATA : ACCESS;
        end
        WDATA: if (rx_valid) begin
          ram_din <= {rx_data, ram_din[31:8]}; n <= n - 1'b1;
          if (n == 0) state <= ACCESS;
        end
        ACCESS:  begin ram_csb <= 1'b0; ram_web <= !is_write; state <= WAIT; end
        WAIT:    begin ram_csb <= 1'b1; ram_web <= 1'b1; state <= CAPTURE; end  // SRAM samples its inputs here
        CAPTURE: begin
          if (is_write) begin out <= "K";      n <= 0;    end
          else          begin out <= ram_dout; n <= 2'd3; end
          state <= SEND;
        end
        SEND:    if (!tx_busy && !tx_start) begin tx_start <= 1'b1; state <= SENDING; end
        SENDING: if (!tx_start && !tx_busy) begin
          out <= {8'h00, out[31:8]}; n <= n - 1'b1;
          state <= (n == 0) ? IDLE : SEND;
        end
      endcase
    end
endmodule
