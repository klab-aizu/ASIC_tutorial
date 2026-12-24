# Setup

After this guide all tools start in your terminal, and the files of the factory are on your disk. You need about an hour, most of it for downloads.

## What you need

| Tool | Version we used | What for |
|---|---|---|
| Innovus | 23.14 | sessions 1 to 18, 26 to 28 |
| PrimeTime and Library Compiler | 2019.12 | session 28 |
| Magic, Netgen, KLayout | 8.3.465, from conda, 0.30.14 | sessions 4 and 19 to 28 |

Innovus, PrimeTime and Library Compiler are commercial, and your lab has to have a licence. The other three are free. If you only want to learn how to draw a layout and check it, sessions 4, 19, 20 and 23 need nothing but the free tools.

Our machine runs CentOS 7.9. You also need a screen for the windows. If the tools are on a server, use VNC, or log in with `ssh -X`. VNC is much faster with layouts, and it keeps running when your connection breaks.

## 1. Get the files of the course

Type these lines in a terminal:

```bash
mkdir -p ~/WORKSPACE
cd ~/WORKSPACE
git clone -b backend-in-depth --single-branch https://github.com/klab-aizu/ASIC_tutorial.git backend_design
cd backend_design
```

| Folder | What's in it |
|---|---|
| `docs/` | the sessions |
| `design/` | the two circuits that we turn into a layout |
| `labs/` | files for the exercises |
| `scripts/` | everything you run |
| `work/` | everything the tools write. You can delete it at any time. |

## 2. Install the free tools

Conda installs all three without admin rights. If the command `conda` doesn't exist on your machine, install [Miniconda](https://docs.conda.io) first, which works without admin rights, too. The installation of the tools takes 5 to 10 minutes:

```bash
conda create -p ~/WORKSPACE/eda_tools/sky130 --override-channels -c litex-hub -c conda-forge magic netgen klayout
```

## 3. Tell the scripts where your tools are

The paths and the address of the licence server are different in every lab, so they go into a file of your own. Copy the example and open it in an editor:

```bash
cp scripts/setup/site.example.sh scripts/setup/site.sh
gedit scripts/setup/site.sh
```

If your lab has one script that sets up all its EDA tools, two lines are enough:

```bash
source /path/to/cad_setup.sh
export PATH=$PATH:~/WORKSPACE/eda_tools/sky130/bin
```

Otherwise follow the comments in the example. The second line puts the free tools at the end of `PATH`, so that the Python that conda installs with them does not replace the one your other tools use.

Git ignores `site.sh`. This repository is public, and the address of a licence server shouldn't be on the internet.

## 4. Load the settings

```bash
source scripts/setup/env.sh
```

Do this in every new terminal, from the folder `backend_design`. The file sets a few variables which all scripts use:

| Variable | Points to |
|---|---|
| `TUT_ROOT` | this repository |
| `PDK` | the files of the factory |
| `SC`, `SRAM` | the standard cells and the RAMs in it |

At the moment it says that it can't find the PDK. That's next.

## 5. Download the PDK

A *PDK* (process design kit) is everything a factory tells its customers: the cells, their delays, the layers, and the design rules. SKY130 is an open one. It belongs to a process with 130 nm transistors, and anybody may download it:

```bash
scripts/setup/get_pdk.sh
```

It needs about 2 GB of disk space in `~/WORKSPACE/pdk/sky130`. If you did the RTL course or the SKY130 tutorial, you have it already, and the script says so.

The timing file of the RAM has one number that no real wire can fulfil. A second script writes a corrected copy into `work/lib`:

```bash
scripts/setup/make_ram_lib.sh
```

The number is the longest rise time that the RAM accepts at its inputs. The file says 0.04 ns. The cells of SKY130 can't drive a wire that fast, and the tables in the same file go on well beyond it, so we allow 0.5 ns.

## 6. Check everything

```bash
scripts/setup/check.sh
```

You should see this:

```
ok     innovus            place and route
ok     pt_shell           timing, session 28
ok     lc_shell           timing libraries, session 28
ok     magic              layout and DRC
ok     netgen             LVS
ok     klayout            layout
ok     python3            small scripts
ok     sky130_fd_sc_hd    PDK library
ok     sky130_sram_macros PDK library
ok     sky130_fd_pr       PDK library
ok     RAM timing         library prepared
ok     display            windows can open
ok     disk               217 GB free
Everything is ready.
```

A tool can be there and still not start, because it gets no licence. This starts Innovus and PrimeTime once:

```bash
scripts/setup/check.sh licence
```

## If something doesn't work

| What you see | Reason | What to do |
|---|---|---|
| `Run: source scripts/setup/env.sh` | a new terminal | do what it says |
| `MISS innovus` | the folder isn't in `PATH` | check the path in `site.sh`, then source `env.sh` again |
| `MISS display` | no screen | use VNC or `ssh -X`, then check `echo $DISPLAY` |
| a message about a licence | wrong server, or all licences are in use | check the variable, or ask who is using the tool |
| `Permission denied` for a script | it isn't executable | `chmod +x` and the name of the script |

On a shared server, close Innovus when you stop working. An idle window still holds a licence.

Next: [Session 1, from gates to a layout](../01_basics/01_from_gates_to_layout.md)
