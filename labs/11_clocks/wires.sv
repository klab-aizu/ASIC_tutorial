// 8 wires of different lengths. The simulation uses the delays. The synthesis ignores them.
module wires (
  input  logic [7:0] d,
  output logic [7:0] q
);
  assign #0.3ns q[0] = d[0];
  assign #1.1ns q[1] = d[1];
  assign #0.6ns q[2] = d[2];
  assign #1.4ns q[3] = d[3];
  assign #0.4ns q[4] = d[4];
  assign #0.9ns q[5] = d[5];
  assign #0.7ns q[6] = d[6];
  assign #1.2ns q[7] = d[7];
endmodule
