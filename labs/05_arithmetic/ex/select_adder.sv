// Exercise 3: a 32-bit adder that is faster than a ripple-carry adder. Build it from ripple adders
// of 8 bits. Don't use + yourself.
// budget: 1200 um2, 18 ns, limit 200 ns
module select_adder (
  input  logic [31:0] a, b,
  output logic [32:0] s
);
  assign s = 0;   // TODO
endmodule

// W full adders with a carry input. Ready to use.
module ripple_cin #(parameter W = 8) (
  input  logic [W-1:0] a, b,
  input  logic         cin,
  output logic [W-1:0] s,
  output logic         cout
);
  logic [W:0] c;
  assign c[0] = cin;
  for (genvar i = 0; i < W; i++) begin : bits
    assign s[i]   = a[i] ^ b[i] ^ c[i];
    assign c[i+1] = (a[i] & b[i]) | (a[i] & c[i]) | (b[i] & c[i]);
  end
  assign cout = c[W];
endmodule
