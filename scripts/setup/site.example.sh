# Copy to site.sh and edit. site.sh is ignored by Git, so licence settings never get pushed.
# If your lab has one setup script for all tools, this line is enough:
#   source /path/to/cad_setup.sh
#
# Otherwise set the paths and licence variables yourself:
#   export PATH=/path/to/modelsim/bin:/path/to/genus/bin:$PATH
#   export CDS_LIC_FILE=port@server
#   export MGLS_LICENSE_FILE=port@server
#
# From session 17 on, for PrimeTime (pt_shell) and Library Compiler (lc_shell) from Synopsys:
#   export PATH=/path/to/prime/bin:/path/to/lc/bin:$PATH
#   export SYNOPSYS_LC_ROOT=/path/to/lc
#   export SNPSLMD_LICENSE_FILE=port@server
#
# Only needed if the PDK is not in ~/WORKSPACE/pdk/sky130:
#   export PDK_ROOT=/path/to/sky130
