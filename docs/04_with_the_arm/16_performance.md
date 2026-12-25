# Session 16: how fast is it really?

100 MHz with four pixels in each cycle should give 400 MB/s. Do you get this? In this session you measure it, find out what is in the way, and make the circuit nine times as fast without a new line of RTL.

> **Before you start:** you need the design and the notebook from [session 15](15_dma.md).

## Step 1: take the time

A good measurement has three rules:

- Measure only the part that you want to know, not the preparation.
- Run it several times and take the **smallest** time. Linux does other things in between, and they can only make it slower.
- Say what you expect before you run it.

```python
import time

def best_time(n, tries=20):
    a = allocate(n, np.uint8)
    b = allocate(n, np.uint8)
    best = 1000
    for i in range(tries):
        t = time.perf_counter()
        run(a, b)
        best = min(best, time.perf_counter() - t)
    a.freebuffer()
    b.freebuffer()
    return best

for n in (1024, 4096, 16384, 65536, 262144, 1048576, 4194304, 16777216):
    t = best_time(n)
    print(n, 'bytes', round(t * 1e6), 'us', round(n / t / 1e6), 'MB/s')
```

**Guess first:** you expect 400 MB/s. For which sizes will you get it?

| Size | Time | Speed |
|---|---|---|
| 1024 | 312 us | 3 MB/s |
| 4096 | 311 us | 13 MB/s |
| 16,384 | 335 us | 49 MB/s |
| 65,536 | 449 us | 146 MB/s |
| 262,144 | 947 us | 277 MB/s |
| 1,048,576 | 2905 us | 361 MB/s |
| 4,194,304 | 10,772 us | 389 MB/s |
| 16,777,216 | 42,233 us | 397 MB/s |

Only the large transfers come near 400 MB/s. For 1024 bytes you get less than one percent of it.

![Small and large transfers](images/timeline.svg)

*Fig. 1. The start and the end cost the same for each transfer.*

The time follows a simple formula:

```text
time = fixed part + size / speed
```

Here the fixed part is about 300 us, and the speed is 400 MB/s. Try it for 1 MB: 300 + 1,048,576 / 400 = 2921 us. We have measured 2905.

The 300 us aren't the DMA. They are Python, which writes some registers and looks again and again if everything is finished. In this time 120,000 bytes could go through your circuit. So for small transfers, the hardware is almost never working.

## Step 2: three buttons to turn

The speed of a stream is clock x width. There are two ways to raise it, and both are only settings:

| Version | Clock | Width | Expected |
|---|---|---|---|
| A | 100 MHz | 32 bits | 400 MB/s |
| B | 250 MHz | 32 bits | 1000 MB/s |
| C | 250 MHz | 128 bits | 4000 MB/s |

**Version B.** Save the project as `bright250`. Open the block design, double-click the processor system, and set **PL0** to 250 under *Clock Configuration*, *Output Clocks*, *Low Power Domain Clocks*, *PL Fabric Clocks*.

![The clock of the FPGA part](images/clock250.png)

Generate the bitstream and look at the timing. Our circuit has a register after the multiplication, so it can follow. The worst slack on our computer was 0.54 ns.

**Version C.** Save it again as `wide`, and change three blocks:

1. `my`: double-click it and set **LANES** to 16.
2. `dma`, *Read Channel*: *Memory Map Data Width* 128, *Stream Data Width* 128, *Max Burst Size* 64.
3. `dma`, *Write Channel*: *Max Burst Size* 64. The two widths are on *AUTO*. They still show 32 now, and change to 128 when you click **Validate Design**.

![Wider and with longer bursts](images/dma_wide.png)

The port HP0 of the processor system already has 128 bits. Until now we used only a quarter of it. The worst slack was 0.38 ns.

> **Faster with a script.** `labs/15_dma/system.tcl` does all the steps of session 15 without a click. It has the clock, the width in, the width out, and the settings of your module as parameters. Close your project, so that you see the start page of Vivado. Type these lines in the **Tcl Console** at the bottom, with your own folder in the first one. The script makes a new project in `work`. When it is ready, click **Generate Bitstream**. If you have already made `bright250` by hand, take another name, because the script stops when the project exists.
>
> ```tcl
> source D:/fpga_kv260/labs/15_dma/system.tcl
> set files {14_axi_stream/bright.sv 15_dma/axil_regs.sv 15_dma/bright_axi.sv 15_dma/bright_top.v}
> dma_system bright250 bright_top $files 250 32 32
> ```
>
> For version C the last line is `dma_system wide bright_top $files 250 128 128 {CONFIG.LANES 16}`.

## Step 3: measure all three

Copy the files of the two new versions into the folder `bright` on the board:

| From `work` | New name |
|---|---|
| `bright250/bright250.runs/impl_1/system_wrapper.bit` | `bright250.bit` |
| `bright250/bright250.gen/sources_1/bd/system/hw_handoff/system.hwh` | `bright250.hwh` |
| the same two files from `wide` | `wide.bit` and `wide.hwh` |

Load one of them in your notebook. `run` and `best_time` use `dma`, so they work with the new design at once:

```python
ol = Overlay('bright250.bit')
dma, my = ol.dma, ol.my
```

Then run the loop from step 1 again, and do the same with `wide.bit`.

**Guess first:** will C be four times as fast as B?

| Size | A | B, calculated | B, measured | C |
|---|---|---|---|---|
| 1,024 | 3 | 3 | 3 | 3 |
| 4,096 | 13 | 13 | 13 | 13 |
| 16,384 | 49 | 52 | 53 | 53 |
| 65,536 | 146 | 179 | 185 | 212 |
| 262,144 | 277 | 466 | 476 | 741 |
| 1,048,576 | 361 | 778 | 787 | 1,901 |
| 4,194,304 | 389 | 933 | 938 | 3,085 |
| 16,777,216 | 397 | 982 | 984 | 3,644 |

