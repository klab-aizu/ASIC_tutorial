#!/bin/bash
# Download the SKY130 standard cells: part of the prebuilt open PDK. No admin rights needed.
set -e
VER=ff08c23db8359afce3f134c454e7930586d0641c
URL=https://github.com/fossi-foundation/ciel-releases/releases/download/sky130-$VER
DEST=${PDK_ROOT:-$HOME/WORKSPACE/pdk/sky130}
[ -d "$DEST/sky130A/libs.ref/sky130_fd_sc_hd/lib" ] && { echo "Already installed in $DEST"; exit 0; }
ZSTD=$(command -v zstd || ls ~/miniconda3/bin/zstd 2>/dev/null) || { echo "zstd not found. Try: conda install zstd"; exit 1; }
mkdir -p "$DEST"; TMP=$(mktemp -d "$DEST/dl.XXXX"); trap 'rm -rf "$TMP"' EXIT
for f in common sky130_fd_sc_hd; do
  echo "$f"
  curl -sSfL -o "$TMP/$f.tar.zst" "$URL/$f.tar.zst"
  "$ZSTD" -dc "$TMP/$f.tar.zst" | tar xf - -C "$DEST"
done
echo "Done: $DEST"
