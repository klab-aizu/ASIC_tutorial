# Get the tools running

You need a Linux machine with ModelSim, Genus and Innovus. I used ModelSim SE 2020.2 and version 23.14 of the two Cadence tools, on CentOS 7.9. ModelSim alone will get you through the first two chapters, so don't worry if the others aren't sorted out yet.

Clone the repository somewhere with a few gigabytes free. The PDK is going to need about 2 GB.

```bash
cd ~/WORKSPACE
git clone -b sky130-tutorial https://github.com/klab-aizu/ASIC_tutorial.git
cd ASIC_tutorial
```

Every lab installs its tools in different places, so the scripts read those paths from a file you write yourself. Copy the example and open it:

```bash
cp scripts/setup/site.example.sh scripts/setup/site.sh
```

Most labs already have a script that sets everything up. If yours does, `site.sh` can be a single line:

```bash
source /path/to/cad_setup.sh
```

If you don't know the path, ask whoever looks after the server. The example file also shows how to set the paths and licence servers by hand. Git ignores `site.sh`, so nothing in it ends up on GitHub.

Now load it:

```bash
source scripts/setup/env.sh
```

You'll need this line in every new terminal. When you forget, the other scripts stop and tell you to run it.

Right now it will complain that the PDK is missing, which is the [next thing to fix](02_pdk.md). It also names any tool it can't find. If `vsim` is on that list, the path in `site.sh` is wrong; correct it and source `env.sh` again.

If you share the server with other people, close your GUI windows when you're done for the day. A ModelSim or Innovus window left open overnight keeps its licence, and somebody else may be stuck waiting for it.
