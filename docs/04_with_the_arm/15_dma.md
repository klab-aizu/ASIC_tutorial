# Session 15: a picture through the circuit

In session 14 a testbench sent the pixels. Now they come from the memory of the ARM, and the result goes back there. You take the fog out of a photo with your own circuit.

> **Before you start:** you need the board, and you should have done [session 13](13_axi_lite.md) and [session 14](14_axi_stream.md). The files are in `labs/15_dma`.

## Who carries the pixels?

Python could read each pixel from the memory and write it to a register. You know how long that takes. A better way is a block that does nothing but carry data: the **DMA** (direct memory access). You tell it where the data is and how long it is, and it fetches everything alone. Meanwhile the processor can do other things.

![The way of a picture](images/dma.svg)

*Fig. 1. Python only gives orders. The pixels never go through Python.*

The DMA has two halves that work at the same time:

- **MM2S** (memory-mapped to stream) reads from the memory and makes a stream.
- **S2MM** (stream to memory-mapped) takes a stream and writes it into the memory.

You will meet these two names in the settings and in error messages.

## New files

| File | What it does |
|---|---|
| `axil_regs.sv` | the AXI-Lite part of session 13, but for any number of registers |
| `bright_axi.sv` | `bright` from session 14 with registers for `gain` and `offset`, and a counter for the words |
| `bright_top.v` | the names of the standard, for the block design |

From now on we use `axil_regs` in every design. Registers from `0x00` are written by the processor. Registers from `0x40` come from the circuit:

| Address | Register |
|---|---|
| `0x00` | gain, 16 means 1.0 |
| `0x04` | offset, -255 to 255 |
| `0x40` | the number of words that have gone through |

## Step 1: simulate

1. Make a new project `bright` with the KV260 board.
2. Add `bright.sv` from `labs/14_axi_stream`, and `axil_regs.sv`, `bright_axi.sv` and `bright_top.v` from `labs/15_dma` as design sources.
3. Add `tb_bright_axi.sv` as a simulation source, and run it with **Run All**. You should see `RESULT: PASS`.

## Step 2: the ARM side

1. Create a block design `system`, add the **Zynq UltraScale+ MPSoC**, and click **Run Block Automation**.
2. Double-click the block and go to *PS-PL Configuration*, *PS-PL Interfaces*.
3. Under *Master Interface*, remove the tick at **AXI HPM1 FPD**, as in session 13.
4. Open *Slave Interface* and then *AXI HP*. Tick **AXI HP0 FPD** and click **OK**.

   ![Two kinds of interfaces](images/dma_ps.png)

The words *master* and *slave* are seen from the ARM. At HPM0 the ARM gives orders, and your circuit obeys. At HP0 it is the other way round: here the DMA asks, and the memory answers.

## Step 3: the DMA

1. Click the plus and add **AXI Direct Memory Access**.
2. Double-click it and change these settings:

   | Setting | New value | Why |
   |---|---|---|
   | Enable Scatter Gather Engine | no tick | we send one block of memory at a time, so the simple mode is enough |
   | Width of Buffer Length Register | 26 | the length of a transfer is a number with this many bits. 26 bits are enough for 64 MB. With the 14 bits that Vivado takes, the end is at 16 KB |

   ![The settings of the DMA](images/dma_settings.png)

3. Click **OK**, and change the name of the block to `dma` in **Block Properties**.

> The second setting is the classic trap. With 14 bits a small test works, and the first real photo doesn't.

## Step 4: your circuit, and the wires

1. Right-click an empty place, choose **Add Module**, and take `bright_top`. Change its name to `my`.
2. Two connections you have to make yourself, because only you know the way of the pixels. Move the mouse over the plug `M_AXIS_MM2S` of the DMA until it becomes a pencil, press the button, and pull the line to `s_axis` of `my`.
3. In the same way, connect `m_axis` of `my` with `S_AXIS_S2MM` of the DMA.

   ![The two streams](images/dma_streams.png)

   *Fig. 2. Out of the DMA, through your circuit, and back.*

4. Click **Run Connection Automation**, tick **All Automation**, and click **OK**.
5. The green line is still there, because one more connection has become possible. Click **Run Connection Automation** again, tick everything, and click **OK**. Repeat this until the line is gone.
6. Click **Regenerate Layout** and **Validate Design**.

   ![The finished system](images/dma_bd.png)

   *Fig. 3. The registers are connected through the AXI Interconnect, and the two halves of the DMA go through the AXI SmartConnect to the memory.*

