# Session 20: was it worth it?

You have a circuit that reads many millions of digits in a second. But the ARM processor next to it can read digits too, and a C program is written in an hour. In this last session you compare the two: speed, power, and the time until you get an answer.

> **Before you start:** you need the design `fast16` and the notebook from [session 19](19_many_readers.md). The files are in `labs/20_compare`.

## A fair opponent

It is easy to win against a bad program. `model.py` from session 17 reads about 50 digits in a second. Compared with that, our circuit is hundreds of thousands of times faster, and that number says nothing.

So take a good program. `reader.c` calculates with the same whole numbers and gives exactly the same results. It is written so that the compiler can use the vector unit of the ARM (NEON), which works on several numbers at once. And it uses all four cores.

**Before you measure**, write down your guesses:

- How many digits in a second does one core read?
- How many do four cores read?
- How much power does the board need in each case?

## Step 1: compile it on the board

1. Copy `reader.c` and `weights.h` into your folder `fast16` in Jupyter.
2. In a cell, a line with `!` in front goes to Linux. Compile the program:

   ```python
   !gcc -O3 -mcpu=cortex-a53 -shared -fPIC -pthread -o reader.so reader.c
   ```

   `-O3` switches on the vector unit. `-shared` makes a library that Python can load.

3. Call it from Python:

   ```python
   import ctypes
   lib = ctypes.CDLL('./reader.so')

   def pointer(x):
       return x.ctypes.data_as(ctypes.c_void_p)

   def arm(pictures, threads):
       digits = np.zeros(len(pictures), np.uint8)
       lib.read_digits_threads(pointer(pictures), pointer(digits), len(pictures), threads)
       return digits

   print((arm(pictures.copy(), 4) == answers).sum())
   ```

   You should see 198 again. Only compare the speed of two things after you have seen that they give the same result.

## Step 2: speed

```python
big = np.tile(pictures, (500, 1))          # 100,000 pictures
for threads in (1, 2, 4):
    t = time.perf_counter()
    arm(big, threads)
    print(threads, round(100000 / (time.perf_counter() - t)))
```

| | Pictures per second | |
|---|---|---|
| Python, `model.py` (from session 17, on the board) | 52 | |
| ARM, 1 core, C | 115,000 | |
| ARM, 4 cores, C | 456,000 | 1 |
| `digit` at 100 MHz (session 17) | 53,000 | 0.12 |
| `digit_fast` at 250 MHz (session 18) | 1,270,000 | 2.8 |
| 16 readers (session 19) | 19,500,000 | 43 |

*Large batches. The last column compares with four ARM cores.*

Look at the fourth line. The circuit from the RTL course, which worked so well in the simulator, is slower than a **single** ARM core. The ARM has a clock that is 13 times as fast, and it calculates with several numbers at once. An FPGA doesn't win because it is an FPGA. It wins when many things happen at the same time.

## Step 3: power

The KV260 has a sensor that measures the power of the whole module: processors, FPGA and memory together. Linux shows its value as a file, in microwatts:

```python
import glob, threading
sensor = glob.glob('/sys/class/hwmon/hwmon*/power1_input')[0]

def watts():
    return int(open(sensor).read()) / 1e6

def average_power(work, seconds=4):
    """Runs work() again and again, and gives the average power and the number of runs."""
    values, end, runs = [], time.time() + seconds, 0
    def look():
        while time.time() < end:
            values.append(watts())
            time.sleep(0.05)
    t = threading.Thread(target=look)
    t.start()
    while time.time() < end:
        work()
        runs += 1
    t.join()
    return sum(values) / len(values), runs
```

For the FPGA, prepare a large batch once and send it again and again:

```python
n = 160000
a = allocate((n // L, 196, L), np.uint8)
b = allocate((n // L, L), np.uint8)
a[:] = np.tile(pictures, (800, 1)).reshape(n // L, L, 196).transpose(0, 2, 1)

def fpga():
    my.write(0x00, n // L)
    dma.recvchannel.transfer(b)
    dma.sendchannel.transfer(a)
    dma.sendchannel.wait()
    dma.recvchannel.wait()

print('nothing', average_power(lambda: time.sleep(0.1)))
print('ARM    ', average_power(lambda: arm(big, 4)))
print('FPGA   ', average_power(fpga))
```

![Three measurements](images/power_run.png)

| | Power | Pictures per second | Energy for a million pictures |
|---|---|---|---|
| nothing to do, `fast16` loaded | 3.4 W | | |
| ARM, 4 cores | 4.1 W | 456,000 | 9.0 J |
| 16 readers | 4.9 W | 19,500,000 | 0.25 J |

Energy is power x time. A million pictures take the ARM 2.2 seconds, and the FPGA only 0.05 seconds.

The FPGA needs **more** power than the ARM. But it is finished 43 times as fast, so it needs 36 times less energy for the same work.

Look at the first line too. The board needs 3.4 W for doing nothing: Linux, the memory, and the clock in the FPGA. If you subtract it, the ARM needs 0.7 W for its work and the FPGA 1.5 W.

## Step 4: one single picture

Everything until now was about large batches. What if only one picture comes, and you need the answer at once?

```python
one = pictures[:1].copy()
%timeit arm(one, 1)
```

| One picture | Time until the answer |
|---|---|
| ARM, 1 core | 178 us |
| FPGA, with Python and the DMA | 319 us, or 1171 us with new buffers |
| FPGA, only the circuit | about 1 us |

Here the ARM wins. But look closer: at 115,000 pictures in a second, one picture is only 9 us of work. The other 170 us are Python, which calls the library, and the start of a thread. For the FPGA, Python has to write registers, start two channels and wait for them, and that takes even longer.

