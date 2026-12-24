# Session 19: sixteen readers at once

One fast reader takes one pixel in each cycle, and it uses only a few percent of the chip. In this session you put 16 of them side by side. The hard question isn't the circuit. It is how to feed it.

> **Before you start:** you have built `fast` in [session 18](18_faster.md). There are no new RTL files this time. `fast_axi.sv` can already do it.

## Who gets which pixel?

At 250 MHz the memory port can bring 16 bytes in each cycle. A reader wants 1 byte in each cycle. So one port could feed 16 readers.

The first idea is a distributor: picture 0 goes to reader 0, picture 1 to reader 1, and so on. The distributor would get 16 pixels of the same picture at once. It would have to store them and give them out one by one, with a FIFO for each reader. That works, but it is a lot of work.

There is a trick. Give each reader its own **lane**, one byte of the word:

![Each byte has its own reader](images/lanes.svg)

*Fig. 1. Byte 0 always goes to reader 0. There is nothing to distribute.*

In the RTL this is one line in a `for generate` loop:

```systemverilog
  for (genvar i = 0; i < LANES; i++) begin : lane
    digit_fast digit (.clk, .rst_n(clean_n), .in_valid(take), .pixel(in_data[8*i +: 8]),
                      .out_valid(valid[i]), .result(result[8*i +: 4]));
```

All readers start together, work together and finish together. One counter and one FIFO are enough for all of them.

What is the price? The pixels must lie in the memory in another order. The first 16 bytes must be the first pixel of 16 different pictures.

![The new order](images/inter.svg)

*Fig. 2. For four lanes and pictures with four pixels. `2.3` is pixel 3 of picture 2.*

For NumPy this is a single line. A table with pictures as rows becomes a table with pictures as columns, and that is a **transpose**:

```python
a[:] = pictures.reshape(-1, 16, 196).transpose(0, 2, 1)
```

**Guess first:** you have 17 pictures. How many must you send?

32. The lanes always work together, so you have to fill the second group with 15 empty pictures and throw their results away. Large batches make this harmless.

## Step 1: simulate

In your project `fast`, open `tb_fast.sv` and set `LANES` to 4 (200 pictures must be a multiple of it). Run the simulation:

```text
groups of pictures finished: 50
cycles: 9827
cycles in which a pixel waited: 0
cycles in which the circuit waited: 27
RESULT: PASS
```

Four times as many lanes, and a quarter of the cycles.

## Step 2: does it fit?

**Before you try it**, calculate. In session 18 you have seen how large one reader is. In the utilization report of `fast`, open *Hierarchy* and look for the line with your block `my`. Multiply it by 16, and compare it with the chip. The third column shows what we got at the end:

| | One reader | x 16 | Built | On the chip | Part |
|---|---|---|---|---|---|
| LUTs | 3527 | 56,432 | 54,404 | 117,120 | 46 % |
| Flip-flops | 2619 | 41,904 | 38,560 | 234,240 | 16 % |
| DSPs | 0 | 0 | 0 | 1248 | 0 % |

It fits. The registers and the FIFO exist only once, so the real number is a bit smaller. The DMA and the connections come on top. The whole design has 59,968 LUTs, 51 % of the chip.

## Step 3: build it

1. Save the project `fast` under a new name: **File > Project > Save As**, `fast16`.
2. Open the block design and double-click the block `my`. Set **LANES** to 16.

   ![Sixteen lanes](images/lanes_setting.png)

3. Double-click the DMA. Under *Read Channel*, set *Memory Map Data Width* and *Stream Data Width* to 128, and *Max Burst Size* to 64. Under *Write Channel*, set *Max Burst Size* to 64. Its widths are on *AUTO*, and Vivado changes them to 128 when you validate.

   A **burst** is one order to the memory: "give me 64 words, starting here". One order for many words saves time. One burst may not be longer than 4 KB, and 64 x 16 bytes are 1 KB.

4. Validate, save, and generate the bitstream. It takes longer now, because there is more to place.

Or with the script. Type the first four lines from session 18 (`source`, `set files` and the two `foreach`), and then this one. The last part sets the parameter of our module:

```tcl
dma_system fast16 fast_top $files 250 128 128 {CONFIG.LANES 16}
```

![The timing report](images/fast16_timing.png)

The worst slack is 0.056 ns. That is only just enough. In session 18 it was 0.54 ns, and the circuit is still the same. Look at the slowest path: it goes from one register through a single LUT to the next register, and 91 % of its 3.9 ns are wire. The calculation isn't too slow, the ways have become long. This is typical for a full chip.

Your number can be a little different. If it is negative, set the clock to 200 MHz.

![Sixteen readers on the chip](images/fast16_chip.png)

*Fig. 3. The chip with 16 readers. Vivado has put each one together in its own area.*

You can make this picture yourself. Open the implemented design and type this in the Tcl Console:

```tcl
for {set i 0} {$i < 16} {incr i} {
  highlight_objects -color_index [expr {$i + 1}] [get_cells -hier -filter "IS_PRIMITIVE && NAME =~ *lane?$i?.digit/*"]
}
```

## Step 4: measure

Make a folder `fast16` on the board and upload `fast16.bit`, `fast16.hwh` and `digits.txt`. Start a new notebook with the same first cell as in session 17, with `Overlay('fast16.bit')`. Then:

