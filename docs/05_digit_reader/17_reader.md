# Session 17: the digit reader on the board

In the RTL course you built a circuit that reads handwritten digits. There it lived only in the simulator. Now it goes into real hardware, and you draw a digit in Python and let the chip read it.

> **Before you start:** you have done [session 15](../04_with_the_arm/15_dma.md), so you know the DMA and the block design. If you haven't done the project of the [RTL course](https://github.com/klab-aizu/ASIC_tutorial/tree/rtl-design-in-depth), don't worry. All its files are in `labs/17_reader`, and the next section says what you need to know.

## What the circuit does

A picture has 14 x 14 pixels with 8 bits. The circuit is a small neural network with two layers, and all its numbers are whole numbers:

![The parts of the network](images/network.svg)

*Fig. 1. 196 pixels go in, and one digit comes out.*

- **conv** slides a window of 3 x 3 pixels over the picture. For each place it multiplies the nine pixels with nine weights and adds everything up. It does this with four sets of weights.
- **pool** keeps the largest of 2 x 2 neighbours. The picture becomes smaller.
- **dense** has ten sums, one for each digit. Each of the 144 values is multiplied with ten weights, one for each sum.
- **argmax** says which of the ten sums is the largest.

`digits.txt` has 200 pictures with the right answers. `model.py` is the same network in Python, and it reads 198 of the 200 correctly. The two others are really hard to read. You can try it on your computer, in the folder of the course: `python labs/17_reader/model.py` reads all of them, and `python labs/17_reader/model.py 7` shows you picture number 7.

## The wrapper

The module `digit` takes pixels with valid and ready, but its output has only `out_valid`. It doesn't ask whether somebody is listening. For the DMA this isn't enough, because a stream needs `ready` and `last`. `reader_axi.sv` adds what is missing:

| Problem | Solution in `reader_axi.sv` |
|---|---|
| the DMA isn't ready when a digit comes | a FIFO with 16 places keeps the digits |
| the FIFO could overflow | a new picture may only start if fewer than 16 pictures are open |
| somebody has to make `tlast` | a register says how many pictures belong to a packet, and a counter compares |
| we want to know what happens inside | four counters, which you will use in session 18 |

The second line needs a closer look. When the FIFO is full, it is too late to stop: up to two pictures are already inside the circuit, and their digits will come. So we count the pictures at the **entrance**. `open` goes up when a picture starts and down when a digit leaves. At most 16 can be on the way, and for 16 there is always a place.

**Guess first:** what would you see on the board if this rule were missing and the DMA made a long pause? Would there be an error message?

No message. Some digits would be missing, and all the others would move forward, so that each picture gets the answer of another one. And at the end the DMA would wait forever for the missing digits.

The registers:

| Address | Register |
|---|---|
| `0x00` | pictures in one packet. A write also resets the circuit and all counters |
| `0x40` | pictures finished |
| `0x44` | cycles from the first pixel to the last digit |
| `0x48` | cycles in which a pixel had to wait for the circuit |
| `0x4C` | cycles in which the circuit had to wait for a pixel |

## Step 1: simulate

1. Make a new project `reader` with the KV260 board.
2. Add as design sources all `.sv` files of `labs/17_reader` except `tb_reader.sv`, and also `reader_top.v` and `axil_regs.sv` from `labs/15_dma`.
3. Add `tb_reader.sv` and `pictures.txt` as **simulation** sources. In the file window, set *Files of type* to *All Files*, otherwise you don't see the text file.
4. Run the simulation, then **Run All**. It takes about half a minute.

```text
pictures finished: 100
cycles: 188439
cycles in which a pixel waited: 168791
cycles in which the circuit waited: 45
pictures finished: 100
cycles: 188443
cycles in which a pixel waited: 168791
cycles in which the circuit waited: 49
RESULT: PASS
```

The testbench sends two packets with 100 pictures and compares each digit with the Python model. In the second packet, the receiver takes a digit only now and then.

Keep the numbers of the first packet. We will compare them with the real chip.

## Step 2: the system

Build the block design as in [session 15](../04_with_the_arm/15_dma.md), steps 2 to 4, with these changes:

1. The module is `reader_top`. Give it the name `my` again.
2. The stream has 8 bits this time, one pixel in each cycle. Set this in the DMA: under *Read Channel*, *Stream Data Width* is 8.

   ![A stream with 8 bits](images/reader_dma.png)

   For the write channel you don't need to do anything. Vivado sees the width of your stream.

3. Everything else stays as it was: no Scatter Gather, 26 bits for the length, HP0 switched on.

Generate the bitstream.

> **Faster: let a script click.** By now you have built this system by hand and know what is in it. `labs/15_dma/system.tcl` does the same in one go. Open Vivado without a project, and type in the **Tcl Console** at the bottom:
>
> ```tcl
> source D:/fpga_kv260/labs/15_dma/system.tcl
> set files {17_reader/reader_top.v 15_dma/axil_regs.sv}
> foreach f {digit pool4 dense argmax window3 kernels conv_layer weight_rom fifo reader_axi} {lappend files 17_reader/$f.sv}
> dma_system reader2 reader_top $files 100 8 8
> ```
>
> The last line says: a project `reader2` (the name `reader` is taken since step 1) with the module `reader_top`, 100 MHz, 8 bits in, 8 bits out. Read the script once. Each line is a step that you have done with the mouse.

## Step 3: read digits

1. Name the two files `reader.bit` and `reader.hwh`, and upload them together with `digits.txt` into a new folder `reader` on the board.
2. In a new notebook, load the design and the pictures:

   ```python
   from pynq import Overlay, allocate
   import numpy as np
   ol = Overlay('reader.bit')
   dma, my = ol.dma, ol.my

   data = np.loadtxt('digits.txt', dtype=np.uint8)
   answers, pictures = data[:, 0], data[:, 1:]
   print(pictures.shape)
   ```

