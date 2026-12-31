#!/usr/bin/env bash
# Build the Flounder x86_64 images.
set -euo pipefail

SRC="${FLOUNDER_SRC:-$HOME/flounder-src}"
JOBS="${JOBS:-$(nproc)}"
VARIANT="${VARIANT:-trunk_staging-userdebug}"

cd "$SRC"
source build/envsetup.sh
lunch "flounder_x86_64-${VARIANT}"
m -j"$JOBS"

echo "== images are under out/target/product/vsoc_x86_64/"
