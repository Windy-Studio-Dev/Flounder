#!/usr/bin/env bash
# Pre-build audit for Flounder on the Linux build host.
#
# Catches the pitfalls that previously cost hours of compile time:
# missing apt packages, low ulimit, AOSP tree incomplete, Digitalis not in the
# tree, wrong line endings, etc. Read-only: prints PASS/FAIL/WARN and exits
# non-zero if any FAIL is found.
set -uo pipefail

SRC="${FLOUNDER_SRC:-$HOME/flounder-src}"
FAIL=0
WARN=0

pass() { echo "  PASS  $*"; }
fail() { echo "  FAIL  $*"; FAIL=$((FAIL + 1)); }
warn() { echo "  WARN  $*"; WARN=$((WARN + 1)); }

echo "== Flounder preflight ($(date))"
echo "   src = $SRC"

echo "-- host tools --"
for t in git repo python3 java javac make gcc g++ gperf pkg-config file zstd xsltproc \
         bc bison flex ccache rsync unzip zip curl lz4 cpio; do
  if command -v "$t" >/dev/null 2>&1; then
    pass "$t"
  else
    fail "$t missing"
  fi
done

echo "-- apt build deps --"
missing_pkgs=""
for p in libssl-dev libelf-dev libxml2-utils bison flex gperf libncurses-dev \
         zlib1g-dev libx11-dev libreadline-dev libgl1-mesa-dev lib32z1-dev \
         libc6-dev-i386 lib32ncurses-dev x11proto-core-dev xsltproc fontconfig \
         lz4 zstd cpio kmod bc unzip python3; do
  if command -v dpkg >/dev/null 2>&1 && dpkg -s "$p" >/dev/null 2>&1; then :; else
    missing_pkgs="$missing_pkgs $p"
  fi
done
if [ -n "$missing_pkgs" ]; then
  fail "missing apt packages:$missing_pkgs"
else
  pass "all probed apt packages installed"
fi

echo "-- resources --"
ulimit -n | awk '{ if ($1 < 32768) { print "  WARN  ulimit -n = " $1 " (recommend 65536)" } else print "  PASS  ulimit -n = " $1 }'
[ "$(ulimit -n)" -lt 32768 ] && WARN=$((WARN + 1))
mem_gb=$(( $(free -m 2>/dev/null | awk '/^Mem:/{print $2}' || echo 0) / 1024 ))
if [ "$mem_gb" -ge 32 ]; then pass "RAM ${mem_gb} GB"; else warn "RAM ${mem_gb} GB (< 32 GB may OOM)"; fi
avail_gb=$(df -BG --output=avail "$SRC" 2>/dev/null | tail -1 | tr -dc '0-9' || echo 0)
if [ "${avail_gb:-0}" -ge 300 ]; then pass "free disk ${avail_gb} GB"; else warn "free disk ${avail_gb} GB (< 300 GB)"; fi

echo "-- java --"
jv=$(java -version 2>&1 | head -1)
if echo "$jv" | grep -qE '"(17|21|23)'; then pass "JDK: $jv"; else warn "JDK: $jv (AOSP 17 expects 21)"; fi

echo "-- AOSP tree --"
if [ -d "$SRC/.repo" ]; then pass ".repo present"; else fail "no .repo under $SRC"; fi
for d in build/make device/google/cuttlefish frameworks/libs/binary_translation \
         frameworks/libs/native_bridge_support kernel; do
  if [ -d "$SRC/$d" ]; then pass "$d synced"; else fail "$d missing (repo sync incomplete)"; fi
done
if [ -f "$SRC/.repo/local_manifests/flounder.xml" ]; then pass "local manifest installed"; else fail "local manifest missing"; fi

echo "-- Digitalis --"
BT="$SRC/frameworks/libs/binary_translation"
if [ -f "$BT/enable_arm64_to_x86_64.mk" ]; then pass "enable_arm64_to_x86_64.mk present"; else fail "enable_arm64_to_x86_64.mk missing"; fi
if grep -qi 'digitalis' "$BT/README.md" 2>/dev/null || [ -f "$BT/berberis_config.mk" ]; then
  pass "binary_translation looks like Digitalis/Berberis"
else
  fail "binary_translation is not Digitalis (local manifest not applied?)"
fi
if grep -q 'kAndroidMmapNoreserve' "$BT/base/include/berberis/base/config_globals.h" 2>/dev/null; then
  pass "Teto patch 01 (mmap-noreserve) applied"
else
  warn "Teto patch 01 not applied (run scripts/sync.sh)"
fi

echo "-- device tree --"
DT="$SRC/device/windy/flounder"
if [ -f "$DT/flounder_x86_64.mk" ]; then pass "flounder_x86_64.mk present"; else fail "device tree missing"; fi
if grep -q 'enable_arm64_to_x86_64.mk' "$DT/flounder_x86_64.mk" 2>/dev/null; then
  pass "product inherits Digitalis from source"
else
  fail "product does not inherit enable_arm64_to_x86_64.mk"
fi
if grep -q 'vendor/digitalis/prebuilts' "$DT/flounder_x86_64.mk" 2>/dev/null; then
  fail "product still references prebuilt bundle"
else
  pass "no prebuilt bundle reference in product"
fi

echo "-- CRLF check (AOSP prefers LF) --"
crlf=$(grep -rlI $'\r' "$DT" 2>/dev/null | head -5)
if [ -n "$crlf" ]; then warn "CRLF files in device tree: $crlf"; else pass "device tree uses LF"; fi

echo
echo "== result: $FAIL FAIL, $WARN WARN"
[ "$FAIL" -eq 0 ]
