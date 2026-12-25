# Session 13: give your circuit numbers from Python

Until now, your circuits were alone on the chip. The processor only loaded them. In this session a line of Python writes two numbers into your circuit, starts it, and reads the result.

> **Before you start:** you need the board, as in [session 3](../01_getting_started/03_the_board.md). The files are in `labs/13_axi_lite`. The circuit is `gcd.sv` from the RTL course: it finds the greatest common divisor of two numbers by subtracting the smaller one from the larger one, again and again.

## Your circuit as a piece of memory

A processor knows only two ways to talk to the world around it: write a number to an address, and read a number from an address. Most addresses belong to the DDR memory. But the chip can give some of them to your circuit.

![The addresses of the processor](images/map.svg)

*Fig. 1. For the processor, your circuit is four numbers at a certain address.*

We call these numbers **registers**. Ours are:

| Address | Name | What it does |
|---|---|---|
| base + `0x00` | control | write 1 to start. When you read it, 1 means "finished" |
| base + `0x04` | a | the first number |
| base + `0x08` | b | the second number |
| base + `0x0C` | result | only for reading |

The steps are 4 apart because each register has 32 bits, which is 4 bytes, and addresses count bytes.

## AXI-Lite: the rules for the conversation

The ARM side talks **AXI**, a standard that almost every block on this chip understands. **AXI-Lite** is its simple form: one number at a time. It consists of five channels, and each of them is a valid/ready handshake as you know it from the RTL course: a value goes over in a cycle in which `valid` and `ready` are both 1.

![Five channels](images/lite.svg)

*Fig. 2. Three channels for writing, two for reading.*

Why does a write need an answer? The processor may go on only when the number has arrived. Otherwise it could read the result before the start has reached the circuit.

![A write on the wires](images/writewave.svg)

*Fig. 3. The address may come before the data. Our circuit waits until both are there.*

## Step 1: read the code

Open `gcd_axi.sv`. The writing part is short:

```systemverilog
  assign write   = awvalid && wvalid && !bvalid;
  assign awready = write;
  assign wready  = write;
```

We take address and data in the same cycle, and only when the last answer has been collected. Then `awaddr[5:2]` says which register it is. The two lowest bits are always 0, so nobody needs them.

`start` is 1 for a single cycle. `finished` goes to 0 with the start and to 1 when `done` comes, and it stays there. **Guess first:** why can't the processor simply read `done`?

`done` is 1 for one cycle of 10 ns. The processor needs several microseconds to read a register from Python. It would miss it almost every time. This is a rule for all registers: a short event must be kept until somebody has seen it.

`gcd_top.v` only gives the wires their official names, such as `s_axi_awaddr`. It is a Verilog file (`.v`), because the block design of Vivado doesn't accept a SystemVerilog file as a block. The files inside may be SystemVerilog.

## Step 2: simulate

1. Make a new project with the name `gcd` in your folder `work`. Choose the KV260 board, as in session 1.
2. Add `gcd.sv`, `gcd_axi.sv` and `gcd_top.v` as design sources, and `tb_gcd_axi.sv` as a simulation source.
3. Run the behavioral simulation, then **Run All**.

```text
RESULT: PASS
```

The testbench does what the processor will do. It also makes random pauses between address, data and answer. Real processors do this too.

## Step 3: the block design

In session 2 the block design had one block. Now it gets your circuit too, and Vivado draws the wires.

1. Click **Create Block Design** and take the name `system`.
2. Click the plus, add **Zynq UltraScale+ MPSoC**, and click **Run Block Automation**, as in session 2.
3. Double-click the block. Under *PS-PL Configuration*, *PS-PL Interfaces*, *Master Interface*, leave the tick at **AXI HPM0 FPD** and remove the one at **AXI HPM1 FPD**. One connection is enough. Click **OK**.

   ![One interface stays on](images/gcd_ps.png)

4. Click on an empty place of the diagram with the right mouse button and choose **Add Module**. The list shows the modules of your project that can be a block. Choose `gcd_top` and click **OK**.

   ![Your module in the list](images/gcd_module.png)

5. The block has the name `gcd_top_0`. Click it, and change *Name* in the window **Block Properties** to `gcd`. We will use this name in Python.

   ![The new block and its name](images/gcd_block.png)

   Vivado has seen the names `s_axi_...` and put all 17 wires into one plug.

6. Click **Run Connection Automation** in the green line. Tick **All Automation** and click **OK**.

   ![Vivado makes the connections](images/gcd_auto.png)

