# Is the test good enough

After this guide you can measure what a testbench has tested, and you know what that number can't tell you.

## Measure the coverage

ModelSim can record which parts of the design were used:

```bash
cd $TUT_ROOT
scripts/sim/run_coverage.sh
```

`work/sim_cov/summary.txt` has a table for each module. Here is the one for `mem_ctrl`:

```
    Enabled Coverage              Bins      Hits    Misses  Coverage
    Branches                        33        31         2    93.93%
    Conditions                       8         6         2    75.00%
    FSM States                       8         8         0   100.00%
    FSM Transitions                 21        11        10    52.38%
    Statements                      43        43         0   100.00%
    Toggles                        162       162         0   100.00%
```

| Kind | Question it answers |
|---|---|
| Statements | Was every line executed? |
| Branches | Did every `if` and `case` go every way? |
| Conditions | Did every part of a condition decide the result at least once? |
| FSM | Was every state visited, and every change between states? |
| Toggles | Did every bit go from 0 to 1 and back? |

100% of the statements looks good, but only half of the state transitions were tested.

## Look at what is missing

`missed.txt` lists every miss. You can also open the result in ModelSim:

```bash
scripts/sim/run_coverage.sh gui
```

ModelSim can draw the states of the controller:

```tcl
fsm view cov:/tb_uart_sram/dut/u_ctrl/state
```

![The states of mem_ctrl, with untested transitions in red](images/coverage.png)

The number after each state says how often it was visited, and the numbers on the arrows say how often each transition was taken. The red arrows have a count of 0. You can zoom in to read them. For the other modules, double click an entry in the FSM List window (`view fsmlist`).

Decide for each miss whether the test is too weak or the case can't happen:

`cnt[9]` never changes in `uart_rx` and `uart_tx`. The counter has 10 bits but stops at 433, and 9 bits reach 511. So the top bit can't change. The test is fine, and we found a flip-flop in each module that we don't need.

"All False" is missing in the `case` statements. That would be a state that isn't in the list, and all states are in it. It can't happen.

`WDATA -> SEND` in `mem_ctrl` is a real hole. The controller goes there when a damaged byte arrives in the middle of a write. Our test only damages the first byte of a command. The same is true for `ADDR -> SEND`.

`ACCESS -> SEND` and `WAIT -> SEND` can't happen. They would need a damaged byte in exactly this cycle, but the last byte has just ended, and the next one takes thousands of cycles.

The two missing conditions are in line 54, `if (!tx_busy && !tx_start)`. The controller always arrives there when the transmitter is free, so it never has to wait. The check is only a precaution.

Several transitions to `IDLE` are missing too. They belong to a reset in the middle of a command, which we don't test either.

## Close a hole

Add this to `design/tb/tb_uart_sram.v`, below the line `send("R", 0); expect_byte("?");` near the end:

```verilog
    send("W", 1); send(8'h10, 1); send(8'hAA, 0); expect_byte("?");   // damaged byte inside a write
```

Run the coverage again. The test should pass with 174 bytes, and `WDATA -> SEND` is gone from `missed.txt`. To go back to the original, type `git checkout design/tb`.

## What coverage doesn't show

Coverage counts what was executed. It doesn't know whether anybody checked the result. The receiver from [the debugging lab](05_debugging.md) had full statement coverage too, and its bug depended on the speed of the PC, which isn't a line of code.

So also ask the opposite question: would the test notice a mistake? This script puts one bug at a time into the design and runs the test:

![Break the design, run the test, and expect it to fail](images/mutation.svg)

*Fig. 1. A good test passes with the correct design and fails with a bug. If it passes with a bug, the test has a hole.*

```bash
scripts/sim/run_mutation.sh
```

```
never_writes: RESULT: FAIL (152 errors)
no_stop_check: RESULT: FAIL (1 errors)
byte_order: RESULT: FAIL (114 errors)
address_bit: RESULT: FAIL (1 errors)
```

All four must fail. The order can change, because they run at the same time.

`address_bit` leaves the top address bit of the RAM unconnected, so addresses `00` and `80` are the same word. The first version of our testbench printed `PASS` for it. It used both addresses, but it always read one back before writing the other. We fixed it by reading every word again at the end:

```verilog
for (i = 0; i < 256; i = i + 1) if (used[i]) read(i[7:0]);
```

By then one of the two has overwritten the other, and 1 of the 173 bytes comes back wrong.

## A checklist for your test

1. The test decides by itself whether it passed.
2. It fails when you break the design.
3. Statements and branches are near 100%, and you can explain every miss.
4. The limits are tested: first and last address, all zeros, all ones.
5. Wrong inputs are tested too, and the design recovers from them.
6. Timing from outside varies, as it does in reality.

## Exercises

1. Add a test for `ADDR -> SEND`.
2. Add a reset in the middle of a write. What should the chip do with the next command?
3. Think of a bug that our test doesn't find, put it in, and improve the test until it does. If you find one we should fix, please open an issue.

<details>
<summary>Answers</summary>

1. `send("R", 1); send(8'h10, 0); expect_byte("?");`
2. The chip should forget the unfinished write and answer the next command normally. Note that `rxd` must be 1 when the reset ends, or the receiver takes it for a start bit.

   ```verilog
   send("W", 1); send(8'h20, 1); send(8'hAA, 1);        // an unfinished write
   rst_n = 0; #(5*TCK) rst_n = 1; #(5*TCK);
   read(8'h00);                                         // works as usual
   ```

</details>

Next: [what synthesis does](../02_synthesis/01_what_synthesis_does.md)
