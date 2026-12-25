# Session 7: memories

Most real designs need to remember a lot: one line of a picture, the weights of a neural network, a second of sound. Flip-flops are too expensive for this. After this session you can write memories that go into the right blocks of the chip, and you know the small mistakes that turn a memory into thousands of LUTs.

> **Before you start:** you need the project `fit` from sessions [5](05_code_to_luts.md) and [6](06_dsp.md), with the option `-mode out_of_context`. No board is needed. The files are in `labs/07_memory`.

## Three kinds of memory

| | LUTRAM | Block RAM (BRAM) | UltraRAM (URAM) |
|---|---|---|---|
| Where | in the LUTs of half of the slices | own blocks | own blocks |
| Size of one | 64 bits for each LUT | 36 Kbit, also usable as two halves with 18 Kbit | 288 Kbit |
| Shape of one | any width | from 32768 x 1 to 512 x 72 | always 4096 x 72 |
| On our chip | 57600 LUTs, about 3.5 Mbit | 144, together about 5 Mbit | 64, together 18 Mbit |
| Read | at once, or with a clock | only with a clock | only with a clock |
| Can start with values from a file | yes | yes | no |

You don't have to choose a block by hand. You write a memory in SystemVerilog, and Vivado takes the block that fits. But it looks at *how* you write it, and above all at how you read.

## Step 1: two ways to read

Look at `ram_async.sv` and `ram_sync.sv`. Both have 1024 numbers with 8 bits, one port for writing and one for reading. Only the read is different.

```systemverilog
  assign rdata = mem[raddr];          // ram_async: outside of the always_ff
```

```systemverilog
  always_ff @(posedge clk) begin
    if (we) mem[waddr] <= wdata;
    rdata <= mem[raddr];              // ram_sync: inside of the always_ff
  end
```

![Asynchronous and synchronous read](images/read.svg)

*Fig. 1. With a synchronous read, the data comes after the next clock edge.*

See it in a simulation:

1. Add `ram_async.sv`, `ram_sync.sv`, `ram_rst.sv` and `ram_ultra.sv` as design sources, and `tb_ram.sv` as a simulation source.
2. In *Simulation Sources*, set `tb_ram` as top. Click **Run Simulation**, **Run Behavioral Simulation**.
3. Click **Run All** (F3) in the toolbar, and look at the end of the *Tcl Console*. It must say `RESULT: PASS`.
4. Vivado opens the file with `$finish`. Go back to the tab of the wave window (*Untitled 1*), and click **Zoom Fit**. The reads start at about 10.3 us. Click there, and then click **Zoom In** until you can read the values. Compare `r_async` with `r_sync`.

![Both memories in the simulation](images/wave.png)

*Fig. 2. `r_async` changes together with `raddr`. `r_sync` has the same values, but only after the next rising edge.*

## Step 2: the same memory in hardware

**Guess first:** 1024 x 8 bits = 8192 bits. How many LUTs do you need, if one LUT holds 64 bits?

1. Set `ram_async` as top in *Design Sources*, and run the synthesis. Look at the columns **LUT** and **BRAM** in *Design Runs*.
2. Do the same with `ram_sync`.
3. Open the synthesized design of `ram_sync`, and look at the schematic.

![The memory is one block RAM](images/sync.png)

*Fig. 3. The whole memory is one block. `RAMB18E2` is half of a BRAM, so Vivado counts it as 0.5.*

| | LUTs | BRAMs |
|---|---|---|
| `ram_async` | 208 | 0 |
| `ram_sync` | 0 | 0.5 |

A BRAM has a register at its address input, and you can't switch it off. So it can't answer in the same cycle, and with an asynchronous read Vivado has no choice: it must take LUTs. 160 LUTs hold the data (128 would be enough for the bits, but separate addresses for reading and writing cost some extra), and 48 choose between them. That is the big multiplexer from session 5 again.

> **The rule:** read a memory inside `always_ff @(posedge clk)`, and plan the one cycle that it takes.