*MB/s, the best of 20 runs. The calculated column comes from the formula of step 1, with 300 us and 1000 MB/s.*

The formula works: for version B it is never more than about 3 % away from the measurement. So you can know the speed of a transfer before you build anything. Check it with your own numbers too.

For large transfers, C is 9 times as fast as A: 3644 MB/s, 91 % of what clock and width allow. For 1 MB only half of this is left. And for 4 KB all three versions are equal. The fixed part is the same for all of them, because it comes from Python and not from the circuit.

## Step 4: compare it with NumPy

This time a picture with 1920 x 1080 pixels. NumPy uses fast loops written in C, so this is a fair partner.

```python
def with_numpy(p):
    return np.clip(p.astype(np.int16) * 24 // 16 - 30, 0, 255).astype(np.uint8)

picture = np.random.randint(0, 256, (1080, 1920)).astype(np.uint8)
table = with_numpy(np.arange(256))            # the result for each possible pixel

%timeit with_numpy(picture)
%timeit np.take(table, picture)
print(best_time(1920 * 1080))                 # the circuit that is loaded now, in seconds
```

The values of the pixels don't matter for the time, so random ones will do.

| 1920 x 1080 pixels | Time |
|---|---|
| NumPy, as above | 18 ms |
| NumPy with a table of 256 values, `np.take(table, picture)` | 15 ms |
| version A | 5.5 ms |
| version B | 2.4 ms |
| version C | 0.85 ms |

The second line is an honest one. For each pixel value there is only one possible result, so you can calculate all 256 once and look them up. We also tried `table[picture]`, which does the same but took 35 ms. Always compare your circuit with the best program that you can think of, and not with a slow one.

There is one more thing that is easy to forget. The photo has to get into the buffer first:

```python
a = allocate(picture.shape, np.uint8)
%timeit a[:] = picture
```

For this picture it takes 1.1 ms, longer than the whole transfer in version C. And `np.array(b)`, which copies the result into a new array, takes 15 ms, as long as the calculation in NumPy.

So copy as little as you can. `a` and `b` are normal NumPy arrays: let the camera or the program before you write directly into `a`, and go on working with `b`.

## What limits the speed?

| Limit | Here | How you notice it |
|---|---|---|
| the start of the transfer | about 300 us | small transfers are slow, large ones are fast |
| clock x width of the stream | 400 to 4000 MB/s | the speed stays the same for all large sizes, near the calculated value |
| the port to the memory | 128 bits x clock in each direction | more lanes don't help any more |
| the memory itself | 19,200 MB/s for everybody together | it gets slower when other programs use the memory |
| your circuit | nothing here, it takes a word in each cycle | the counters in session 18 will show it |

## When something goes wrong

| You see | Reason | What to do |
|---|---|---|
| the numbers jump from run to run | other programs are running on the ARM | take the smallest of 20 runs, and close other notebooks |
| wide, but not faster | only one side has been made wider | *Memory Map Data Width* and *Stream Data Width* must both be 128. Validate the design, and then look at the write channel again |
| `Clocks.fclk0_mhz` is 100, although you have chosen 250 | the `.hwh` file belongs to an older design | copy both files again |
| the timing fails at 250 MHz | a path is too long | see session 10. A clock of 200 MHz still gives you 80 % |

## Exercises

### Exercise 1: calculate before you build (on paper)

**What to do.** A camera gives 60 pictures in a second, each with 3840 x 2160 pixels and 3 bytes for each pixel.

1. How many MB/s are this?
2. Which of the versions A, B and C could do it?
3. Your circuit changes each picture on its way from the memory and back into the memory. How much of the 19,200 MB/s does this take?

**Done when** you have three numbers.

<details>
<summary>Solution</summary>

1. 3840 x 2160 x 3 x 60 = 1493 MB/s.
2. Only C. A reaches 400 MB/s, and B can never be faster than 1000 MB/s.
3. Each picture is read once and written once, so 2 x 1493 = 2986 MB/s, or 16 %. If the camera writes into the memory too, it is another 1493 MB/s.

</details>

### Exercise 2: find the formula

**What to do.** Use your measurements of version A. Find the fixed part and the speed of `time = fixed + size / speed`, and predict the time for 100,000 bytes. Then measure it.

**Rules.** Take one small and one large size for the two unknown numbers. Don't use 100,000 before you have written down your prediction.

**Where:** a new cell in your notebook.

**Run:** `best_time(100000)`

**Done when** your prediction is less than 10 % away from the measurement.

<details>
<summary>Hint</summary>

For a very large size, the fixed part hardly matters. So the speed is almost size / time. For a very small size, almost everything is the fixed part.

</details>

<details>
<summary>Solution</summary>

From 16,777,216 bytes in 42,233 us you get 397 MB/s. This is a little too low, because the fixed part is still inside. 1024 bytes take 312 us, and only 3 us of them are for the data. So the formula is about 300 us + size / 400.

For 100,000 bytes this gives 300 + 250 = 550 us. Compare it with your own measurement. For 262,144 bytes the formula says 955 us, and we have measured 947.

This formula is useful for every connection, from a DMA to the internet. The first number is called latency, and the second one bandwidth.

</details>

## What to remember

- Time = fixed part + size / speed. Send large pieces.
- Speed = clock x width, as long as the memory can follow.
- Measure several times, and take the smallest value.
- Compare with the best software.

This is the end of part D. You can now connect any circuit to the ARM. In [part E](../05_digit_reader/17_reader.md) you do it with the digit reader.