**Guess first:** from which batch size on is the FPGA faster?

| Batch | ARM, 1 core | ARM, 4 cores | FPGA, buffers are ready | FPGA with new buffers |
|---|---|---|---|---|
| 1 | 174 us | 306 us | 319 us | 1171 us |
| 16 | 300 us | 331 us | 321 us | 1177 us |
| 100 | 1032 us | 518 us | 324 us | 1481 us |
| 400 | 3637 us | 1158 us | 325 us | 1951 us |
| 1600 | 14,121 us | 3809 us | 369 us | 3959 us |

*The best of 30 runs. The last column is `read_all` from session 19, with `allocate` and copying.*

This cell makes the table. The function `fpga` from step 3 uses the variables `n`, `a` and `b`, so the loop gives them new values:

```python
def best(work, tries=30):
    times = []
    for i in range(tries):
        t = time.perf_counter()
        work()
        times.append(time.perf_counter() - t)
    return round(min(times) * 1e6)

many = np.tile(pictures, (8, 1))           # 1600 pictures
for count in (1, 16, 100, 400, 1600):
    some = many[:count].copy()
    n = (count + L - 1) // L * L           # filled up to whole groups
    a = allocate((n // L, 196, L), np.uint8)
    b = allocate((n // L, L), np.uint8)
    print(count, best(lambda: arm(some, 1)), best(lambda: arm(some, 4)),
          best(fpga), best(lambda: read_all(some)))
    a.freebuffer()
    b.freebuffer()
```

If the buffers are ready, about 20 pictures are enough. If you make new buffers each time, even 1600 pictures aren't enough to beat four cores. So allocate your buffers once, and use them again and again.

If the picture came directly from a camera into the FPGA pins, there would be no Python and no DMA. The answer would be there 1 us after the last pixel. This is the other place where FPGAs are used a lot: when the data comes in through a wire, and the answer has to be fast.

## When is an FPGA the right choice?

| Good for an FPGA | Better in software |
|---|---|
| the same simple calculation for a huge amount of data | a lot of different cases, and little data of each kind |
| small whole numbers | numbers with a decimal point and a large range |
| data that comes as a stream | data that jumps around in the memory |
| an answer within a microsecond | an answer within a millisecond is early enough |
| low energy for each result counts | the program changes every week |

And count your own time too. The C program has about 70 lines and was finished in an hour. The circuit took you several sessions.

## When something goes wrong

| You see | Reason | What to do |
|---|---|---|
| `undefined symbol` or strange numbers from C | the array isn't one piece of `uint8` | use `np.uint8` and `.copy()` |
| the ARM is much slower than here | without `-O3`, or another notebook is working | compile again, and close the other notebooks |
| `IndexError` for the sensor | your board has another name for it | look at `cat /sys/class/hwmon/hwmon*/name`. We use the one with `ina260` |
| the power jumps up and down | the fan and Linux also need power | take the average over a longer time |

## Exercises

### Exercise 1: how much for a year? (on paper)

**What to do.** A post office reads 200 million digits every day. Use the table of step 3.

1. How long does each of the two need for one day of work?
2. How much energy does each of them need in a year, if the board is switched off when the work is done? Give it in kWh (1 kWh = 3.6 million joules).
3. Now the board runs all day long, also when there is nothing to do. What changes?

**Done when** you can tell a friend in two sentences which one you would buy.

<details>
<summary>Solution</summary>

1. The ARM needs 200 million / 456,000 = 439 s, about 7 minutes. The FPGA needs 10 s.
2. ARM: 200 x 9.0 J = 1800 J in a day, and 0.18 kWh in a year. FPGA: 200 x 0.25 J = 50 J in a day, and 0.005 kWh in a year.
3. Waiting costs 3.4 W. That is 30 kWh in a year for both of them, and the work itself almost disappears next to it.

So for this post office the ARM is enough. It has a whole day, and it needs 7 minutes. The FPGA is worth it if there is 100 times as much work, or if the digits have to be read at once while the letters fly by.

</details>

### Exercise 2: your own project

**What to do.** Build an accelerator of your own, with everything from this course. Choose something with a stream of data and a simple calculation, for example:

- a blur or an edge detector for photos: `window3` is already there
- a histogram that counts how often each brightness appears, with a block RAM
- the largest and the smallest value, and the average, of a million measurements

**Rules.** Go through these steps in this order:

1. Write a model in Python, and keep a few inputs with the right results.
2. Write the RTL with stream ports, and a testbench with random pauses. Compare it with the model.
3. Calculate the speed that you expect: cycles, clock, bytes per second.
4. Build the system with `dma_system`, and look at the timing.
5. Test it on the board with the same data as in step 1.
6. Measure, and compare with your calculation and with a good program.

**Before you write**, do step 3 for the C program too. If the FPGA can't win on paper, take another idea.

**Done when** you have a table like the one in step 2, with your own numbers.

<details>
<summary>Hint</summary>

Start with a small change to something that works. For the edge detector, take `bright_axi.sv` and replace `bright` by your own module with the same ports. Then the block design and the Python code stay almost the same.

</details>

## What to remember

- Compare with a good program, on all cores, and check first that both give the same result.
- An FPGA wins with many calculations at the same time, and not with its clock.
- Energy = power x time. A fast circuit is finished early.
- For single small jobs, the way to the FPGA takes longer than the work.

This is the end of the course. You started with five gates in a single LUT. Now you have built a system with a processor, a DMA and sixteen neural networks, and you have measured it. Everything else is more of the same, and the next idea is yours.
