# Write your own testbench

In this guide you write a testbench for `uart_tx` from an empty file, in three steps. At the end it finds errors without you looking at a waveform.

A small module deserves its own test. Here you can make the bits 10 clock cycles long, so a byte takes microseconds and you can try many of them.

![The parts of a testbench](images/testbench.svg)

*Fig. 1. Structure of a testbench that checks itself. The dashed box is the module `tb_uart_tx`, which has no ports.*

## Step 1: make it move

A testbench is a module without ports. It creates the clock, connects the design and drives its inputs. Save this as `work/sim_tx/tb_uart_tx.v`:

```verilog
`timescale 1ns/1ps
module tb_uart_tx;
  localparam CPB = 10;                    // clock cycles per bit
  reg        clk = 0, rst_n = 0, tx_start = 0;
  reg  [7:0] tx_data = 0;
  wire       txd, tx_busy;

  uart_tx #(.CLKS_PER_BIT(CPB)) dut (.clk(clk), .rst_n(rst_n), .tx_start(tx_start),
                                     .tx_data(tx_data), .txd(txd), .tx_busy(tx_busy));
  always #10 clk = ~clk;

  // Wait n clock cycles, then step past the edge so that all registers have settled
  task cycles(input integer n); begin repeat (n) @(posedge clk); #1; end endtask

  initial begin
    cycles(3); rst_n = 1; cycles(2);
    tx_data = 8'h55; tx_start = 1; cycles(1); tx_start = 0;
    cycles(12*CPB);
    $finish;
  end
endmodule
```

Inputs of the design are `reg`, because the testbench assigns them. Outputs are `wire`.

The `#1` in `cycles` matters. If the testbench changed `tx_start` exactly on the clock edge, it would be in a race with the flip-flops that read it, as in [guide 2](02_how_simulation_works.md). One nanosecond after the edge there is no doubt.

```bash
mkdir -p $TUT_ROOT/work/sim_tx && cd $TUT_ROOT/work/sim_tx
vlib work
vlog -timescale 1ns/1ps $TUT_ROOT/design/rtl/uart_tx.v tb_uart_tx.v
vsim -gui -onfinish stop -voptargs=+acc tb_uart_tx -do "add wave -r /*; run -all; wave zoom full"
```

![The first version of the testbench](images/tx_first.png)

`55` is `01010101`, so `txd` should change at every bit. It does. This test needs you to look at it, though, and you won't look at 200 bytes.

## Step 2: let it check itself

First, write down what the output should be. For a byte `c`: 0 for one bit, `c[0]` to `c[7]`, then 1. Check in the middle of each bit:

```verilog
  integer errors = 0;

  task check(input value, input expected, input integer bit_no);
    if (value !== expected) begin
      errors = errors + 1;
      $display("[%0t] ERROR byte %h bit %0d: got %b, expected %b", $time, tx_data, bit_no, value, expected);
    end
  endtask

  task send_and_check(input [7:0] c); integer n; begin
    tx_data = c; tx_start = 1; cycles(1); tx_start = 0;
    cycles(CPB/2);                        // the middle of the start bit
    check(txd, 1'b0, -1);
    for (n = 0; n < 8; n = n + 1) begin cycles(CPB); check(txd, c[n], n); end
    cycles(CPB); check(txd, 1'b1, 8);     // stop bit
    check(tx_busy, 1'b1, 8);
    cycles(CPB); check(tx_busy, 1'b0, 9); // ready for the next byte
  end endtask
```

`!==` also reports an `x`. The error message says when, what and which bit. Write messages for the person who reads them at midnight, which will be you.

The expected values come from the UART rules and not from the code of `uart_tx.v`. If you copy the logic of the design into the test, you copy its bugs too.

## Step 3: choose the values

This block takes the place of the `initial begin` block from step 1:

```verilog
  integer i;
  initial begin
    cycles(3); rst_n = 1; cycles(2);
    check(txd, 1'b1, -2);                 // the line rests at 1
    send_and_check(8'h55);
    send_and_check(8'h00);
    send_and_check(8'hFF);
    for (i = 0; i < 20; i = i + 1) send_and_check($random);
    if (errors == 0) $display("RESULT: PASS");
    else             $display("RESULT: FAIL (%0d errors)", errors);
    $finish;
  end
```

Compile it again with the `vlog` line from step 1, and run it without a window:

```bash
vsim -c tb_uart_tx -do "run -all; quit"
```

Start with values you choose for a reason. `55` changes at every bit, `00` and `FF` never do. Random values then cover cases you didn't think of. `$random` gives the same sequence in every run, so an error comes back when you want to look at it.

The complete file is `design/labs/tb_uart_tx.v`. Try to finish yours before you compare.

## Does it find errors

A test that always prints `PASS` is worthless, so break the design and see. Make a copy of `uart_tx.v`, put in one of the bugs from the table with an editor, and compile the copy instead:

```bash
cp $TUT_ROOT/design/rtl/uart_tx.v bug.v
gedit bug.v
vlog -timescale 1ns/1ps bug.v tb_uart_tx.v
vsim -c tb_uart_tx -do "run -all; quit"
```


| Bug | Change | Our test reports |
|---|---|---|
| shifts the wrong way | `{1'b0, sh[7:1]}` to `{sh[6:0], 1'b0}` | 58 errors |
| sends 7 bits | `idx == 3'd7` to `idx == 3'd6` | 36 errors |
| bits too long | `CLKS_PER_BIT-1` to `CLKS_PER_BIT+1` | 125 errors |

## Exercises

1. Which of the three bugs would the byte `55` alone find? Think first, then try.
2. What should happen if `tx_start` comes while a byte is being sent? Read the Verilog, then add a test for it.
3. Write a testbench for `uart_rx` in the same way. Which part of your code can you reuse?

<details>
<summary>Answers</summary>

1. All three, with 2, 2 and 7 errors. Neighbouring bits of `55` are different, so a bit in the wrong place shows up at once. `00` or `FF` alone would miss a lot. Even so, one value isn't enough in general: a bug may only show in a bit that happens to have the right value.
2. The transmitter looks at `tx_start` only in `IDLE`, so the second byte is ignored. Test that the first byte still comes out unharmed.
3. The clock, `cycles` and `check` stay. Instead of checking `txd` you now drive `rxd`, like the `send` task in `design/tb/tb_uart_sram.v`, and compare `rx_data` when `rx_valid` is 1. Remember to send a byte with a bad stop bit, and to change the length of the bits a little.

</details>

Next: [is the test good enough](07_is_the_test_good_enough.md)
