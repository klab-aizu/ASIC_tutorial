// One pad on its own. The test goes through all drive modes and prints what appears at the bond pad.
// %v prints the strength of a signal: St = strong, Pu = pulled by a resistor, HiZ = nobody drives it.
`timescale 1ns/1ps
module tb_pad;
  supply1 p; supply0 g;
  reg        out = 0, oe_n = 0, inp_dis = 0;
  reg  [2:0] dm = 0;
  reg        board_drives = 0, board = 0;     // what the circuit board does
  wire       in, hi, lo;
  wire       pad = board_drives ? board : 1'bz;
  integer    i;

  sky130_ef_io__gpiov2_pad_wrapped u_pad (
    .PAD(pad), .IN(in), .OUT(out), .OE_N(oe_n), .INP_DIS(inp_dis), .DM(dm),
    .ENABLE_H(hi), .HLD_H_N(hi), .ENABLE_VDDA_H(hi), .ENABLE_INP_H(lo), .ENABLE_VSWITCH_H(lo),
    .ENABLE_VDDIO(1'b1), .HLD_OVR(1'b0), .IB_MODE_SEL(1'b0), .VTRIP_SEL(1'b0), .SLOW(1'b0),
    .ANALOG_EN(1'b0), .ANALOG_SEL(1'b0), .ANALOG_POL(1'b0), .TIE_HI_ESD(hi), .TIE_LO_ESD(lo),
    .VDDIO(p), .VDDIO_Q(p), .VDDA(p), .VSWITCH(p), .VCCD(p), .VCCHIB(p),
    .VSSIO(g), .VSSIO_Q(g), .VSSA(g), .VSSD(g));

  initial begin
    #1000;
    $display("OE_N = 0: the chip drives the pad");
    $display("  DM    OUT=0  OUT=1");
    for (i = 0; i < 8; i = i + 1) begin
      dm = i; out = 0; #500; $write("  %b   %v", dm, pad);
      out = 1; #500; $display("    %v", pad);
    end
    $display("DM = 001, OE_N = 1: the board drives the pad");
    dm = 3'b001; oe_n = 1; board_drives = 1;
    board = 0; #500; $display("  PAD=%b  IN=%b", pad, in);
    board = 1; #500; $display("  PAD=%b  IN=%b", pad, in);
    inp_dis = 1; #500; $display("  PAD=%b  IN=%b  with INP_DIS = 1", pad, in);
    $display("Both drive: DM = 110, OUT = 0, and the board sends 1");
    inp_dis = 0; dm = 3'b110; oe_n = 0; out = 0; #500; $display("  PAD=%v  IN=%b", pad, in);
    #500 $finish;
  end
endmodule
