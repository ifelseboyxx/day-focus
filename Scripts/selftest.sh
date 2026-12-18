#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
STORE_DIR="/tmp/day-focus-selftest-store"

cleanup() {
  rm -rf "$STORE_DIR"
}
trap cleanup EXIT

rm -rf ~/Library/Saved\ Application\ State/com.ifelseboyxx.dayfocus.savedState
rm -rf "$STORE_DIR"
mkdir -p "$STORE_DIR"

if [[ "${1:-}" == "--bundle" ]]; then
  shift
  APP_BIN="$ROOT_DIR/dist/DayFocus.app/Contents/MacOS/DayFocus"
  if [[ ! -x "$APP_BIN" ]]; then
    ALLOW_ADHOC=1 "$ROOT_DIR/Scripts/package-app.sh"
  fi
else
  (cd "$ROOT_DIR" && swift build >/dev/null)
  APP_BIN="$(cd "$ROOT_DIR" && swift build --show-bin-path)/DayFocus"
fi

APP_STORE="$STORE_DIR" APP_SEED=1 "$APP_BIN" --selftest "$@"
