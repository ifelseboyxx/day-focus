#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
ICON_DIR="$ROOT_DIR/Icon/AppIcon.icon"
RES_DIR="$ROOT_DIR/Resources"
WORK_DIR="$(mktemp -d)"
trap 'rm -rf "$WORK_DIR"' EXIT

mkdir -p "$RES_DIR"

xcrun actool "$ICON_DIR" \
  --compile "$WORK_DIR" \
  --platform macosx \
  --minimum-deployment-target 26.0 \
  --app-icon AppIcon \
  --optimization space \
  --output-partial-info-plist "$WORK_DIR/partial.plist" \
  --output-format human-readable-text \
  --errors --warnings >"$WORK_DIR/log" 2>&1 || { cat "$WORK_DIR/log"; exit 1; }

if [[ ! -f "$WORK_DIR/Assets.car" || ! -f "$WORK_DIR/AppIcon.icns" ]]; then
  cat "$WORK_DIR/log"
  echo "Error: actool produced incomplete output" >&2
  exit 1
fi

cp "$WORK_DIR/Assets.car" "$WORK_DIR/AppIcon.icns" "$RES_DIR/"

ICTOOL="$(xcode-select -p)/../Applications/Icon Composer.app/Contents/Executables/ictool"
if [[ -x "$ICTOOL" ]]; then
  "$ICTOOL" "$ICON_DIR" --export-image \
    --output-file "$WORK_DIR/icon-trimmed.png" \
    --platform macOS --rendition Default --width 824 --height 824 --scale 1 >/dev/null
  sips --padToHeightWidth 1024 1024 "$WORK_DIR/icon-trimmed.png" --out "$RES_DIR/AppIcon-1024.png" >/dev/null
fi

echo "wrote Resources/Assets.car, Resources/AppIcon.icns, and Resources/AppIcon-1024.png"
