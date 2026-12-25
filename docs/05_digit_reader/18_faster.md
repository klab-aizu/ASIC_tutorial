# Session 18: find the bottleneck

The digit reader works, but one core of the ARM is twice as fast. In this session you find out where the time goes. First you change the way you use the circuit, and then the circuit itself.

> **Before you start:** you need the design from [session 17](17_reader.md) on the board. The new files are in `labs/18_faster`.

## Problem 1: one picture at a time

Take the function `read_digits` from session 17 and read the 200 pictures one by one:

```python
import time
t = time.perf_counter()
for p in pictures:
    read_digits([p])
print(200 / (time.perf_counter() - t), 'pictures per second')
```

Then all at once, which we call a **batch**:

```python
t = time.perf_counter()
read_digits(pictures)
print(200 / (time.perf_counter() - t), 'pictures per second')
```

**Guess first:** how large is the difference?

![One by one, and as a batch](images/batch_run.png)

| | Pictures per second |
|---|---|
| one by one | 811 |
| 200 as a batch | 26,152 |

The circuit is the same. But for each packet, Python needs memory, writes registers, starts two channels and waits for them. This takes about 1200 us, and the circuit needs only 19 us for a picture.

![Python and the circuit](images/batch.svg)

*Fig. 1. In a batch you pay for Python only once.*

So the first rule is: send as much as you can in one packet. The price is that the first picture has to wait for the last one. For a stack of photos nobody cares. For a camera in a car it matters.

## Problem 2: the circuit

Now to the counters. After a batch of 100 pictures you had these numbers:

| Counter | Cycles | Per picture |
|---|---|---|
| all cycles | 188,439 | 1884 |
| a pixel had to wait | 168,791 | 1688 |
| the circuit had to wait for a pixel | 45 | 0.5 |

This tells you which side is slow. The pixels wait almost all the time, and the circuit never waits for them. So the DMA is fast enough. A faster connection would help nothing. The brake is inside the circuit.

| What you see | What is slow |
|---|---|
| pixels wait, the circuit doesn't | the circuit |
| the circuit waits, pixels don't | the memory, the DMA, or the clock and width of the stream |
| both almost never wait | they fit together |

Where in the circuit? Count the multiplications for one picture, and how many of them each layer does at the same time:

| Layer | Multiplications | At the same time | Cycles at least |
|---|---|---|---|
| conv | 144 places x 4 kernels x 9 = 5184 | 9 | 576 |
| dense | 144 values x 10 digits = 1440 | 1 | **1440** |

The dense layer is the bottleneck. It has less work, but only one multiplier. The rest up to 1884 comes from waiting: the pool gives its values in groups, and the layers don't fit together perfectly.

## A target

A picture has 196 pixels, and they come one in each cycle. It can't be faster than 196 cycles with this stream. So let every layer finish within 196 cycles:

- conv must do 5184 / 196 = 26.4 multiplications in each cycle. All four kernels at once need 4 x 9 = 36.
- dense must do 1440 / 196 = 7.3. But the pool now gives four values at once. If we take all four, and all ten digits, we need 4 x 10 = 40.

![The fast version](images/fast.svg)

*Fig. 2. The numbers at the arrows say how many values go over in one cycle.*

36 + 40 = 76 multipliers in place of 10. On a chip for a single purpose you would think twice about it. Here the FPGA is already paid for, and most of it is empty.

**Guess first:** what happens to the signals `ready` between the layers?

They are gone! If every layer can take its data in each cycle, nobody ever has to wait. The controller of `conv_layer` with its `step` and `waiting` disappears, and what is left is a straight pipeline. Only the entrance still has a `ready`, for the case that the DMA doesn't take the digits.

Open the new files and compare them with the old ones:

| File | New idea |
|---|---|
| `conv_four.sv` | four times nine multipliers. `k` is a constant for each of them, so the weights are constants too, and Vivado makes small multipliers for them |
| `pool_four.sv` | the same as before, for four channels at once |
| `weight_rom4.sv` | 36 lines with 40 weights in place of 144 lines with 10 |
| `dense_four.sv` | 40 multipliers and ten sums, in four steps |
| `argmax_ten.sv` | the ten sums come at once, but there are 196 cycles until the next ones. One comparator has plenty of time |

