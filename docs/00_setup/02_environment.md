# Get the tools running

After this guide all tools start in your terminal, and you know where to look when one of them doesn't.

## What you need

| Tool | Version we used | Chapters |
|---|---|---|
| ModelSim | SE 2020.2 | 1, 4, 5, 6 |
| Genus | 23.14 | 2, 5, 6 |
| Innovus | 23.14 | 3, 5, 6 |
| PrimeTime and Library Compiler | 2019.12 | 5, 6 |
| Magic, Netgen, KLayout | 8.3.465, from conda, 0.30.14 | 4, 6 |

The first four are commercial, and your lab has to have a licence. The last three are free, and [chapter 4](../04_verification/02_inside_the_gds.md) shows you how to install them. Our machine runs CentOS 7.9.

You also need a screen for the windows. If the tools are on a server, use VNC, or log in with `ssh -X`. VNC is much faster with layouts, and it keeps running when your connection breaks.

## Get the files

```bash
mkdir -p ~/WORKSPACE
cd ~/WORKSPACE
git clone -b sky130-in-depth https://github.com/klab-aizu/ASIC_tutorial.git
cd ASIC_tutorial
```

| Folder | What's in it |
|---|---|
| `docs/` | the guides |
| `design/` | the Verilog, the testbench and the constraints |
| `scripts/` | one folder for each tool |
| `work/` | everything the tools write. You can delete it at any time. |

## How a terminal finds a program

When you type `innovus`, the shell looks through a list of folders. This list is a variable called `PATH`:

```bash
echo $PATH
which innovus
```

`which` prints the place where it found the program. If it finds nothing, the folder of the tool isn't in the list.

The tools also ask a licence server for permission at every start. Another variable tells them where the server is, for example `CDS_LIC_FILE=port@server` for Cadence.

## Your settings

Both things are different in every lab, so they go into a file of your own. Copy the example and open it:

```bash
cp scripts/setup/site.example.sh scripts/setup/site.sh
```

If your lab has a script that sets up all its EDA tools, `site.sh` can be a single line:

```bash
source /path/to/cad_setup.sh
```

Whoever looks after the server can tell you the path. Without such a script, set the paths and licence servers by hand, as shown in the example.

Git ignores `site.sh`. This repository is public, and the address of a licence server shouldn't be on the internet.

## Load them

```bash
source scripts/setup/env.sh
```

Do this in every new terminal. `source` runs the file in your current shell, so the variables stay. With `bash scripts/setup/env.sh` they would be gone as soon as the script ends.

**All commands in the guides start in the top folder of the repository.** In some guides you go into a folder below `work/`. If a script then says `No such file or directory`, type `cd $TUT_ROOT` to come back.

`env.sh` loads your `site.sh` and sets a few variables that all other scripts use:

![site.sh and env.sh prepare the terminal for the tools](images/environment.svg)

*Fig. 1. `site.sh` holds the settings of your lab, `env.sh` is the same for everybody. Together they set the variables that the scripts use.*

| Variable | Points to |
|---|---|
| `TUT_ROOT` | this repository |
| `PDK` | the process files, see the next guide |
| `SC`, `SRAM`, `IO` | the standard cells, the RAM and the pads inside the PDK |

## Check everything

```bash
scripts/setup/check.sh
```

It prints one line for each thing the tutorial needs. At the moment, four libraries are marked `MISS`. You [download them next](03_pdk.md). Magic, Netgen and KLayout may say `later`, which is fine until chapter 4.

A tool can be there and still not start, because it gets no licence. This takes about 20 seconds and starts each one:

```bash
scripts/setup/check.sh licence
```

## If something doesn't work

| What you see | Reason | What to do |
|---|---|---|
| `command not found` | the folder isn't in `PATH` | check the path in `site.sh`, then source `env.sh` again |
| `Run: source scripts/setup/env.sh` | a new terminal | do what it says |
| a message about a licence | wrong server, or all licences are in use | check the variable, or ask who is using the tool |
| `cannot open display` | no screen | use VNC or `ssh -X`, then check `echo $DISPLAY` |
| `Permission denied` for a script | it isn't executable | `chmod +x` and the name of the script |
| a script stops and names a log | the tool failed | `grep -i error` in that log, and start with the first one |

The last line is the most useful habit in this whole tutorial. One mistake often causes a hundred messages, and only the first one tells you what happened.

On a shared server, close the windows of ModelSim, Genus and Innovus when you stop working. An idle window still holds a licence.

## Exercises

1. Run `source scripts/setup/env.sh`, then `echo $PDK`. Open a second terminal and run only the `echo`. What do you see, and why?
2. Which programs do you find with `which genus` and `which python`? Do they come from the same place?

<details>
<summary>Answers</summary>

1. The second terminal prints an empty line. Each terminal has its own variables.
2. `genus` is in the folder of your lab's tools, and `python` is part of Linux, usually in `/usr/bin`. If `python` is somewhere else, one of the setup scripts has put its own version first. That can break other programs.

</details>

Next: [the PDK](03_pdk.md)
