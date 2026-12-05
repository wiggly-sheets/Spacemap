#!/usr/bin/env bash
# The one gate: build, changelog, full tests, and a real failure scan.
# make test can exit 0 while tests fail on this machine, so the log is
# checked, not just the status.
set -uo pipefail
cd "$(dirname "$0")/.."

log="$(mktemp -t spacemap-check)"
trap 'rm -f "$log"' EXIT
status=0

echo "== build =="
if ! make build 2>&1 | tee "$log"; then
  echo "check: build failed"
  exit 1
fi

echo "== changelog =="
if ! ./scripts/changelog.sh check; then
  echo "check: changelog check failed"
  status=1
fi

echo "== tests =="
swift test 2>&1 | tee "$log"
test_status=${PIPESTATUS[0]}
executed="$(grep -E 'Executed [0-9]+ tests' "$log" | tail -1)"
failures="$(printf '%s' "$executed" | sed -nE 's/.*with ([0-9]+) failure.*/\1/p')"

if [ "${test_status:-1}" -ne 0 ]; then
  echo "check: swift test exited ${test_status}"
  status=1
fi
if [ -z "$executed" ]; then
  echo "check: no test summary found; treat as failure"
  status=1
elif grep -q "Test Suite 'All tests' failed" "$log"; then
  echo "check: $executed"
  status=1
elif [ "${failures:-0}" -ne 0 ]; then
  echo "check: $executed"
  status=1
elif ! grep -q "Test Suite 'All tests' passed" "$log"; then
  echo "check: no overall pass line found; treat as failure"
  status=1
fi

if [ "$status" -eq 0 ]; then
  echo "check: ok ($executed)"
fi
exit "$status"
