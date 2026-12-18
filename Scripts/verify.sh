#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

now_ms() {
  python3 -c 'import time; print(int(time.time() * 1000))'
}

has_compiler_warnings() {
  local log_file="$1"
  grep -Eiq '(^warning:|:[0-9]+:[0-9]+: warning:|:[0-9]+: warning:|^(ld|clang|swiftc|swift): warning:)' "$log_file"
}

RESULTS=()
FAILED_LOGS=()
HAS_FAILURE=0

run_step() {
  local name="$1"
  shift
  local log_file="$TMP_DIR/${name}.log"
  local start_ms end_ms elapsed_ms rc warning_note=""

  start_ms="$(now_ms)"
  set +e
  (cd "$ROOT_DIR" && "$@") >"$log_file" 2>&1
  rc=$?
  set -e
  end_ms="$(now_ms)"
  elapsed_ms=$((end_ms - start_ms))

  if [[ "$rc" -eq 0 && "$name" != "validate-repo" ]] && has_compiler_warnings "$log_file"; then
    rc=1
    warning_note=" [compiler warning detected]"
  fi

  if [[ "$rc" -eq 0 ]]; then
    RESULTS+=("[PASS] ${name} (${elapsed_ms}ms)")
  else
    HAS_FAILURE=1
    RESULTS+=("[FAIL] ${name} (${elapsed_ms}ms)${warning_note}")
    FAILED_LOGS+=("${name}|${log_file}")
  fi
  return "$rc"
}

TOTAL_START_MS="$(now_ms)"

run_step "validate-repo" python3 -B "$ROOT_DIR/Scripts/validate-repo.py" || true

if run_step "swift-build" swift build -Xswiftc -warnings-as-errors; then
  run_step "swift-test" swift test || true
fi

TOTAL_END_MS="$(now_ms)"
TOTAL_ELAPSED_MS=$((TOTAL_END_MS - TOTAL_START_MS))

for line in "${RESULTS[@]}"; do
  echo "$line"
done

if [[ "$HAS_FAILURE" -ne 0 ]]; then
  for entry in "${FAILED_LOGS[@]}"; do
    step_name="${entry%%|*}"
    step_log="${entry#*|}"
    echo "" >&2
    echo "--- ${step_name} output ---" >&2
    cat "$step_log" >&2
  done
  echo "[FAIL] verify failed in ${TOTAL_ELAPSED_MS}ms" >&2
  exit 1
fi

echo "[OK] verify passed in ${TOTAL_ELAPSED_MS}ms"
