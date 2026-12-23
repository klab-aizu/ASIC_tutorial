# Check the result

The reports are in `work/pnr/rpt`.

## Timing

| | Corner | Worst slack |
|---|---|---|
| Setup | slow cells, 100 °C, 1.60 V | 8.075 ns |
| Hold | fast cells, -40 °C, 1.95 V | 0.157 ns |

The slowest path is the same one as in synthesis, from the RAM to `u_ctrl/out_reg[6]`. Unpack the full report with:

```bash
zcat work/pnr/rpt/final_setup_reg2reg.tarpt.gz | less
```

Setup and hold need different corners. Slow cells make a signal arrive too late, and fast ones make it arrive too early. A setup problem can be fixed on the finished chip by lowering the clock frequency, but a hold problem can't.

Two things make these numbers less exact than they look. The RAM is typical in both corners, because it has no other `.lib` file. The wire delays come from the basic layer data in the LEF file, since we have no Cadence extraction file for SKY130.

## Design rules

`drc.rpt` and `antenna.rpt` should both report no violations. Innovus only checks the wires and the abstract view of each cell, so this does not replace a DRC on the finished GDS.

## Connectivity

`connectivity.rpt` ends with more than 7000 messages, which looks alarming. Check which nets they are about:

```bash
grep -v VNB work/pnr/rpt/connectivity.rpt | grep "^Net" | cut -d: -f1 | sort | uniq -c
```

Only `VGND` and `VPWR` appear. The signal nets have no opens.

The `VGND` messages come from `VNB`, the substrate pin of each cell. On the chip, all of these are joined through the silicon, but Innovus only follows metal and reports them as separate pieces. The `dangling Wire` messages are power stripes that end just after their last connection.

An open in the real power grid would be easy to miss among these messages. [LVS](../04_verification/03_lvs.md) compares the finished layout with the netlist and gives a clear answer. For this layout it finds no difference.

## Output files

| File in `work/pnr/out` | Used for |
|---|---|
| `uart_sram.gds` | the layout, for DRC and LVS |
| `uart_sram.v` | gate-level simulation |
| `uart_sram.sdf` | delays for that simulation |
| `uart_sram_pg.v` | the netlist with power pins, for LVS |
| `uart_sram.def` | the layout for other place and route tools |

Next: [simulate the finished netlist](../04_verification/01_gate_simulation.md)
