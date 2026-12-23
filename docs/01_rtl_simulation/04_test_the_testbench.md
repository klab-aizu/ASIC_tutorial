# Break the design on purpose

A testbench that never fails would also print `PASS`. To check ours, run it on designs that are known to be wrong:

```bash
scripts/sim/run_mutation.sh
```

The script makes four copies of the design in a temporary folder and puts one bug in each. All four must fail. They run at the same time, so the order can change:

```
never_writes: RESULT: FAIL (152 errors)
no_stop_check: RESULT: FAIL (1 errors)
byte_order: RESULT: FAIL (114 errors)
address_bit: RESULT: FAIL (1 errors)
```

In `never_writes`, the write enable never goes low. `no_stop_check` ignores a bad stop bit, `byte_order` stores the four bytes the wrong way round, and `address_bit` leaves the top address bit of the RAM unconnected.

## The bug our testbench missed

The first version of the testbench printed `PASS` for `address_bit`.

With the top bit unconnected, addresses `00` and `80` are the same word. The test used both, but it always read one back before writing to the other, so every value it saw was correct.

We fixed it by reading every word again after all the writes:

```verilog
for (i = 0; i < 256; i = i + 1) if (used[i]) read(i[7:0]);
```

By then one of the two has overwritten the other. Only 1 of the 173 bytes comes back wrong.

## Try your own bugs

Swap the `W` and `R` letters in `design/rtl/mem_ctrl.v`, or change `434` to `400` in `design/rtl/uart_sram.v`, then run `run_rtl.sh`. If you find a bug that still passes, please open an issue.

To undo your changes:

```bash
git checkout design/rtl
```