The last line is important too. Being fast everywhere is a waste. `argmax` could compare all ten in one cycle with nine comparators, and the result would come 9 cycles earlier. The number of pictures in a second would be the same.

## Step 1: simulate

1. Make a new project `fast` with the KV260 board.
2. Add as design sources: all files of `labs/18_faster` except `tb_fast.sv`, then `window3.sv`, `kernels.sv` and `fifo.sv` from `labs/17_reader`, and `axil_regs.sv` from `labs/15_dma`.
3. Add `tb_fast.sv` and `labs/17_reader/pictures.txt` as simulation sources.
4. In `tb_fast.sv`, set `LANES` to 1. (We come back to this number in session 19.)
5. Run the simulation:

```text
groups of pictures finished: 200
cycles: 39224
cycles in which a pixel waited: 0
cycles in which the circuit waited: 24
RESULT: PASS
```

39,224 cycles for 200 pictures are 196 for each, and 24 more for the way through the pipeline. No pixel has waited. Before, it was 1884 cycles.

## Step 2: also a faster clock

The new pipeline has a register after each small step. `dense_four` multiplies in one cycle, adds four products in the next, and adds them to the sum in a third. So it can run faster than 100 MHz.

1. Build the block design as in session 17, now with the module `fast_top`.
2. Double-click the block of the processor system. In *Clock Configuration*, *Output Clocks*, *Low Power Domain Clocks*, *PL Fabric Clocks*, set **PL0** to 250.
3. Generate the bitstream and look at the timing.

   ![The timing at 250 MHz](images/fast_timing.png)

Or with the script. It makes a new project, so you need another name if you have already made `fast` by hand:

```tcl
source D:/fpga_kv260/labs/15_dma/system.tcl
set files {15_dma/axil_regs.sv 18_faster/fast_top.v}
foreach f {fifo window3 kernels} {lappend files 17_reader/$f.sv}
foreach f {conv_four pool_four weight_rom4 dense_four argmax_ten digit_fast fast_axi} {lappend files 18_faster/$f.sv}
dma_system fast fast_top $files 250 8 8
```

| The block `my` | `digit` | `digit_fast` |
|---|---|---|
| LUTs | 1086 | 3527 |
| Flip-flops | 662 | 2619 |
| DSPs | 0 | 0 |
| Clock | 100 MHz | 250 MHz |
| Worst slack | 5.59 ns | 0.54 ns |
| Cycles for a picture | 1884 | 196 |

Almost ten times as many pictures in a cycle cost only a bit more than three times the LUTs. And why is there no DSP block, although we multiply all the time? The weights are small and never change while the circuit runs, so Vivado builds the multipliers from LUTs.

## Step 3: measure

Copy the two files to the board as `fast.bit` and `fast.hwh`, into the folder `reader`, where `digits.txt` is already. Make a new notebook there. The first cell is the same as in session 17, with `Overlay('fast.bit')`. Now measure batches of different sizes. This time we leave the memory out of the measurement:

```python
import time

def measure(n):
    a = allocate((n, 196), np.uint8)
    b = allocate(n, np.uint8)
    a[:] = np.tile(pictures, (n // 200 + 1, 1))[:n]
    best = 1000
    for i in range(5):
        t = time.perf_counter()
        my.write(0x00, n)
        dma.recvchannel.transfer(b)
        dma.sendchannel.transfer(a)
        dma.sendchannel.wait()
        dma.recvchannel.wait()
        best = min(best, time.perf_counter() - t)
    a.freebuffer()
    b.freebuffer()
    return n / best

for n in (1, 200, 2000, 20000, 100000):
    print(n, round(measure(n)))
```

| Batch | `digit`, 100 MHz | `digit_fast`, 250 MHz |
|---|---|---|
| 1 | 3,000 | 3,000 |
| 200 | 49,500 | 450,000 |
| 2000 | 52,700 | 1,073,000 |
| 20,000 | 53,000 | 1,251,000 |
| 100,000 | 53,100 | 1,270,000 |

