# Session 8: a filter, for an ASIC and for an FPGA

In this session you take a filter that is correct, and that would be fine on an ASIC, and you put it on the FPGA. It is terribly slow. Then you write it again, with the shape of the FPGA in mind. It gets 8 times faster and even smaller.

> **Before you start:** you need sessions [5](05_code_to_luts.md) to [7](07_memories.md) and the project `fit`, with the option `-mode out_of_context`. No board is needed. The files are in `labs/08_filter`.

## What the filter does

An **FIR filter** calculates an average of the last numbers, but each of them has its own weight. Our filter has 16 weights, also called **taps**:

```text
y = C[0] * x  +  C[1] * x[one cycle ago]  +  ...  +  C[15] * x[15 cycles ago]
```

With our weights it is a low-pass filter. Slow changes go through, and fast ones disappear. You can use it to remove noise from a sound. Look at it first:

1. Add `fir_asic.sv` and `fir_fpga.sv` from `labs/08_filter` as design sources, and `tb_fir.sv` and `tb_wave.sv` as simulation sources.
2. Set `tb_wave` as top of the simulation, and run it with **Run All**.
3. For `x`, `asic` and `fpga`, choose the radix *Signed Decimal* and the waveform style *Analog*, as in session 7. Then click **Zoom Fit**.

![The input and both outputs](images/fir_wave.png)

*Fig. 1. The fast disturbance in `x` is gone in both outputs. `fpga` comes 16 cycles later than `asic`. The red line at the start means that the value is still unknown, because this version has no reset.*

4. Now set `tb_fir` as top, and run it. It compares both filters with the formula for 5000 random numbers and must say `RESULT: PASS`.

So both versions are correct. Now see how fast they are.

## Step 1: the filter for an ASIC

`fir_asic.sv` is written like the formula: a line of registers for the old inputs, and then everything in one cycle.

```systemverilog
  always_comb begin
    sum = 0;
    for (int i = 0; i < 16; i++) sum += line[i] * C[i];
  end
```

![The filter as in the formula](images/fir_direct.svg)

*Fig. 2. 16 multiplications and one big sum between two registers.*

All registers have an asynchronous reset, as in many ASIC projects.

**Guess first:** what does Vivado do with the 16 multiplications and with the sum? Will it reach 500 MHz?

1. Set `fir_asic` as top. The clock is still the one from `clk.xdc`, with 500 MHz.
2. Click **Run Implementation**, and look at *Design Runs*.
3. Open the implemented design, and click **Report Timing Summary**, **OK**. Click the blue number next to *Worst Negative Slack*. You get a list of the slowest paths.

![The slowest path of the first filter](images/asic_path.png)

*Fig. 3. The slowest path goes through 35 levels of logic and needs 16.4 ns.*

The slack is about -14.4 ns. The path needs 16.4 ns instead of 2 ns, so this filter works only up to about **61 MHz**.

Why? Vivado takes one DSP for each tap, and it uses the adder in the DSP for the sum. But then the signal has to go through all DSPs, one after the other, in a single cycle.

On an ASIC, the synthesis would build a good adder tree and choose bigger gates for the slow path. Here the parts are fixed. Only you can change the shape.

## Step 2: the filter for an FPGA

You know from session 6 what a DSP can do: multiply, add the result of the DSP below, and keep everything in registers. A filter is exactly this, 16 times. So give each tap one DSP, and let the sum move from one to the next:

![The filter with a moving sum](images/fir_systolic.svg)

*Fig. 4. Each tap adds its product, and hands the sum to the next one in the next cycle.*

There is a trick in it. The sum moves on by one tap in each cycle. If `x` also moves by one tap in each cycle, the sum always meets the same `x`, and that is wrong. So `x` has to be slower than the sum. It goes through **two** registers in each tap.

```systemverilog
  always_ff @(posedge clk)
    for (int i = 0; i < 16; i++) begin
      a[i] <= (i == 0) ? x : b[i-1];
      b[i] <= a[i];
      m[i] <= a[i] * C[i];
      p[i] <= (i == 0) ? m[i] : p[i-1] + m[i];
    end
```

There is no reset. After 32 cycles, all old numbers are gone.

1. Set `fir_fpga` as top and click **Run Implementation**.

![The result of the second filter](images/fpga_runs.png)

*Fig. 5. 16 DSPs, no LUTs and no flip-flops.*

Scroll to the left to see WNS: it is 0.737 ns, so this version works at 500 MHz.

2. Open the implemented design. In the window *Netlist*, open **Leaf Cells** and select `p_reg[0]` to `p_reg[15]` (click the first one, then the last one with Shift). In the window *Device*, click **Auto-fit Selection**.

![The filter on the chip](images/fpga_device.png)

*Fig. 6. The 16 DSPs (white) stand in one column, one above the other.*

