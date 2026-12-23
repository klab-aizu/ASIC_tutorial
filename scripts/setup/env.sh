# Source this file at the start of every session:  source scripts/setup/env.sh
export TUT_ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
# Your own site settings (EDA tool paths, licences) go in site.sh. Git ignores that file.
[ -f "$TUT_ROOT/scripts/setup/site.sh" ] && source "$TUT_ROOT/scripts/setup/site.sh"
export PDK_ROOT=${PDK_ROOT:-$HOME/WORKSPACE/pdk/sky130}
export PDK=$PDK_ROOT/sky130A
export SC=$PDK/libs.ref/sky130_fd_sc_hd            # standard cells
export SRAM=$PDK/libs.ref/sky130_sram_macros       # RAM macros
export IO=$PDK/libs.ref/sky130_fd_io               # I/O pads
export RAM_NAME=sky130_sram_1kbyte_1rw1r_32x256_8
export RAM_LIB=$TUT_ROOT/work/lib/${RAM_NAME}_TT.lib   # made by scripts/setup/make_ram_lib.sh
[ -d "$PDK" ] || echo "PDK not found in $PDK_ROOT. Run scripts/setup/get_pdk.sh"
for t in vsim genus innovus; do command -v $t > /dev/null || echo "$t is not in PATH. Check scripts/setup/site.sh"; done