7. Save, make the wrapper, and set `system_wrapper` as top, as in session 13. Then click **Generate Bitstream**.

## Step 5: test it with numbers

Take `system_wrapper.bit` and `system.hwh` to the board, and name them `bright.bit` and `bright.hwh`. Make a folder `bright` with a new notebook.

```python
from pynq import Overlay, allocate
import numpy as np
ol = Overlay('bright.bit')
dma, my = ol.dma, ol.my
```

Now two pieces of memory, one for the pixels and one for the result:

```python
a = allocate(16, np.uint8)
b = allocate(16, np.uint8)
a[:] = range(0, 160, 10)
```

Why not a normal NumPy array? Linux cuts the memory into pages of 4 KB and puts them wherever there is room. A program doesn't notice this, but the DMA would run into foreign pages. `allocate` gives you one piece without gaps, and it knows its real address: look at `hex(a.physical_address)`. Otherwise you use it like any array.

```python
def run(a, b):
    dma.recvchannel.transfer(b)
    dma.sendchannel.transfer(a)
    dma.sendchannel.wait()
    dma.recvchannel.wait()

my.write(0x00, 24)
my.write(0x04, -30 & 0xFFFFFFFF)
run(a, b)
print(a)
print(b)
```

![Sixteen pixels](images/bright_small.png)

Check one of them by hand: 100 x 24 / 16 - 30 = 120.

`transfer` only starts the DMA. `wait` waits until it is ready. We start the receiver first, so that it is ready when the first pixel comes.

A register can't hold a minus sign, only 32 bits. `-30 & 0xFFFFFFFF` makes the 32 bits that `-30` has in two's complement, and the circuit takes the lowest nine of them.

## Step 6: a real photo

You can upload a photo of your own. We take one that is already on the board, because it came with Jupyter:

```python
from PIL import Image
import glob
name = glob.glob('/usr/local/share/pynq-venv/lib/python3*/site-packages/**/zenmode/images/back3.jpg', recursive=True)[0]
photo = np.array(Image.open(name).convert('L'))
print(photo.shape, photo.min(), photo.max())
Image.fromarray(photo)
```

`convert('L')` makes it black and white, with one byte for each pixel. It shows trees in the fog. There is hardly any contrast: all pixels lie between 117 and 227.

**Guess first:** which gain and which offset would you take to get rid of the fog?

```python
a = allocate(photo.shape, np.uint8)
b = allocate(photo.shape, np.uint8)
a[:] = photo
my.write(0x00, 36)
my.write(0x04, -255 & 0xFFFFFFFF)
run(a, b)
Image.fromarray(np.array(b))
```

![Before and after](images/fog.png)

*Fig. 4. Left: the photo. Right: the same photo after one trip through your circuit.*

Is each pixel right? Let NumPy calculate the same and compare:

```python
want = np.clip(photo.astype(np.int32) * 36 // 16 - 255, 0, 255)
print((b == want).all(), my.read(0x40))
```

You should see `True`. The second number is how many words have gone through your circuit since you loaded it.

## When something goes wrong

| You see | Reason | What to do |
|---|---|---|
| `recvchannel.wait()` never comes back | the circuit gave fewer words than the DMA wants, or `tlast` never came | click **Kernel > Interrupt**. Compare the two sizes, and look at `last` in the simulation |
| `ValueError` about the size of the transfer | the buffer is longer than the DMA allows | set *Width of Buffer Length Register* to 26 |
| the program works once and then stops | after an error the DMA is stuck | load the design again with `ol.download()` |
| the result is old, or partly old | the processor keeps a copy of the memory in its cache | use `transfer` and `wait` for each run. They take care of the cache. If you write to `a` while the DMA works, nothing protects you |
| `RuntimeError: DMA channel not idle` | the last transfer isn't finished | call `wait()` before the next `transfer()` |
| the board hangs at `my.write` | the block has no clock, or no address | look at the clock pins in the block design, and at the *Address Editor* |

## Exercises

### Exercise 1: let Python find the numbers