Between two DSPs in a column there are special wires, only for this purpose. They are very short, and they don't use the normal wires of the chip.

## Step 3: compare

| | `fir_asic` | `fir_fpga` |
|---|---|---|
| LUTs | 18 | 0 |
| Flip-flops | 257 | 0 |
| DSPs | 16 | 16 |
| Slack at 500 MHz | -14.4 ns | 0.7 ns |
| Works up to | about 61 MHz | more than 500 MHz |
| Results in each cycle | 1 | 1 |
| Result comes after | 2 cycles, at 61 MHz 33 ns | 18 cycles, at 500 MHz 36 ns |

Look at the last line. The second filter needs 16 cycles more, but they are short, so the time is nearly the same. And it finishes 500 million results in a second and not 61 million.

This is the most important idea of part B: **more registers cost almost nothing on an FPGA, and they make it fast.** Every LUT has its flip-flops next to it, and every DSP has its registers inside. They are there, if you use them or not.

## When something goes wrong

| You see | Reason | What to do |
|---|---|---|
| the filter is correct with constant numbers, but wrong with random ones | `x` and the sum move at the same speed | two registers for `x` in each tap |
| 16 DSPs, but also hundreds of flip-flops | there is an asynchronous reset | remove the reset |
| the sum is wrong for big numbers | the sum has too few bits | 16 products with 32 bits need 36 bits |
| the slack is negative after the synthesis, but the column says nothing after a new run | the run is out of date | run the implementation again |

## Exercise: the same filter with 8 DSPs

**What to do.** The weights are the same from both ends: `C[0] = C[15]`, `C[1] = C[14]`, and so on. So you can add two inputs first and multiply only once:

```text
C[0] * x[0] + C[15] * x[15]  =  C[0] * (x[0] + x[15])
```

A DSP has an adder in front of the multiplier. Write `fir_half`, which gives the same results with only 8 DSPs.

| Signal | Bits | Meaning |
|---|---|---|
| `x` | 16, signed | a new number in each cycle |
| `y` | 36, signed | the result, **11 cycles** after its newest input |

**Rules.**

- 8 DSPs, and it works at 500 MHz.
- A new result in each cycle, as before.

**Before you write**, draw three taps on paper, as in Fig. 4. Put a line of 16 registers for `x` next to them. The sum reaches tap `i` exactly `i` cycles after tap 0. In this time, all numbers in the line have moved on by `i` places. Which two places must tap `i` read?

**File:** `labs/08_filter/ex/fir_half.sv`

**Run:** simulate it with `labs/08_filter/ex/tb_half.sv`. Then set `fir_half` as top and run the implementation.

**Done when** the testbench says `RESULT: PASS`, *Design Runs* shows 8 DSPs, and WNS is positive.

<details>
<summary>Hint 1</summary>

For tap 0: `line[0]` and `line[15]`. Tap 1 needs the partners `C[1]` and `C[14]`, so `x[1]` and `x[14]`. But it looks one cycle later. Then they are at the places 2 and 15.

</details>

<details>
<summary>Hint 2</summary>

Tap `i` needs `line[2*i]` and always `line[15]`. The registers are: the sum of the two, then the product, then the moving sum.

</details>

<details>
<summary>Solution</summary>

```systemverilog
module fir_half (
  input  logic               clk,
  input  logic signed [15:0] x,
  output logic signed [35:0] y
);
  // the first half of the numbers; the second half is the same, from the other end
  localparam logic signed [15:0] C [8] = '{-65, -189, -372, -229, 844, 3055, 5739, 7601};

  logic signed [15:0] line [16];         // x from 1 to 16 cycles ago
  logic signed [16:0] s [8];
  logic signed [32:0] m [8];
  logic signed [35:0] p [8];

  always_ff @(posedge clk) begin
    line[0] <= x;
    for (int i = 1; i < 16; i++) line[i] <= line[i-1];
    for (int i = 0; i < 8; i++) begin
      s[i] <= line[2*i] + line[15];
      m[i] <= s[i] * C[i];
      p[i] <= (i == 0) ? m[i] : p[i-1] + m[i];
    end
  end

  assign y = p[7];
endmodule
```

The result: 8 DSPs, 8 LUTs, 16 flip-flops, and WNS is 0.408 ns. The LUTs are SRLs from session 5. They hold a part of the line, because the line has no reset.

</details>

## What to remember

- Code can be correct and still have the wrong shape for the chip.
- One DSP for each tap, and a sum that moves from one to the next: this shape is used for filters and also for neural networks.
- If the sum gets a register in each tap, `x` needs two.
- More cycles don't mean slower. Count the results in each second.

This was part B. In part C, which starts with [session 9](../03_timing_and_debug/09_timing_reports.md), you learn to read the timing reports, to find the slow path in any design, and to repair it.