*Pictures per second.*

250 million / 196 = 1.28 million is the most that this circuit can do, and with large batches you reach it. That is 24 times as many as before. A factor of 9.6 comes from the new structure, and 2.5 from the clock.

For a single picture almost nothing has changed. The circuit now needs less than 1 us for it, but Python still needs its time.

Read the counters again after the large batch. Now the pixels never wait, and the circuit waits for only 22 cycles in total. The bottleneck has moved from the circuit to the stream: one pixel in a cycle is all it brings. This is how it always goes. You repair the slowest part, and then another one is the slowest.

## When something goes wrong

| You see | Reason | What to do |
|---|---|---|
| the timing fails at 250 MHz | one path is too long | look which one it is (session 9). If it is in your part, add a register. If it is in a block from Vivado, try 200 MHz |
| the numbers in Python are much smaller than the counters say | you also measure `allocate` and the copying | measure only the part from the register to the last `wait` |
| right digits in the simulation, wrong ones on the board | the clock is faster than the timing allows | print `Clocks.fclk0_mhz`, and compare it with the timing report |
| a memory error at `allocate` | old buffers are still there | `freebuffer()`, or restart the kernel |

## Exercises

### Exercise 1: read the counters (on paper)

**What to do.** Three circuits have worked on 1000 pictures each. Say for each one what is slow, and what you would do.

| | Cycles | Pixels waited | The circuit waited |
|---|---|---|---|
| A | 400,000 | 204,000 | 0 |
| B | 400,000 | 0 | 204,000 |
| C | 196,100 | 20 | 80 |

**Done when** you have an answer for all three.

<details>
<summary>Solution</summary>

- A: the circuit is the brake. Find the layer with the most cycles for a picture (400 here), and give it more multipliers.
- B: the pixels come too slowly, only every second cycle. Look at the way from the memory: is the stream wide enough, and does the DMA side have the same clock?
- C: nothing waits. The stream is full. To become faster, you need more pixels in a cycle or a faster clock.

</details>

### Exercise 2: how sure is the network?

**What to build.** A circuit that gives a second number: the distance between the largest and the second largest score. If it is small, the network has almost guessed.

| Scores | `digit` | `margin` |
|---|---|---|
| 5, 90, 20, 70, and six times 0 | 1 | 20 |
| ten times 7 | 0 | 0 |

**Rules.**

- `margin` is right in the cycle in which `out_valid` is 1.
- You may not use more cycles than before.
- The scores can also be negative.

**Before you write**, do it by hand: go through ten numbers and remember the two largest ones. When does the second place change? There are two different cases.

**File:** `labs/18_faster/ex/argmax_sure.sv`

**Run:** add `argmax_sure.sv` as a design source and `tb_sure.sv` from the same folder as a simulation source. Set `tb_sure` as top there, and simulate with **Run All**.

**Done when** you see `RESULT: PASS`. It tests 1000 sets of scores.

<details>
<summary>Hint</summary>

If a new number wins, the old winner becomes the second. If a number doesn't win, it can still be better than the second. And the very first number has no second yet.

</details>

<details>
<summary>Solution</summary>

```systemverilog
  logic signed [16:0] now, best, second;

  always_ff @(posedge clk)
    if (busy && (n == 0 || now > best)) begin
      best   <= now;
      second <= (n == 0) ? 17'h10000 : best;    // the smallest number, then the old winner
      digit  <= n;
    end else if (busy && now > second) second <= now;

  assign margin = best - second;
```

`17'h10000` is the smallest number that 17 bits can hold, -65536. Everything is larger, so the second number always gets the second place at first.

With this you can build a useful machine: read the sure pictures automatically, and show the others to a human.

</details>

## What to remember

- Measure first. The counters say on which side the brake is.
- Large batches hide the time of the software. A single picture doesn't.
- The slowest layer sets the speed. Give it more multipliers, and leave the others alone.
- If every part can take data in each cycle, you don't need handshakes between them.
- When you have repaired one bottleneck, look for the next one.

In [session 19](19_many_readers.md) you use the rest of the chip.
