// Written by make_rom4.py. The weights for four values at once: 4 x 10 signed numbers of 4 bits.
module weight_rom4 (
  input  logic [5:0]   n,
  output logic [159:0] w,
  output logic [79:0]  bias
);
  assign bias = 80'h0dd126cb48ce8f156717;
  always_comb
    case (n)
      6'd0: w = 160'hbd14a0401cdd00f21e11f02110ff2f0f0e2ed120;
      6'd1: w = 160'h33111fefbe311d0d1fff9d44e3db6b1e1efd1400;
      6'd2: w = 160'hf2f201ef2f020dfe21ffbca694024e000ee9359c;
      6'd3: w = 160'hf1e213fd0f01eeff2200ffb2b20e606e002910fd;
      6'd4: w = 160'h11e221ec3fefd0ff1321d1e101102e10144b9bde;
      6'd5: w = 160'hf0fff6fd12c1a123f2e10fe2c0122000054fbcfe;
      6'd6: w = 160'h200fe10ff1f02edf1ff1de120f002ee10cef232f;
      6'd7: w = 160'h32d1ff00d1114dfe0f0fe0e4379c00ed3999441d;
      6'd8: w = 160'h52c2f1dea0114b1a0fd2bf04479f01fe5d0944bf;
      6'd9: w = 160'hef03d4ed303f2a0b1003de12e4e03f10024902df;
      6'd10: w = 160'haf3007ec5d210d0df0d31f2cb3100110f57cdcbd;
      6'd11: w = 160'hb01074a90e11ee1effd3102eb02011f0f452ede9;
      6'd12: w = 160'h21ffd00e12f012a2d5f12dd31e024eef19ea3519;
      6'd13: w = 160'h2fd2b122011202f2cfd140c411d9e3ce49ed342c;
      6'd14: w = 160'h0de2f030f234b0300dcf000225bc040d4b01200d;
      6'd15: w = 160'h10339f311b22e13e1c0e2e0ee1fe30d1014a10dd;
      6'd16: w = 160'h04ff9232cc101220eed12f2bb3f111e2013e3ede;
      6'd17: w = 160'ha40fe002cf1ff30ecf021020cfff11d20a60101c;
      6'd18: w = 160'hd00fe0c413d1bf1114cf2d2ffc1f3fe12d60ee4c;
      6'd19: w = 160'hb241c1d40231df01f0e00a62b3f9e30e39310ffc;
      6'd20: w = 160'ha301ecf4f111b20211bece42ffce342ddd323f0c;
      6'd21: w = 160'h0f3ed0e1f1e4f3021ffb01edeff04d21ef103f09;
      6'd22: w = 160'h1d1ed1e212df32121eef4f1002feffe12fe302f1;
      6'd23: w = 160'ha0eeb1f332eff01f01f02012f20ae0e010c1c6f1;
      6'd24: w = 160'h00d001e311c0da3e4f3f0e10f1e0120fff312ffb;
      6'd25: w = 160'h021fe2b11f3ede4f2e009641bea4334cfe3f2fdf;
      6'd26: w = 160'h001e20e11df0b23d11c4d232b192421ed02f21e1;
      6'd27: w = 160'h1ffd2d20d1a1e2fe10400d20f2c03efef2e1120f;
      6'd28: w = 160'he0011a2cc4c1f1f0f41f0011002ec1d03000f3f1;
      6'd29: w = 160'hef901cd2f2f0ee1ff32fff1001002fdeffffe540;
      6'd30: w = 160'h201dfc001f3b491e6bec1eef1fd5f1ff0e0e2f10;
      6'd31: w = 160'h1c310000f020da2e3fc01b69b3a170ded01d2001;
      6'd32: w = 160'h2c2cf21c1df3b02c21d22c4cf30d0dc0c31c1203;
      6'd33: w = 160'h0f294249eb0102ffe1f1102c010b0ed0d30f0122;
      6'd34: w = 160'hf2ec304bad2eecf2e51b102e100f3cf0b101f340;
      6'd35: w = 160'h2cdd7dfe0b30def1f2ee01f0110eff00cf100111;
      default: w = 'x;
    endcase
endmodule