```python
import time

L = 16

def measure(n):
    a = allocate((n // L, 196, L), np.uint8)
    b = allocate((n // L, L), np.uint8)
    big = np.tile(pictures, (n // 200 + 1, 1))[:n]
    a[:] = big.reshape(n // L, L, 196).transpose(0, 2, 1)
    best = 1000
    for i in range(5):
        t = time.perf_counter()
        my.write(0x00, n // L)
        dma.recvchannel.transfer(b)
        dma.sendchannel.transfer(a)
        dma.sendchannel.wait()
        dma.recvchannel.wait()
        best = min(best, time.perf_counter() - t)
    digits = np.array(b).reshape(-1)
    a.freebuffer()
    b.freebuffer()
    return n / best, digits

for n in (16, 1600, 16000, 160000):
    speed, digits = measure(n)
    print(n, round(speed), 'pictures per second')
```

`digits` comes back in the normal order: row by row, one result for each lane. Compare it with the answers, as before.

| Batch | 1 reader | 16 readers |
|---|---|---|
| 1 / 16 | 3,000 | 49,000 |
| 1600 | | 4,127,000 |
| 2000 | 1,073,000 | |
| 16,000 | | 14,690,000 |
| 20,000 | 1,251,000 | |
| 100,000 / 160,000 | 1,270,000 | 19,510,000 |

*Pictures per second, at 250 MHz.*

19.5 million pictures in a second, and still 99 % of them right. With large batches, 16 readers are 15.4 times as fast as one.

The most that is possible is 250 million / 196 x 16 = 20.4 million. Where is the rest? Read the counters after the last batch:

| Counter | Value |
|---|---|
| groups | 10,000 |
| cycles | 1,975,490 |
| a pixel waited | 0 |
| the circuit waited | 15,490 |

The circuit waits for the memory in 0.8 % of the cycles. The other part is the start and the end of the transfer, about 0.3 ms in Python. For 160,000 pictures, which need only 8 ms, you can already see it.

Now the small batches are the problem. A single reader needs about 20,000 pictures to come close to its best speed, and 16 readers need ten times as many.

## When something goes wrong

| You see | Reason | What to do |
|---|---|---|
| only every 16th digit is right | the pixels are in the old order | look at `transpose(0, 2, 1)`, and at the shape of `a` |
| `cannot reshape array` | the number of pictures isn't a multiple of 16 | add empty pictures |
| the validation complains about the widths | the DMA still has 8 bits | set *Stream Data Width* to 128 |
| the timing fails by a little | the chip is fuller, and the ways are longer | try 200 MHz first, and then look at the slowest path |
| `allocate` fails with large batches | Linux keeps only a limited piece of memory for it | smaller batches |

## Exercises

### Exercise 1: how many are possible? (on paper)

**What to do.** Use the numbers of the table in step 2.

1. How many readers would fit, if you want to fill at most 70 % of the LUTs?
2. Which connection to the memory would they need at 250 MHz? The KV260 has four HP ports with 128 bits each.
3. The memory of the board is a DDR4 with 64 bits and 2400 million transfers in a second. How many bytes per second is this at most? Is it enough for your answer to question 1?

**Done when** you know which of the three limits comes first: the LUTs, the ports, or the memory.

<details>
<summary>Solution</summary>

1. 70 % of 117,120 are 81,984 LUTs. The DMA and the connections need about 5,600 of them. The rest is enough for 76,400 / 3400 = 22 readers.
2. 22 readers need 22 bytes in each cycle. One port brings 16, so you need two ports. That is 22 x 250 million = 5500 MB/s.
3. 8 bytes x 2400 million = 19,200 MB/s. That is enough for more than 70 readers.

So the LUTs come first. For more than 16 readers you also need a second port, but it is there. And the timing is a fourth limit: with 16 readers there was almost no slack left.

</details>

### Exercise 2: a function that never complains

**What to build.** A Python function `read_all(pictures)` for any number of pictures, also 1 or 17 or 200.

**Rules.**

- It fills up the last group with empty pictures, and gives back only the real results.
- The order of the results is the order of the pictures.

**Before you write**, calculate on paper: how many groups do 17 pictures need, and 32, and 33?

**Where:** a new cell in your notebook.

**Run:** `(read_all(pictures) == answers).sum()`, and then the same with the first 17 pictures.

**Done when** you get 198 for all pictures, and an array with 17 numbers for the first 17.

<details>
<summary>Hint</summary>

The number of groups is `(n + 15) // 16`.

</details>

<details>
<summary>Solution</summary>

```python
def read_all(pictures):
    n = len(pictures)
    groups = (n + L - 1) // L
    full = np.zeros((groups * L, 196), np.uint8)
    full[:n] = pictures
    a = allocate((groups, 196, L), np.uint8)
    b = allocate((groups, L), np.uint8)
    a[:] = full.reshape(groups, L, 196).transpose(0, 2, 1)
    my.write(0x00, groups)
    dma.recvchannel.transfer(b)
    dma.sendchannel.transfer(a)
    dma.sendchannel.wait()
    dma.recvchannel.wait()
    result = np.array(b).reshape(-1)[:n]
    a.freebuffer()
    b.freebuffer()
    return result
```

</details>

## What to remember

- When one copy is fast and small, make many copies.
- One lane for each copy needs no distributor. The software brings the data into the right order.
- With many copies, the connection to the memory becomes the limit. Calculate bytes per second before you build.
- A fuller chip has longer ways, so the timing gets harder.

In [session 20](20_compare.md) comes the honest question: was it worth it?
