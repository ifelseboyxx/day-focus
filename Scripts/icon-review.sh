#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
OUT_PATH="${1:-/tmp/DayFocus-icon.png}"
ICTOOL="$(xcode-select -p)/../Applications/Icon Composer.app/Contents/Executables/ictool"

if [[ ! -x "$ICTOOL" ]]; then
  echo "ictool not found at $ICTOOL (requires Xcode 26+)." >&2
  exit 1
fi

WORK_DIR="$(mktemp -d)"
trap 'rm -rf "$WORK_DIR"' EXIT

render() {
  "$ICTOOL" "$ROOT_DIR/Icon/AppIcon.icon" --export-image \
    --output-file "$WORK_DIR/$3" \
    --platform macOS --rendition "$1" --width "$2" --height "$2" --scale 2 >/dev/null
}

render Default 256 1.png
render Dark 256 2.png
render TintedDark 256 3.png
render ClearLight 256 4.png
render Default 32 5.png
render Default 16 6.png

swift "$ROOT_DIR/Scripts/icon-sheet.swift" "$OUT_PATH" "$WORK_DIR"/{1,2,3,4,5,6}.png
echo "wrote $OUT_PATH"
