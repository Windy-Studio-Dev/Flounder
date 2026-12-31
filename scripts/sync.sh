#!/usr/bin/env bash
# Sync the AOSP 17 source tree for Flounder on the build host.
#
# Requirements: repo (https://gerrit.googlesource.com/git-repo), ~400GB disk.
#
# Env knobs:
#   AOSP_MANIFEST   AOSP manifest URL (default: android.googlesource.com)
#   AOSP_BRANCH     AOSP branch       (default: android17-release)
#   FLOUNDER_SRC    checkout dir      (default: $HOME/flounder-src)
#   JOBS            repo sync -j      (default: 8)
#
# "下载经过 GitHub 中转": if android.googlesource.com is unreachable, set
# AOSP_MANIFEST to a GitHub mirror of platform/manifest and re-run.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
AOSP_MANIFEST="${AOSP_MANIFEST:-https://android.googlesource.com/platform/manifest}"
AOSP_BRANCH="${AOSP_BRANCH:-android17-release}"
SRC="${FLOUNDER_SRC:-$HOME/flounder-src}"
JOBS="${JOBS:-8}"

mkdir -p "$SRC"
cd "$SRC"

if [ ! -d .repo ]; then
  echo "== repo init: $AOSP_MANIFEST ($AOSP_BRANCH)"
  repo init -u "$AOSP_MANIFEST" -b "$AOSP_BRANCH"
else
  echo "== .repo already present, reusing it"
fi

mkdir -p .repo/local_manifests
cp "$ROOT/local_manifests/flounder.xml" .repo/local_manifests/flounder.xml
echo "== installed local_manifests/flounder.xml"

echo "== repo sync -j$JOBS"
repo sync -c -j"$JOBS" --no-tags --no-clone-bundle

echo "== done. device tree is at $SRC/device/windy/flounder"

# ---------------------------------------------------------------------------
# Teto patches on top of Digitalis (frameworks/libs/binary_translation).
#
# The patches in patches/teto/ are carried as a patch series rather than a
# forked branch; each one is applied only if not already present (checked with
# `git apply --reverse --check`), so re-running sync.sh is safe. A patch that
# fails to apply is reported and skipped, never forced.
# ---------------------------------------------------------------------------
PATCH_DIR="$ROOT/patches/teto"
if [ -d "$PATCH_DIR" ] && [ -d "$SRC/frameworks/libs/binary_translation/.git" ]; then
  echo "== applying Teto patches from $PATCH_DIR"
  for p in "$PATCH_DIR"/*.patch; do
    [ -f "$p" ] || continue
    name="$(basename "$p")"
    if git -C "$SRC/frameworks/libs/binary_translation" apply --reverse --check "$p" >/dev/null 2>&1; then
      echo "   already applied: $name"
    elif git -C "$SRC/frameworks/libs/binary_translation" apply --check "$p" >/dev/null 2>&1; then
      git -C "$SRC/frameworks/libs/binary_translation" apply "$p"
      echo "   applied: $name"
    else
      echo "   [skip] $name does not apply cleanly (manual port needed)"
    fi
  done
fi