**What to build.** A Python function `stretch(photo)`. It finds the darkest and the brightest pixel, calculates `gain` and `offset` so that they become (almost) 0 and 255, sends the photo through the circuit, and gives the result back.

**Rules.**

- `gain` is a whole number from 1 to 255, and `offset` a whole number from -255 to 0.
- The brightest pixel must not go beyond 255 before the limit, so round `gain` down.
- If the offset doesn't fit into its range, use the nearest possible value.

**Before you write**, solve the two equations on paper: `low * gain / 16 + offset = 0` and `(high - low) * gain / 16 = 255`.

**Where:** a new cell in your notebook.

**Run:** `Image.fromarray(stretch(photo))`

**Done when** the result is no longer foggy, and `stretch(photo).max()` is above 220.

<details>
<summary>Hint</summary>

A few pixels are often much darker or brighter than all the others. Try `np.percentile(photo, 1)` and `np.percentile(photo, 99)` in place of `min` and `max`, and compare the pictures.

</details>

<details>
<summary>Solution</summary>

```python
def stretch(photo):
    low, high = int(photo.min()), int(photo.max())
    gain = min(255, 255 * 16 // max(1, high - low))
    offset = max(-255, -(low * gain // 16))
    a = allocate(photo.shape, np.uint8)
    b = allocate(photo.shape, np.uint8)
    a[:] = photo
    my.write(0x00, gain)
    my.write(0x04, offset & 0xFFFFFFFF)
    run(a, b)
    print('gain', gain / 16, 'offset', offset)
    result = np.array(b)
    a.freebuffer()
    b.freebuffer()
    return result
```

The memory for `allocate` is limited, so the function gives it back at the end with `freebuffer()`.

For this photo we get gain 2.3125 (37 in the register) and offset -255. The darkest pixel becomes 15, because the offset has reached the end of its range. The brightest one becomes 255.

</details>

### Exercise 2: black and white

**What to build.** A new register `threshold` at `0x08`. If it is 0, the circuit works as before. With any other value `t`, each result from `t` upwards becomes 255, and all the others become 0.

**Rules.**

- `gain` and `offset` are used first, and then the threshold.
- The stream must still take one word in each cycle.

**Before you write**, look at `axil_regs`. Which parameter gives you a third register, and which bits of `set` belong to it? You also need the pixels one by one: `x[8*i +: 8]` means 8 bits of `x`, beginning at bit 8*i.

**File:** `labs/15_dma/bright_axi.sv`

**Run:** add `tb_threshold.sv` from `labs/15_dma/ex` as a simulation source, set it as top there, and simulate with **Run All**. Then open the block design and click **Refresh Changed Modules**, as in exercise 2 of session 13. Otherwise the chip gets the old circuit. Generate the bitstream and try it with the photo.

**Done when** you see `RESULT: PASS`, and `tb_bright_axi` still passes.

<details>
<summary>Hint</summary>

The output of `bright` is no longer the output of the module. Give it a wire of its own, and put a comparison for each lane between the two.

</details>

<details>
<summary>Solution</summary>

```systemverilog
  logic [95:0]        set;
  logic [8*LANES-1:0] pixels;

  axil_regs #(.N_SET(3), .N_GET(1), .START({32'd0, 32'd0, 32'd16})) regs (.*, .written(), .get(words));

  bright #(.LANES(LANES)) bright (.*, .gain(set[7:0]), .offset(set[40:32]), .out_data(pixels));

  always_comb
    for (int i = 0; i < LANES; i++)
      if (set[71:64] == 0) out_data[8*i +: 8] = pixels[8*i +: 8];
      else                 out_data[8*i +: 8] = (pixels[8*i +: 8] >= set[71:64]) ? 255 : 0;
```

The comparison is pure logic after the last register, so valid, ready and last stay as they are. If the timing becomes tight, it needs a register of its own, and then `step` has to control this one too.

</details>

## What to remember

- The DMA carries data between the memory and your stream. The processor only starts it.
- MM2S reads the memory, S2MM writes it. Start the receiver first.
- Use `allocate` for each buffer, and `freebuffer` when you don't need it any more.
- `tlast` ends the transfer at the receiver.
- Settings go through AXI-Lite, data through AXI-Stream. Most accelerators look like this.

In [session 16](16_performance.md) you measure how fast it is, and make it faster.
