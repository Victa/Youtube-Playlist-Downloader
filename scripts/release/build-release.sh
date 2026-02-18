#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/../.." && pwd)"
OUT_DIR="${1:-$ROOT_DIR/dist}"
BINARY_NAME="YoutubePlaylistDownloaderApp"

mkdir -p "$OUT_DIR"

pushd "$ROOT_DIR" >/dev/null
swift build -c release --product "$BINARY_NAME"
cp ".build/release/$BINARY_NAME" "$OUT_DIR/$BINARY_NAME"
zip -j "$OUT_DIR/$BINARY_NAME-macos.zip" "$OUT_DIR/$BINARY_NAME"
popd >/dev/null

echo "Release artifact created at: $OUT_DIR/$BINARY_NAME-macos.zip"