7. Click **Regenerate Layout** (the circle with the arrow) and then **Validate Design**.

   ![The finished system](images/gcd_bd.png)

   *Fig. 4. Two blocks have come from Vivado. One makes the reset. The other one, AXI Interconnect, looks at each address and brings it to the right block.*

8. Open the tab **Address Editor** next to *Diagram*.

   ![The address of your circuit](images/gcd_address.png)

   *Fig. 5. Your circuit starts at address `0xA000_0000` and has 4 KB.*

9. Save. In *Sources*, right-click `system` and choose **Create HDL Wrapper**, then **OK**.
10. This time we don't need a `top.sv` of our own. Right-click `system_wrapper` and choose **Set as Top**.
11. Click **Generate Bitstream**. It takes longer than before, because the blocks from Vivado have to be synthesized too: about 5 to 10 minutes.

## Step 4: talk to it

1. Copy two files and give them the same name, as in session 3:

   | From `work/gcd` | New name |
   |---|---|
   | `gcd.runs/impl_1/system_wrapper.bit` | `gcd.bit` |
   | `gcd.gen/sources_1/bd/system/hw_handoff/system.hwh` | `gcd.hwh` |

2. Upload them into a new folder `gcd` in Jupyter, and make a notebook there. The first cell:

   ```python
   from pynq import Overlay
   ol = Overlay('gcd.bit')
   ol.ip_dict.keys()
   ```

   The result contains `'gcd'`, and also the processor system. (We have called ours `ps`, so our pictures show this name. Yours is `zynq_ultra_ps_e_0`.) PYNQ has read the `.hwh` file, and it knows your block and its address.

3. Now do by hand what the testbench did:

   ```python
   g = ol.gcd
   g.write(0x04, 48)
   g.write(0x08, 36)
   g.write(0x00, 1)
   print(g.read(0x00), g.read(0x0C))
   ```

   You get `1 12`: finished, and the result is 12.

4. Put it into a function and compare it with Python 1000 times:

   ```python
   import math, random

   def gcd(a, b):
       g.write(0x04, a)
       g.write(0x08, b)
       g.write(0x00, 1)
       while g.read(0x00) == 0:
           pass
       return g.read(0x0C)

   errors = 0
   for i in range(1000):
       a, b = random.randint(1, 65535), random.randint(1, 65535)
       if gcd(a, b) != math.gcd(a, b):
           errors += 1
   print(errors, 'errors')
   ```

![The circuit answers](images/gcd_run.png)

*Fig. 6. In our notebook.*

## Step 5: is it fast?

**Guess first:** the circuit needs 5 cycles for 48 and 36. That is 50 ns. How long does the call `gcd(48, 36)` take?

```python
%timeit gcd(48, 36)
%timeit math.gcd(48, 36)
%timeit g.read(0x00)
```

| | Time on our board |
|---|---|
| the circuit alone | 0.05 us |
| `g.read(0x00)`, one register | 7.4 us |
| `gcd(48, 36)` with the circuit | 41 us |
| `math.gcd` in Python | 0.8 us |

The circuit is fast, but the conversation isn't. Each call reads or writes five registers, and Python needs 7 to 8 us for each. Only a small part of this is spent on the wires. The rest is Python itself.

So AXI-Lite is right for a few numbers: settings, a start, a status. It is wrong for a picture with a million pixels. For that you need the stream in the next session.

## When something goes wrong

| You see | Reason | What to do |
|---|---|---|
| your module isn't in the list of *Add Module* | the top file is a `.sv` file, or it has an error | use a `.v` file as the outer shell, and look at *Messages* |
| no plug `s_axi`, but 17 single wires | a name is wrong | all names must start with the same word and end as in the standard, for example `s_axi_awvalid` |
| `AttributeError` for `ol.gcd` | the block has another name | print `ol.ip_dict.keys()` |
| the board freezes when you read | the circuit never answers. The processor waits forever for `rvalid` | pull the plug. Simulate the case that you have used |
| the loop in Python never ends | one of the numbers is 0. Then the circuit subtracts 0 forever | **Kernel > Interrupt**, and load the design again with `ol.download()`. `gcd.sv` says that 0 isn't allowed |
| the new register always gives 0, although the simulation passes | the block design still has the old version of your module | **Refresh Changed Modules**, see exercise 2 |
| always the old result | you don't wait for "finished" | read the control register in a loop |

