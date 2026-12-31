#!/usr/bin/env bash
# Fetch the DigitalisX64 binary-only ARM64->x86_64 translation bundle into the
# AOSP tree and drop it at vendor/digitalis/prebuilts/.
#
# This is the "download via GitHub relay" path: the bundle lives on the
# DigitalisX64/digitalis_prebuilts GitHub Releases and is fetched with `gh`
# (or GH_TOKEN), then verified against SHA256SUMS.
#
# Usage (in the synced AOSP tree, or pass FLOUNDER_SRC):
#   ./scripts/fetch-digitalis.sh
#   ./scripts/fetch-digitalis.sh <release-tag> <dest-root>
#
# Env:
#   GH_REPO        (default DigitalisX64/digitalis_prebuilts)
#   GH_TAG         (default: the newest release matching android17)
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
GH_REPO="${GH_REPO:-DigitalisX64/digitalis_prebuilts}"
DEST_ROOT="${2:-${FLOUNDER_SRC:-$HOME/flounder-src}}"
TAG="${1:-}"

if [ -z "$TAG" ]; then
  TAG="$(gh release list "$GH_REPO" --limit 20 \
         | awk '{print $1}' | grep -E '^android17-' | head -1)"
  [ -n "$TAG" ] || { echo "no android17 release found in $GH_REPO"; exit 1; }
fi

TMP="$(mktemp -d)"
tarball="$(gh release view "$TAG" --repo "$GH_REPO" --json assets --jq \
  '.assets[] | select(.name | test("digitalis-prebuilts.*\\.tar\\.gz$")) | .name')"
[ -n "$tarball" ] || { echo "no bundle asset in $TAG"; exit 1; }

echo "== downloading $GH_REPO $TAG $tarball"
gh release download "$TAG" --repo "$GH_REPO" --asset "$tarball" --dir "$TMP" --clobber

# Verify integrity, then extract into the tree.
tar -xzf "$TMP/$tarball" -C "$TMP"
( cd "$TMP/digitalis-prebuilts" && sha256sum -c SHA256SUMS )

TARGET="$DEST_ROOT/vendor/digitalis/prebuilts"
mkdir -p "$TARGET"
rm -rf "$TARGET"/*
cp -a "$TMP/digitalis-prebuilts/." "$TARGET/"
rm -rf "$TARGET/MANIFEST.txt.bak" 2>/dev/null || true

echo "== installed Digitalis bundle at $TARGET"
ls -1 "$TARGET"
echo "== next: ./scripts/build.sh (flounder_x86_64 inherits vendor/digitalis/prebuilts/digitalis-prebuilts.mk)"
