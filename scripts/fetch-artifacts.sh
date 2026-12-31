#!/usr/bin/env bash
# Fetch release artifacts (images / prebuilts) from GitHub Releases.
# This is the "download via GitHub relay" path: all binary artifacts are
# published to this repo's GitHub Releases instead of an ad-hoc host.
#
# Usage:
#   ./scripts/fetch-artifacts.sh <tag> [dest-dir]
#
# Requires `gh` (authenticated) or GH_TOKEN.
set -euo pipefail

TAG="${1:?usage: fetch-artifacts.sh <tag> [dest]}"
DEST="${2:-artifacts}"

mkdir -p "$DEST"
gh release download "$TAG" \
  --repo Windy-Studio-Dev/Flounder \
  --dir "$DEST" \
  --clobber

echo "== downloaded to $DEST:"
ls -lh "$DEST"