## Step 3: big and small

Change `DEPTH` in `ram_sync.sv` and `ram_async.sv`, and make the table yourself for two or three lines:

| Numbers with 8 bits | asynchronous read | synchronous read |
|---|---|---|
| 32 | 8 LUTs | 8 LUTs |
| 64 | 10 LUTs | 10 LUTs |
| 256 | 52 LUTs | 52 LUTs |
| 512 | 104 LUTs | 0.5 BRAM |
| 2048 | 424 LUTs | 0.5 BRAM |
| 4096 | 845 LUTs | 1 BRAM |
| 8192 | | 2 BRAMs |

For a small memory Vivado takes LUTs, also when the read is synchronous. A whole BRAM for 256 bits would be a waste.

The width counts too. One BRAM can give you at most 72 bits in each cycle:

| Shape | Bits | BRAMs |
|---|---|---|
| 2048 x 8 | 16 K | 0.5 |
| 512 x 36 | 18 K | 0.5 |
| 512 x 72 | 36 K | 1 |
| 1024 x 72 | 72 K | 2 |

If you want another block, say so with an attribute: `"distributed"` for LUTs, `"block"` or `"ultra"`.

```systemverilog
(* ram_style = "ultra" *) logic [W-1:0] mem [DEPTH];
```

`ram_ultra.sv` has 16384 numbers with 64 bits, that is 1 Mbit. With the attribute it needs 4 URAMs. Without it, it takes 28.5 BRAMs, a fifth of all that we have. So for big memories, think of URAM.

## Step 4: the mistake with the reset

In the RTL course you learned to reset your registers. `ram_rst.sv` does it with the memory:

```systemverilog
    if (!rst_n) begin
      for (int i = 0; i < DEPTH; i++) mem[i] <= 0;
      rdata <= 0;
    end else begin
```

**Guess first:** what does Vivado do with this loop?

1. Set `ram_rst` as top, run the synthesis, and look at *Design Runs*. It takes longer than before.

![The memory with a reset](images/rst_runs.png)

*Fig. 4. 8200 flip-flops for a memory that fits into half a BRAM.*

The loop wants to clear all 1024 numbers in one clock cycle. No memory can do this, because it has only one or two ports. So every bit becomes a flip-flop: 8200 flip-flops and 3293 LUTs, 2.8 % of the whole chip for 1 KB.

A memory in an FPGA needs no reset. After the bitstream is loaded, it contains 0, or the values from your file. If you really have to clear it later, write zeros with a counter, one address in each cycle.

## Step 5: start with values from a file

A memory that nobody writes is a **ROM**. Its content comes from a file and is a part of the bitstream. `rom.sv` contains one period of a sine wave:

```systemverilog
  logic signed [7:0] mem [1024];

  initial $readmemh("sine.mem", mem);

  always_ff @(posedge clk) data <= mem[addr];
```

On an ASIC, an `initial` block does nothing. On an FPGA, `$readmemh` in an `initial` block really works, in the simulation and in hardware.

1. Add `rom.sv` **and** `sine.mem` as design sources, and `tb_rom.sv` as a simulation source. Set `tb_rom` as top of the simulation.
2. Run the simulation, and click **Run All**.
3. Click `data` in the wave window with the right mouse button. Choose **Radix**, **Signed Decimal**, and then **Waveform Style**, **Analog**. Then click **Zoom Fit**.

![The sine wave from the ROM](images/sine.png)

*Fig. 5. The numbers from the file.*

4. Set `rom` as top of the design and run the synthesis. It needs 0.5 BRAM.

This is how the weights of the neural network get into the FPGA in part E.

## When something goes wrong

| You see | Reason | What to do |
|---|---|---|
| hundreds of LUTs and no BRAM | asynchronous read, or the memory is small | read inside `always_ff` |
| thousands of flip-flops, and the synthesis takes long | a reset for the memory, or more than two addresses in one cycle | remove the reset; use only one write and one read |
| all data is `X` in the simulation, or the synthesis warns that it can't open the `.mem` file | the file isn't in the project | add it as a design source |
| all results are one step late | the synchronous read takes one cycle | delay the other signals by one cycle too |

