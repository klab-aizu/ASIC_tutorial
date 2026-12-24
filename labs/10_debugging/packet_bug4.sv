// Receives packets of bytes and checks them. The first byte is the number of data bytes, 0 to 255.
// Then the data bytes come, and then a checksum: the sum of all data bytes, without the carries.
// A byte counts when in_valid is 1. There can be pauses anywhere.
// done is 1 for one cycle after the checksum. In this cycle, ok says whether it was right.
// There is a bug in this file. Find it with the waveform.
// testbench: tb_packet.sv
module packet (
  input  logic       clk, rst_n,
  input  logic       in_valid,
  input  logic [7:0] in,
  output logic       done, ok
);
  typedef enum logic [1:0] {LENGTH, DATA, CHECK} state_t;
  state_t     state;
  logic [7:0] left;          // data bytes still to come
  logic [7:0] sum;

  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin
      state <= LENGTH;
      left  <= 0;
      sum   <= 0;
      done  <= 0;
      ok    <= 0;
    end else begin
      done <= 0;
      if (in_valid || state == CHECK)
        case (state)
          LENGTH: begin
            left  <= in;
            sum   <= 0;
            state <= (in == 0) ? CHECK : DATA;
          end
          DATA: begin
            sum  <= sum + in;
            left <= left - 1;
            if (left == 1) state <= CHECK;
          end
          default: begin
            done  <= 1;
            ok    <= (sum == in);
            state <= LENGTH;
          end
        endcase
    end
endmodule
