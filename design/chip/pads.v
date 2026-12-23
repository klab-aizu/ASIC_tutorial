// The SKY130 GPIO pad set up once as an input and once as an output.
//   DM = 001: input only, DM = 110: strong output
// The pins ending in _H belong to the 3.3 V side. They may only be tied with the pad's own
// TIE_HI_ESD and TIE_LO_ESD, never with a 1.8 V cell.
`default_nettype none

// The simulation models of the pads need their supplies. Synthesis leaves USE_POWER_PINS undefined.
`ifdef USE_POWER_PINS
  `define PAD_SUPPLIES , .VDDIO(p), .VDDIO_Q(p), .VDDA(p), .VSWITCH(p), .VCCD(p), .VCCHIB(p), \
                         .VSSIO(g), .VSSIO_Q(g), .VSSA(g), .VSSD(g)
`else
  `define PAD_SUPPLIES
`endif

module pad_in (inout wire pad, output wire y);
  wire hi, lo;
`ifdef USE_POWER_PINS
  supply1 p; supply0 g;
`endif
  sky130_ef_io__gpiov2_pad_wrapped u_pad (
    .PAD(pad), .IN(y), .OUT(1'b0), .OE_N(1'b1), .INP_DIS(1'b0), .DM(3'b001),
    .ENABLE_H(hi), .HLD_H_N(hi), .ENABLE_VDDA_H(hi), .ENABLE_INP_H(lo), .ENABLE_VSWITCH_H(lo),
    .ENABLE_VDDIO(1'b1), .HLD_OVR(1'b0), .IB_MODE_SEL(1'b0), .VTRIP_SEL(1'b0), .SLOW(1'b0),
    .ANALOG_EN(1'b0), .ANALOG_SEL(1'b0), .ANALOG_POL(1'b0),
    .TIE_HI_ESD(hi), .TIE_LO_ESD(lo) `PAD_SUPPLIES);
endmodule

module pad_out (inout wire pad, input wire a);
  wire hi, lo;
`ifdef USE_POWER_PINS
  supply1 p; supply0 g;
`endif
  sky130_ef_io__gpiov2_pad_wrapped u_pad (
    .PAD(pad), .IN(), .OUT(a), .OE_N(1'b0), .INP_DIS(1'b1), .DM(3'b110),
    .ENABLE_H(hi), .HLD_H_N(hi), .ENABLE_VDDA_H(hi), .ENABLE_INP_H(lo), .ENABLE_VSWITCH_H(lo),
    .ENABLE_VDDIO(1'b1), .HLD_OVR(1'b0), .IB_MODE_SEL(1'b0), .VTRIP_SEL(1'b0), .SLOW(1'b0),
    .ANALOG_EN(1'b0), .ANALOG_SEL(1'b0), .ANALOG_POL(1'b0),
    .TIE_HI_ESD(hi), .TIE_LO_ESD(lo) `PAD_SUPPLIES);
endmodule
`default_nettype wire
