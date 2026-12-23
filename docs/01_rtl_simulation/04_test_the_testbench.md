# Test the testbench

`PASS` only means something if the testbench can also say `FAIL`. The quickest way to find out is to break the design on purpose.

## 1. Run the broken versions

```bash
scripts/sim/run_mutation.sh
```

The script copies the RTL to a temporary folder, makes one small mistake in each copy and simulates it. Your own files are not changed.

```
never_writes: RESULT: FAIL (152 errors)
no_stop_check: RESULT: FAIL (1 errors)
byte_order: RESULT: FAIL (114 errors)
address_bit: RESULT: FAIL (1 errors)
```

Every line must say `FAIL`. The order can change, because the four runs happen at the same time.

| Name | The mistake |
|---|---|
| `never_writes` | The write enable never goes low |
| `no_stop_check` | A bad stop bit is ignored |
| `byte_order` | Data bytes are stored in reverse |
| `address_bit` | The top address bit is not connected to the RAM |

## 2. A bug our first testbench missed

The first version of this testbench passed with `address_bit` broken. With the top bit disconnected, addresses `00` and `80` are the same word. The test wrote and read both, but always read each one back before the other was overwritten, so nothing looked wrong.

The fix was step 7 in the [test list](02_run_simulation.md): after all the writes, read every word again. If two addresses share a word, one of them now holds the wrong value.

This kind of bug is easy to make with memories, since a missing address bit doesn't cause an error message anywhere.

## 3. Try it yourself

Change something in `design/rtl/mem_ctrl.v`, for example make `CAPTURE` happen one cycle later, and run `scripts/sim/run_rtl.sh`. Then undo it:

```bash
git checkout design/rtl/mem_ctrl.v
```
