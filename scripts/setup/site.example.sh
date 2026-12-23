# Copy to site.sh and edit. site.sh is ignored by Git, so licence settings never get pushed.
# If your lab has one setup script for all tools, this line is enough:
#   source /path/to/cad_setup.sh
#
# Otherwise set the paths and licence variables yourself:
#   export PATH=/path/to/modelsim/bin:/path/to/genus/bin:/path/to/innovus/bin:$PATH
#   export CDS_LIC_FILE=port@server
#   export MGLS_LICENSE_FILE=port@server
#
# Magic, Netgen and KLayout for the verification chapter:
#   export PATH=$PATH:~/WORKSPACE/eda_tools/sky130/bin
#
# Only needed if the PDK is not in ~/WORKSPACE/pdk/sky130:
#   export PDK_ROOT=/path/to/sky130