> **Take the freeze seriously.** A normal Python program with an error stops with a message. A read from a circuit that doesn't answer stops the whole processor, and Linux with it. That is why the testbench checks the handshakes, and not only the result.

## Exercises

### Exercise 1: addresses (on paper)

**What to do.** Answer without the board.

1. A circuit has 10 registers with 32 bits. Which address has the last one, if the first one is at `0x00`?
2. `gcd_axi` has 6 address bits. What do you get if you read `base + 0x40`? Look at the code.
3. Somebody writes `a`, `b` and the start, and reads the result at once, without waiting. For which numbers does it still work?

**Done when** you have an answer for all three.

<details>
<summary>Solution</summary>

1. 9 x 4 = 36, which is `0x24`.
2. The same as at `0x00`. The circuit only sees the lowest 6 bits, and `0x40` is `100_0000` in binary, so all six are 0. The registers repeat every 64 bytes.
3. For most of them. A read from Python takes about 7 us, or 700 cycles. If the calculation takes fewer cycles, the result is there in time. With 65535 and 1 it needs more than 65,000 cycles, and you get a wrong number. An error that comes only with some numbers is the worst kind, so always wait.

</details>

### Exercise 2: count the cycles

**What to build.** A new register at `0x10` that says how many clock cycles the last calculation took. It counts the cycles in which `busy` of the module `gcd` is 1.

| a | b | Register `0x10` |
|---|---|---|
| 5 | 5 | 2 |
| 48 | 36 | 5 |
| 1000 | 1 | 1001 |

**Rules.**

- It starts at 0 for each calculation, and keeps its value until the next one.
- The other registers don't change.

**Before you write**, look at how `gcd` is connected in `gcd_axi.sv`. What happens to `busy` now?

**File:** `labs/13_axi_lite/gcd_axi.sv`

**Run:**

1. Add `tb_cycles.sv` from `labs/13_axi_lite/ex` as a simulation source, set it as top there, and simulate with **Run All**.
2. When it passes, open the block design. It keeps its own copy of your module, and this copy is still the old one! Click **Refresh Changed Modules** in the yellow line at the top of the diagram. If there is no yellow line, type `update_module_reference [get_ips *gcd*]` in the Tcl Console.
3. Save, generate the bitstream again, copy both files to the board, and read the register from Python.

**Done when** you see `RESULT: PASS`, and `tb_gcd_axi` still passes too.

<details>
<summary>Hint</summary>

You need three things: a wire for `busy`, a counter that `start` sets to 0, and a new line in the `case` for reading.

</details>

<details>
<summary>Solution</summary>

```systemverilog
  logic        busy;
  logic [31:0] cycles;

  gcd gcd (.clk, .rst_n, .start, .a, .b, .busy, .done, .result);

  always_ff @(posedge clk)
    if (!rst_n || start) cycles <= 0;
    else if (busy)       cycles <= cycles + 1;
```

And in the `case` of the reading part:

```systemverilog
        4: rdata <= cycles;
```

A counter like this costs 32 flip-flops and tells you what really happens on the chip, without Python in between. We will use this trick again in session 18.

</details>

### Exercise 3: when is the circuit faster than Python?

**What to do.** Measure how long `gcd(a, 1)` takes for `a` = 10, 1000, 10000 and 65535, and draw the points on paper, with a line through them. This circuit needs one cycle for each subtraction.

**Rules.** Take the average of 200 calls for each number (`%timeit` does this for you).

**Run:** in your notebook.

**Done when** you can say how much of the time is the conversation, and how much is the calculation, for each of the four numbers.

<details>
<summary>Solution</summary>

On our board, `gcd(48, 36)` takes 41 us and `gcd(65535, 1)` takes 702 us. The calculation of the second one needs 65,536 cycles, or 655 us. So the conversation always costs about 40 to 45 us, and each 1000 subtractions add 10 us.

Python's own `math.gcd` needs 1 to 2 us at most, because it uses a better method with divisions. A circuit is worth it when it has a lot of work for each number that it gets. This one hasn't.

</details>

## What to remember

- For the processor, a circuit is a piece of memory. Registers are 4 bytes apart.
- AXI-Lite has five channels, and each one is a valid/ready handshake.
- Short events must be stored until the processor reads them.
- One register access from Python costs about 7 us. Use registers for settings, not for data.

In [session 14](14_axi_stream.md) the data flows without addresses, one word in each cycle.
