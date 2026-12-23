# Tools and environment

You need a Linux machine with the tools below. The guides were run on CentOS 7.9.

| Step | Tool | Version used here |
|---|---|---|
| Simulation | ModelSim SE | 2020.2 |
| Synthesis | Cadence Genus | 23.14 |
| Place and route | Cadence Innovus | 23.14 |

Chapters 0 and 1 only need ModelSim. The script will tell you if Genus or Innovus is missing, and you can ignore that for now.

## 1. Get the files

```bash
cd ~/WORKSPACE
git clone -b sky130-tutorial https://github.com/klab-aizu/ASIC_tutorial.git
cd ASIC_tutorial
```

## 2. Tell the scripts where your tools are

Tool paths and licence servers are different at every site, so they live in one file that Git ignores.

```bash
cp scripts/setup/site.example.sh scripts/setup/site.sh
```

Open `site.sh` in an editor. If your lab has a setup script for its EDA tools, one line is enough:

```bash
source /path/to/cad_setup.sh
```

Ask your administrator for the path if you don't know it.

## 3. Load the environment

```bash
source scripts/setup/env.sh
```

Do this in every new terminal. It loads `site.sh` and sets the variables the other scripts use:

| Variable | Points to |
|---|---|
| `TUT_ROOT` | this repository |
| `PDK` | the SKY130 PDK |
| `SC`, `SRAM`, `IO` | standard cells, RAM macros and I/O pads inside the PDK |

At this point it prints `PDK not found`. The [next guide](02_pdk.md) fixes that.

## Common problems

**`vsim is not in PATH`**: `site.sh` is missing or has the wrong path. Fix it, then source `env.sh` again.

**A script stops with `Run: source scripts/setup/env.sh`**: you opened a new terminal and skipped step 3.

**Sharing a server**: close GUI tools when you finish. An idle window still holds a licence that someone else may be waiting for.