## Exercises

### Exercise 1: choose the memory (on paper)

**What to do.** Which kind of memory would you take, and how many blocks?

| | Memory |
|---|---|
| a | 16 numbers with 32 bits, the registers of a small processor |
| b | one line of a full HD picture, 1920 pixels with 24 bits |
| c | a whole picture with 1920 x 1080 pixels and 24 bits |
| d | 1000 weights with 8 bits that never change |

**Done when** you have an answer for each line, with a reason.

<details>
<summary>Solution</summary>

- **a:** LUTRAM. 512 bits are too few for a BRAM.
- **b:** BRAM. The shape 2048 x 24 needs 48 Kbit, so 1.5 BRAMs: one with 2048 x 18 and a half one with 2048 x 9.
- **c:** 1920 x 1080 x 24 = 49.8 Mbit. All BRAMs and URAMs together have only 23 Mbit. It has to go into the DDR memory of the board, and only a few lines are in the FPGA at the same time.
- **d:** half a BRAM with values from a file. URAM can't start with values.

</details>

### Exercise 2: a very long delay line

**What to do.** In session 5, a delay line without a reset needed one LUT for 32 cycles and 1 bit. Now you need a delay of 1920 cycles for 8-bit numbers, one line of a full HD picture. With SRLs that would be 480 LUTs. Write `delay_ram`, which does it with half a BRAM.

| Signal | Bits | Meaning |
|---|---|---|
| `d` | 8 | a new number in each cycle |
| `q` | 8 | the number from `N` cycles ago, exactly as in a shift register with `N` stages |

**Rules.**

- One memory and one counter. No number is ever moved.
- During the first `N` cycles after the reset, `q` can have any value.

**Before you write**, think of 1920 mailboxes in a circle. In each cycle you go to the next box, take the old letter out, and put a new one in. How old is the letter when you come back? And how many cycles does the read take?

**File:** `labs/07_memory/ex/delay_ram.sv`

**Run:** simulate it with `labs/07_memory/ex/tb_delay_ram.sv`. Then set `delay_ram` as top and run the synthesis.

**Done when** the testbench says `RESULT: PASS`, and *Design Runs* shows 0.5 BRAM and not more than 20 LUTs.

<details>
<summary>Hint 1</summary>

One address is enough, for reading and writing. Because of `<=`, the read still gets the old number.

</details>

<details>
<summary>Hint 2</summary>

If the testbench says that you are one cycle late: the synchronous read is already one of the N cycles. So the circle needs only N - 1 boxes.

</details>

<details>
<summary>Solution</summary>

```systemverilog
module delay_ram #(
  parameter N = 1920
) (
  input  logic       clk, rst_n,
  input  logic [7:0] d,
  output logic [7:0] q
);
  logic [7:0]           mem [N-1];
  logic [$clog2(N)-1:0] pos;

  always_ff @(posedge clk)
    if (!rst_n || pos == N - 2) pos <= 0;
    else                        pos <= pos + 1;

  always_ff @(posedge clk) begin
    q        <= mem[pos];           // the old number, from N-1 cycles ago
    mem[pos] <= d;                  // the new one takes its place
  end
endmodule
```

The result: 0.5 BRAM, 10 LUTs and 11 flip-flops. The reset is only for the counter. Such a memory is called a **ring buffer** or, in picture processing, a **line buffer**.

</details>

## What to remember

- Read with a clock, and never reset the memory itself.
- Small memories go into LUTs, normal ones into BRAMs with 36 Kbit, and big ones into URAMs with 288 Kbit.
- `$readmemh` in an `initial` block fills a BRAM, also in hardware.
- Don't move data. Move the address.

In [session 8](08_filter.md) you put the last three sessions together and make a filter 8 times faster.
