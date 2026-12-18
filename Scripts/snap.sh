#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
APP_BIN="$ROOT_DIR/dist/DayFocus.app/Contents/MacOS/DayFocus"
if [[ ! -x "$APP_BIN" ]]; then
  APP_BIN="/Applications/DayFocus.app/Contents/MacOS/DayFocus"
fi

if [[ ! -x "$APP_BIN" ]]; then
  echo "DayFocus.app not found; building dist/DayFocus.app first..."
  ALLOW_ADHOC=1 "$ROOT_DIR/Scripts/package-app.sh"
  APP_BIN="$ROOT_DIR/dist/DayFocus.app/Contents/MacOS/DayFocus"
fi

STORE_DIR="/tmp/day-focus-test-store"
SHOTS_DIR="/tmp/day-focus-shots"

rm -rf ~/Library/Saved\ Application\ State/com.ifelseboyxx.dayfocus.savedState
rm -rf "$STORE_DIR" "$SHOTS_DIR"
mkdir -p "$STORE_DIR" "$SHOTS_DIR"

APP_STORE="$STORE_DIR" APP_SEED=1 APP_SNAPSHOT="$SHOTS_DIR" "$APP_BIN" "$@"
