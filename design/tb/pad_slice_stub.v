// The PDK has no Verilog model of this slice. It holds only metal, so an empty module is enough:
// the netlist already uses one net on both sides of each connection.
module sky130_ef_io__connect_vcchib_vccd_and_vswitch_vddio_slice_20um (
  inout AMUXBUS_A, inout AMUXBUS_B, inout VSSA, inout VDDA, inout VSWITCH, inout VDDIO_Q, inout VCCHIB,
  inout VDDIO, inout VCCD, inout VSSIO, inout VSSD, inout VSSIO_Q
);
endmodule
