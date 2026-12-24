# Session 22: Density and fill

After this session you know why a layout can have too little metal, and you can fill the empty places without making the circuit slower.

> **Before you start:** in a new terminal, type `cd ~/WORKSPACE/backend_design` and `source scripts/setup/env.sh`. You need the run `first` from session 1.

## 1. Too little metal is an error, too

After each metal layer, the factory polishes the surface of the wafer until it's flat. Metal and oxide aren't equally hard. Where there's a lot of metal, the polishing removes a different amount than where there's none.

![Polishing with and without fill](images/density.svg)

*Fig. 1. (a) Without fill, the surface sinks between the wires. (b) With small pieces of metal between them, it stays flat.*

If the surface isn't flat, the next layer isn't flat either, and after five layers the errors add up. So there's a rule: in SKY130, `li1` and `met1` to `met4` should cover 35 to 60% of the area, and `met5` 45 to 76%.

This isn't checked only for the whole chip. A window moves over the layout in small steps, and every position is measured:

![A window moves over the layout](images/windows.svg)

*Fig. 2. The average can be fine while a part of the layout is empty.*

## 2. Measure it

```bash
density.sh first
```

```
block 567 x 982 um
layer   all %  lowest % highest %   rule (whole block)
li1      13.8       3.0      45.8   35 to 60: too little
met1     16.8       3.0      53.3   35 to 60: too little
met2     12.9       0.3      56.8   35 to 60: too little
met3      4.7       0.0      13.1   35 to 60: too little
met4      6.5       0.0      13.3   35 to 60: too little
met5      9.0       5.9      12.4   45 to 76: too little
```

The second column is the whole block. The next two are the emptiest and the fullest window.

> **Guess first:** `drc.sh first` said 0. Why did nobody complain?

<details>
<summary>Answer</summary>

The script checks the rules for shapes only. The density is a rule for the whole chip, and our block is only a part of one. When the block is placed on a chip, the neighbours count, too. So this check is usually done at the very end, with a separate set of rules.

</details>

## 3. Fill the empty places

The setting `FILL=yes` adds pieces of metal in step 7. They aren't connected to anything.

```bash
pnr.sh run fill from=first:6 FILL=yes
density.sh fill
```

```
block 572 x 991 um
layer   all %  lowest % highest %   rule (whole block)
li1      13.6       2.4      45.7   35 to 60: too little
met1     24.1       3.3      53.3   35 to 60: too little
met2     27.5       0.5      56.8   35 to 60: too little
met3     19.3       0.0      41.4   35 to 60: too little
met4     17.9       0.0      39.8   35 to 60: too little
met5     45.3      42.5      48.1   45 to 76: ok
```

The commands are in `scripts/flow/7_finish.tcl`:

```tcl
setMetalFill -layer met1 -windowSize 100 100 -windowStep 50 50 -minDensity 40 -preferredDensity 45 -maxDensity 60 \
  -minWidth 1.0 -maxWidth 5 -minLength 1.0 -maxLength 10 -gapSpacing 0.3 -activeSpacing 0.6
addMetalFill -layer {met1 met2 met3 met4 met5} -timingAware sta -slackThreshold 0.2
```

`activeSpacing` is the distance to a real wire. It's twice as large as the distance between two pieces, because each piece next to a wire adds capacitance. `timingAware` keeps the fill away from the nets of slow paths.

Look at it:

```bash
pnr.sh open fill
```

![Fill between the wires](images/fill.png)

*Fig. 3. Fill in the channel. The rectangles without a connection are fill. The names of the cells are from Innovus.*

Compare the timing, too:

```bash
pnr.sh table first fill
```

The setup slack goes from 0.070 to 0.064 ns, the hold slack from 0.118 to 0.122 ns. That's nothing. Run `drc.sh fill` as well: the fill has to follow the same rules as the wires. We got 0.

## 4. Why is it still too little?

`met5` is fine now. The other layers have more than before, but not enough.

> **Guess first:** which part of the block didn't get any fill?

<details>
<summary>Answer</summary>

The RAMs. They cover three quarters of the area, and the LEF file of the RAM says that `met1` to `met4` are blocked there. Innovus must not add anything inside. `met5` is free above them, and that's why only `met5` reaches its goal.

The low numbers aren't all real, though. Inside the RAM there are layers with less metal than the rule wants. The people who designed the RAM have to take care of this, and factories often have separate density rules for memory.

</details>

## Exercise: what does the fill cost?

**What to do.** Find out what happens if the fill comes closer to the wires and doesn't care about timing.

**Rules.** In `7_finish.tcl`, set `-activeSpacing` to the same value as `-gapSpacing` and remove `-timingAware sta -slackThreshold 0.2`. Change nothing else.

**Before you run it, guess:** by how many ps does the slack change? Look at the capacitance table in session 16 again.

**File:** `scripts/flow/7_finish.tcl`. Restore it afterwards with `git checkout scripts/flow/7_finish.tcl`.

**Run.**

```bash
pnr.sh run fillnear from=first:6 FILL=yes
pnr.sh table first fill fillnear
density.sh fillnear
```

**Done when** you can say which of the two you would use, and why.

<details>
<summary>Solution</summary>

```
run               setup ns   hold ns density %     wire um   cells    DRC
fill                 0.064     0.122    77.045  53475.3600    1619      0
fillnear             0.033     0.122    77.045  53475.3600    1619      0
```

The slack loses 37 ps compared with the layout without fill, instead of 6 ps. And `met1` rises from 24.1 to 27.9%, `met2` from 27.5 to 28.4%, the other layers by about 1% or less. So you pay six times as much for very little additional metal. The first version is better.

</details>

## What to remember

- Too little metal is a problem for the polishing, so there's a lower limit as well.
- Fill is added at the end. It costs capacitance, so keep it away from critical nets.
- After the fill, check timing and DRC again.

Next: [Session 23, LVS on a small cell](../06_lvs/01_lvs_small.md)
