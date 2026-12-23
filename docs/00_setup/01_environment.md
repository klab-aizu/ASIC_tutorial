# Get the tools running

You need a Linux machine with ModelSim, Genus and Innovus. These guides were run with ModelSim SE 2020.2 and version 23.14 of both Cadence tools, on CentOS 7.9. Chapters 0 and 1 only use ModelSim. The verification chapter also uses Magic, Netgen and KLayout, which it shows you how to install, and the timing and power chapter uses PrimeTime and Library Compiler (we had 2019.12).

Clone the repository. The PDK also needs about 2 GB of disk space.

```bash
cd ~/WORKSPACE
git clone -b sky130-tutorial https://github.com/klab-aizu/ASIC_tutorial.git
cd ASIC_tutorial
```

Every lab installs its tools somewhere different, so you put the paths in a file of your own. Copy the example and open it:

```bash
cp scripts/setup/site.example.sh scripts/setup/site.sh
```

If your lab has a script that sets up all its EDA tools, `site.sh` can be a single line:

```bash
source /path/to/cad_setup.sh
```

Whoever looks after the server can tell you the path. Without such a script, set the tool paths and licence servers by hand, as shown in the example file. Git ignores `site.sh`, so none of this ends up on GitHub.

Then load it:

```bash
source scripts/setup/env.sh
```

Every new terminal needs this line. If you forget it, the other scripts stop and tell you to run it.

`env.sh` names any tool it can't find. If it lists `vsim`, fix the path in `site.sh` and source `env.sh` again. It will also say the PDK is missing, because you [download that next](02_pdk.md).

On a shared server, close ModelSim and Innovus windows when you stop working. An idle window still holds a licence.
