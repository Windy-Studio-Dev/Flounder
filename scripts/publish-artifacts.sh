#!/usr/bin/env bash
# Publish the built images to this repo's GitHub Release (the relay used for
# distribution). Everything is uploaded through GitHub, never a raw host.
#
# Usage:
#   ./scripts/publish-artifacts.sh <tag> [image-dir]
#
# Build first: ./scripts/build.sh, then:
#   ./scripts/publish-artifacts.sh v0.1.0 out/target/product/vsoc_x86_64
set -euo pipefail

TAG="${1:?usage: publish-artifacts.sh <tag> [image-dir]}"
DIR="${2:-out/target/product/vsoc_x86_64}"

[ -d "$DIR" ] || { echo "image dir not found: $DIR"; exit 1; }

# Collect the parts EasyDroid needs to run a guest: images + ramdisk +
# mini-init, excluding the images already covered by the manifest download.
OUT="$(mktemp -d)"
for f in "$DIR"/*.img "$DIR"/*ramdisk*; do
  [ -e "$f" ] && cp -f "$f" "$OUT/"
done
[ -d "$DIR" ] && cp -rf "$DIR/" "$OUT/" 2>/dev/null || true

if gh release view "$TAG" --repo Windy-Studio-Dev/Flounder >/dev/null 2>&1; then
  gh release upload "$TAG" \
    --repo Windy-Studio-Dev/Flounder \
    --clobber "$OUT"/*
else
  gh release create "$TAG" \
    --repo Windy-Studio-Dev/Flounder \
    --title "Flounder $TAG" \
    --notes "Cuttlefish-based device tree images (Android 17)." \
    --clobber "$OUT"/*
fi

rm -rf "$OUT"
echo "== published $TAG on GitHub Releases"
