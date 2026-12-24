# Session 3: your design on the board

After this session the LED blinks. You set up the KV260 once, and from then on you load a design with three lines of Python in your web browser.

> **Before you start:** you have the two files from [session 2](02_first_bitstream.md), `top.bit` and `ps.hwh`. If you want to see the light, your LED is ready too. You also need:
>
> - the KV260 with its power supply (12 V, 3 A)
> - a microSD card with 16 GB or more, and a card reader
> - a micro-USB cable that can carry data (some can only charge)
> - an Ethernet cable, and for the installation a network with internet

## How the design gets into the FPGA

An FPGA forgets everything when the power goes off. Somebody has to load the bitstream again each time. On the KV260 the ARM processors can do this. They run Linux from the SD card, like a small computer without a screen.

![From your web browser to the FPGA](images/load.svg)

*Fig. 1. You type in the browser. Everything else happens on the board.*

Two programs on the board help us. **PYNQ** is a Python library that loads bitstreams and talks to the FPGA. **Jupyter** shows Python in a web page, so you don't have to install anything on your computer.

## Step 1: write the SD card

Has somebody already set up your board? Then go to step 4 and try whether Jupyter opens.

1. Download the image *Ubuntu Desktop 22.04 LTS* for the Kria K26 from [ubuntu.com/download/amd](https://ubuntu.com/download/amd). Take 22.04, because the PYNQ version for our Vivado was made for it.
2. Install the [Raspberry Pi Imager](https://www.raspberrypi.com/software/). In spite of its name it can write any image.
3. Choose the file that you have downloaded, and then your SD card. **Everything on the card will be deleted**, so look twice that it is the right one.
4. Write the card, and put it into the slot J11 of the board.

## Step 2: start the board

The first time, you talk to the board over the USB cable. It works without a network, and you see each message while Linux starts.

1. Connect the micro-USB cable to **J4** and to your computer.
2. Connect the Ethernet cable to the board and to your router.
3. Connect the power to **J12**. There is no switch. The board starts at once.
4. On Windows, open the *Device Manager* and look under *Ports (COM & LPT)*. The board brings several new COM ports. Write down their numbers.
5. Open a terminal program, such as [PuTTY](https://www.putty.org), with these settings:

   | Setting | Value |
   |---|---|
   | Connection type | Serial |
   | Serial line | one of the new COM ports |
   | Speed | 115200 |

6. Press **Enter**. If you see `kria login:`, you have the right port. If nothing comes, close the window and try the next one. On our computer the board had COM11 and COM12, and COM11 was the right one.
7. Log in. The user is `ubuntu` and the password is `ubuntu`. Linux asks you for a new password. Nothing appears on the screen while you type it, and that is normal.

Now ask the board for its address:

```bash
ip -4 -br a
```

The line with `eth0` has it, for example `192.168.137.50/24`. The part in front of the `/` is the address. Write it down, because you need it every time. The pictures below use this address, and yours will be another one.

> **When you switch off:** type `sudo shutdown -h now`, wait a moment, and then pull the plug. The SD card can be damaged if Linux is still writing to it.

## Step 3: install PYNQ

This step needs internet and about 25 minutes. Type it in the same window:

```bash
git clone https://github.com/Xilinx/Kria-PYNQ.git
cd Kria-PYNQ/
sudo bash install.sh -b KV260
```

At the end it tells you to connect to port 9090 with your browser.

The script downloads a lot. On our board it stopped once with `Read timed out`, because the network was slow. If this happens to you, start the last line again. The second time it may ask whether it should overwrite the Jupyter configuration. Stay near the keyboard so that you can answer.

## Step 4: open Jupyter

1. Open `http://192.168.137.50:9090/tree` in your browser, with your address. The computer and the board must be in the same network.
2. The password is `xilinx`.

> Everybody in your network can open this page with the same password, and the Python in it may change everything on the board. That is fine at your desk. Don't connect the board directly to the internet.

## Step 5: bring the files to the board

PYNQ needs both files, and it finds the second one by its name. If the bitstream is `blink.bit`, it looks for `blink.hwh` in the same folder. Vivado has given them different names, so we have to repair that first.

1. On your computer, make a folder and copy the two files into it:

   | From `work/blink` | New name |
   |---|---|
   | `blink.runs/impl_1/top.bit` | `blink.bit` |
   | `blink.gen/sources_1/bd/ps/hw_handoff/ps.hwh` | `blink.hwh` |

2. In Jupyter, click **New** and choose **Folder**.

   ![Making a folder](images/new_menu.png)

3. The new folder has the name *Untitled Folder*. Tick it, click **Rename**, and type `blink`.

   ![Changing the name of the folder](images/rename.png)

4. Click the folder to open it. Then click **Upload** on the right and choose both files. Each of them gets a line of its own with a blue button **Upload**. Click both buttons.
5. When both files are there, click **New** and choose **Python 3 (ipykernel)**. A notebook opens in a new tab. Click its name *Untitled* at the top and change it to `blink`.

Your folder should look like this:

![The three files in the folder](images/files.png)

*Fig. 2. The bitstream has 7.8 MB, as on your computer.*

## Step 6: load the design

Connect your LED while the board is off, as in session 2. Start the board again and open the notebook.

A notebook consists of cells. You type Python into a cell and run it with **Shift** and **Enter**. The result appears below it.

Type this into the first cell, and run it:

```python
from pynq import Overlay, Clocks
ol = Overlay('blink.bit')
ol.is_loaded()
```

![The design is loaded](images/loaded.png)

The first time takes a few seconds, most of it for the library. Then the LED changes every half second. This is your counter from session 2, and it is running in real hardware.

PYNQ calls a design an **overlay**. `Overlay(...)` reads the `.hwh` file, sets the clocks as you have chosen them in the block design, and loads the bitstream.

Is Python making the LED blink? Find it out: click **Kernel > Shutdown** in the menu, which stops Python. **Guess first:** what does the LED do?

It goes on blinking. Python has only loaded the circuit. It has nothing to do with the counter.

## Step 7: change the clock

The clock comes from the processor system, and Linux can change it while the circuit is running. If you stopped Python in the last step, click **Kernel > Restart** and run the first cell again.

Run these three cells one after the other. **Guess first:** what does the LED do after the second one?

```python
print(Clocks.fclk0_mhz)
```

```python
Clocks.fclk0_mhz = 50
print(Clocks.fclk0_mhz)
```

```python
ol.download()
print(Clocks.fclk0_mhz)
```

![Three experiments with the clock](images/clock.png)

*Fig. 3. The circuit has not changed, only its clock.*

The counter still counts to 50 million, but each cycle takes twice as long. So the LED changes once in a second. `ol.download()` loads the design again and sets the clock back to 100 MHz.

> **Slower is safe, faster isn't.** Vivado has checked the timing for 100 MHz. With a slower clock, every path has more time. With a faster one nobody has checked anything, and the circuit may give wrong results without a message. PYNQ doesn't warn you about this.

## When something goes wrong

| You see | Reason | What to do |
|---|---|---|
| no text in the terminal | wrong COM port, or a cable that can only charge | try the other ports, then another cable |
| the board doesn't start from the card | the image isn't written correctly, or the boot firmware is too old | write the card again, then read [Firmware Update](https://xilinx.github.io/kria-apps-docs/kv260/2022.1/linux_boot/ubuntu_22_04/build/html/docs/fwupdate.html) in the guide by AMD |
| the browser can't open the page | wrong address, or another network | look at the address again with `ip -4 -br a` |
| `Bitstream file blnk.bit does not exist.` | a typing mistake, or the file is in another folder | compare with the list of files |
| `Unable to find metadata for bitstream` | the `.hwh` file is missing or has another name | give both files the same name |
| `True`, but the LED is dark | the LED is the wrong way round, or at the wrong pin | switch off, turn the LED, and check pins 1 and 5 |

## Exercises

### Exercise 1: numbers (on paper)

**What to do.** Answer without the board.

1. The clock is 25 MHz. How often does the LED of `blink` change?
2. You want 5 changes in a second, without a new bitstream. Which clock do you need? Is this a good idea?
3. In session 2, 7.589 ns were left in the slowest path with a clock of 10 ns. Which clock could the circuit reach, if this were the only thing that matters?
4. You pull the plug and put it in again. Does the LED blink after Linux has started?

**Done when** you have an answer for each question.

<details>
<summary>Solution</summary>

1. 25 million / 50 million = 0.5 times in a second, or once in 2 seconds.
2. 5 x 50 million = 250 MHz. It isn't a good idea, because the timing was checked for 100 MHz. The right way is to change `HALF` and make a new bitstream, or to give Vivado the new clock and let it check.
3. The slowest path needs 10 - 7.589 = 2.411 ns, so about 415 MHz. That is only a rough number. If you really want a faster clock, change it in the block design and look at the timing again.
4. No. The FPGA has forgotten the design, and nobody has loaded it. You have to run the first cell again.

</details>

### Exercise 2: a function for the speed

**What to build.** A Python function `speed(changes)`. It sets the clock so that the LED changes `changes` times in a second.

| Call | Clock | What the LED does |
|---|---|---|
| `speed(2)` | 100 MHz | changes twice in a second |
| `speed(1)` | 50 MHz | changes once in a second |
| `speed(0.1)` | 5 MHz | changes once in 10 seconds |
| `speed(4)` | stays as it was | stays as it was |

**Rules.**

- The clock must stay between 1 and 100 MHz. For everything else, print `not possible` and change nothing.
- At the end, print the clock that you have really got, and the changes in a second that follow from it.

**Before you write**, find the formula for the clock on paper.

**Where:** a new cell in your notebook `blink`.

**Run:** the cell with the function, and then a cell with `speed(1)`. Try all lines of the table, and then `speed(1.5)`.

**Done when** the table is right, and you can explain what you see for `speed(1.5)`.

<details>
<summary>Hint</summary>

One change needs 50 million cycles. For `changes` in a second you need `changes * 50` million cycles in a second.

</details>

<details>
<summary>Solution</summary>

```python
def speed(changes):
    mhz = changes * 50
    if not 1 <= mhz <= 100:
        print('not possible')
        return
    Clocks.fclk0_mhz = mhz
    print(Clocks.fclk0_mhz, 'MHz,', Clocks.fclk0_mhz / 50, 'changes in a second')
```

For `speed(1.5)` you want 75 MHz, but you get 76.92 MHz and a warning about *the closest possible value*. The clock is made from a faster one by dividing it by whole numbers, so only some values exist. This is the same reason why 100 MHz is really 99.999 MHz.

</details>

### Exercise 3: two designs

**What to build.** A second design with a faster LED, and a program that changes between the two every 5 seconds.

1. Open the Vivado project `blink` and change `HALF` in `blink.sv` to `10_000_000`.
2. Click **Generate Bitstream** and check the timing when it is ready.
3. Copy the two files again, now with the names `fast.bit` and `fast.hwh`, and upload them into the same folder.
4. Write a cell that loads `blink.bit`, waits 5 seconds, loads `fast.bit`, waits 5 seconds, and does all of this three times. For each step it prints the name of the design.

**Before you write**, think about this: `Overlay('blink.bit')` reads the `.hwh` file and loads the design. Do you need to read the file every time?

**Done when** you see the LED change its speed every 5 seconds. Then set `HALF` back to `50_000_000`, because the next sessions use `blink.sv` again.

<details>
<summary>Hint</summary>

`Overlay('blink.bit', download=False)` only reads the files. Later, `download()` loads the design. For the pause, take `time.sleep(5)`.

</details>

<details>
<summary>Solution</summary>

```python
import time

slow = Overlay('blink.bit', download=False)
fast = Overlay('fast.bit', download=False)

for i in range(3):
    slow.download()
    print('blink', slow.is_loaded(), fast.is_loaded())
    time.sleep(5)
    fast.download()
    print('fast ', slow.is_loaded(), fast.is_loaded())
    time.sleep(5)
```

Only one of the two is loaded at any time. A new bitstream replaces the whole FPGA part, also when the design is small. Linux and your notebook go on running, because they are in the processor system.

</details>

## What to remember

- The FPGA is empty after each start. A program on the ARM processors loads the design.
- PYNQ needs a `.bit` and a `.hwh` file with the same name.
- Once it is loaded, the circuit runs without Python.
- You may make the clock slower. For a faster clock, Vivado has to check the timing again.

In [session 4](04_vio.md) you look into the running circuit from your computer, with buttons and LEDs on the screen.
