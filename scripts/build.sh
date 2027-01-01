#!/usr/bin/env bash
# Build the Flounder x86_64 images.
set -euo pipefail

SRC="${FLOUNDER_SRC:-$HOME/flounder-src}"
JOBS="${JOBS:-$(nproc)}"
VARIANT="${VARIANT:-trunk_staging-userdebug}"
CCACHE_DIR="${CCACHE_DIR:-$SRC/../ccache}"
CCACHE_EXEC="${CCACHE_EXEC:-$(command -v ccache || true)}"

# ccache through the Soong CC_WRAPPER (see docs/BUILD.md). Soong's ccache
# support is only the env vars it forwards; CC_WRAPPER is what actually wraps
# clang/clang++. Make modules use CCACHE_EXEC + USE_CCACHE.
if [ -n "$CCACHE_EXEC" ] && [ "${USE_CCACHE:-1}" != "0" ]; then
  mkdir -p "$CCACHE_DIR"
  export CCACHE_DIR CCACHE_EXEC USE_CCACHE=1 CC_WRAPPER="$CCACHE_EXEC"
  export CCACHE_COMPILERCHECK=content
  export CCACHE_SLOPPINESS=time_macros,include_file_mtime,file_macro
  export CCACHE_BASEDIR=/
  export CCACHE_CPP2=true
  [ -f "$CCACHE_DIR/ccache.conf" ] || "$CCACHE_EXEC" --set-config max_size=50G >/dev/null 2>&1 || true
  echo "== ccache enabled: $CCACHE_EXEC ($CCACHE_DIR)"
else
  echo "== ccache disabled (USE_CCACHE=0 or ccache not found)"
fi

cd "$SRC"
source build/envsetup.sh
lunch "flounder_x86_64-${VARIANT}"
m -j"$JOBS"

echo "== images are under out/target/product/vsoc_x86_64/"
