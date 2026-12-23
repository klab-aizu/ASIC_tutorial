# Break it on purpose

So the simulation says `PASS`. Would it have said `FAIL` if the design were wrong? Let's find out:

```bash
scripts/sim/run_mutation.sh
```

This makes four copies of the design in a temporary folder, puts one bug in each, and runs our testbench on them. Your own files aren't touched. You want to see four failures, in any order:

```
never_writes: RESULT: FAIL (152 errors)
no_stop_check: RESULT: FAIL (1 errors)
byte_order: RESULT: FAIL (114 errors)
address_bit: RESULT: FAIL (1 errors)
```

In `never_writes`, the write enable never goes low. `no_stop_check` ignores a bad stop bit, `byte_order` stores the four bytes the wrong way round, and `address_bit` leaves the top address bit of the RAM unconnected.

## The one that got away

When I first ran this, `address_bit` came back with `PASS`.

With the top bit missing, addresses `00` and `80` are really the same word. The testbench did use both of them. But it always read a word back before writing to its twin, so every value it saw was correct.

The fix is these lines at the end of the test. They read everything once more after all the writing is done:

```verilog
for (i = 0; i < 256; i = i + 1) if (used[i]) read(i[7:0]);
```

By then one of the twins has overwritten the other, and the wrong value shows up. It only causes a single error out of 173 bytes, so it's easy to see how a bug like this could make it onto a chip.

## Your turn

Make your own bug. Swap the `W` and `R` letters in `design/rtl/mem_ctrl.v`, or change `434` to `400` in `design/rtl/uart_sram.v`, and see what `run_rtl.sh` has to say. If you find one that still passes, you've found a hole in the testbench, and I'd like to hear about it.

To put everything back:

```bash
git checkout design/rtl
```
