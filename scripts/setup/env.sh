# Source this file at the start of every session:  source scripts/setup/env.sh
export TUT_ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
# Your own site settings (tool paths, licences) go in site.sh. Git ignores that file.
[ -f "$TUT_ROOT/scripts/setup/site.sh" ] && source "$TUT_ROOT/scripts/setup/site.sh"
export PDK_ROOT=${PDK_ROOT:-$HOME/WORKSPACE/pdk/sky130}
export SC=$PDK_ROOT/sky130A/libs.ref/sky130_fd_sc_hd    # the standard cells