3. A function that sends any number of pictures as one packet:

   ```python
   def read_digits(pictures):
       n = len(pictures)
       a = allocate((n, 196), np.uint8)
       b = allocate(n, np.uint8)
       a[:] = pictures
       my.write(0x00, n)
       dma.recvchannel.transfer(b)
       dma.sendchannel.transfer(a)
       dma.sendchannel.wait()
       dma.recvchannel.wait()
       result = np.array(b)
       a.freebuffer()
       b.freebuffer()
       return result
   ```

4. Read all 200:

   ```python
   digits = read_digits(pictures)
   print((digits == answers).sum(), 'of 200 are right')
   print('wrong:', np.nonzero(digits != answers)[0])
   ```

![The first results](images/reader_run.png)

The chip gets 198 right, and it makes the same two mistakes as the model in Python: number 149 and number 167. That is a good sign. A circuit with an error would make other mistakes.

Look at the two difficult ones, and decide for yourself:

```python
from PIL import Image
two = np.hstack([pictures[149].reshape(14, 14), pictures[167].reshape(14, 14)])
print(answers[[149, 167]], digits[[149, 167]])
Image.fromarray(two).resize((560, 280), Image.NEAREST)
```

![The two mistakes](images/reader_wrong.png)

*Fig. 2. Number 149 is a 2, and the network says 8. Number 167 is a 5, and the network says 3.*

## Step 4: compare with the simulation

```python
digits = read_digits(pictures[:100])
for address in (0x40, 0x44, 0x48, 0x4C):
    print(my.read(address))
```

| | Simulation | Board |
|---|---|---|
| pictures | 100 | 100 |
| cycles | 188,439 | 188,439 |
| a pixel waited | 168,791 | 168,791 |
| the circuit waited | 45 | 45 |

Every number is the same, to the last cycle. The counters start with the first pixel, so the time before it, in which Python and the DMA get ready, is not in them.

100 pictures in 1.88 ms are about 53,000 pictures in a second. Is that a lot? In the next session you will see that a single core of the ARM is faster. So there is work to do.

## When something goes wrong

| You see | Reason | What to do |
|---|---|---|
| the simulation ends with `x` or all pictures are wrong | `pictures.txt` wasn't found. There is a warning about `$readmemh` in the log | add it as a simulation source, or give the full path in the testbench |
| `recvchannel.wait()` hangs | the register `0x00` doesn't have the number of pictures that you send | write `n` before each packet |
| the digits are right, but moved by some places | a packet was stopped in the middle | write register `0x00`. This starts everything afresh |
| all digits are wrong | the pixels are in another order, or black and white are changed | the digits must be bright on a dark background, line by line |

## Exercises

### Exercise 1: draw your own digit

**What to do.** Let the chip read a digit that you have drawn with characters.

**Rules.**

- The picture has 14 lines with 14 characters. A dot is black, and everything else is white (255).
- Leave a border of two dots on each side, as in the pictures of `digits.txt`.

**Before you write**, look at a few pictures from the file: `Image.fromarray(pictures[3].reshape(14, 14)).resize((280, 280))`. How thick are the lines?

**Where:** a new cell in your notebook.

**Run:** write a function `from_text(text)` that makes 196 numbers out of a text, and give the result to `read_digits`.

**Done when** the chip reads at least three of your digits correctly, and you have found one that it reads wrongly.

<details>
<summary>Hint</summary>

`text.split()` cuts the text into lines. `read_digits` wants a table, so for a single picture you need `[picture]`.

</details>

<details>
<summary>Solution</summary>

```python
def from_text(text):
    lines = text.split()
    return np.array([0 if c == '.' else 255 for line in lines for c in line], np.uint8)

seven = from_text('''
..............
..............
..#########...
..#########...
.........##...
........##....
.......##.....
.......##.....
......##......
......##......
.....##.......
.....##.......
..............
..............
''')
print(read_digits([seven]))
```

It says 3! The network has learned from handwriting with soft, grey edges. Your hard black and white is new to it, and thin lines or digits in a corner confuse it quickly. This 2 is easier, and the network reads it correctly:

```python
two = from_text('''
..............
..............
....#####.....
...##...##....
........##....
........##....
.......##.....
......##......
.....##.......
....##........
...########...
...########...
..............
..............
''')
print(read_digits([two]))
```

</details>

### Exercise 2: what if the FIFO were smaller? (on paper)

**What to do.** Look at `reader_axi.sv`.

1. The FIFO has 16 places. You want to save some flip-flops and take 4. Which two numbers do you have to change?
2. With 4 places, does the circuit become slower when the DMA is always ready?
3. What happens with only one place, and at most one open picture?

**Done when** you have an answer for all three, with a reason.

<details>
<summary>Solution</summary>

1. `DEPTH(16)` at the FIFO, and the 16 in `!(first && open == 16)`. They belong together. If you change only the first one, digits can get lost.
2. No. Only two pictures are inside at the same time: one goes in while the last one is still being calculated. The FIFO is almost always empty when the DMA is ready.
3. The next picture may start only when the digit of the last one has left. The circuit can no longer work on two pictures at the same time, so it becomes slower. A limit for open work must be at least as large as the number of things that the pipeline can hold.

</details>

## What to remember

- A circuit without `ready` at the output needs a FIFO, and a limit at the entrance.
- Count what goes in and what comes out. The difference is what is still inside.
- When the chip makes the same mistakes as the model, it works.
- Counters inside the circuit let you compare the chip with the simulation.

In [session 18](18_faster.md) you find out what makes it slow.
