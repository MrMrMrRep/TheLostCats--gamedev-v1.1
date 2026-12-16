#!/bin/bash
# Runs the headless tests in tests/ (or the ones named) and fails if any fails.
#   tools/run_tests.sh                 all tests, in parallel
#   tools/run_tests.sh --quick         all but the slow ones (test_world)
#   tools/run_tests.sh --slow          only the slow ones
#   tools/run_tests.sh test_world      the ones named
# JOBS sets how many run at once (default: CPU count, at most 4).
# GODOT overrides the binary (default: godot, then Summer).
# TEST_TIMEOUT sets the per-test time limit in seconds (default: 600).
set -uo pipefail

cd "$(dirname "$0")/.."
if [ -z "${GODOT:-}" ]; then
  # Prefer a real Godot binary: `Summer` on PATH may be the Summer Engine CLI
  # (npm), not the engine, so only take it when it reports a Godot version.
  for c in godot Summer; do
    p="$(command -v "$c" 2>/dev/null)" || continue
    case "$("$p" --version 2>/dev/null | tail -1)" in
      *Godot*|*godot*|[0-9]*.stable*) GODOT="$p"; break ;;
    esac
  done
fi
if [ -z "${GODOT:-}" ]; then
  # macOS: the editor apps.
  for p in "/Applications/Godot.app/Contents/MacOS/Godot" \
           "/Applications/Summer.app/Contents/MacOS/Summer"; do
    [ -x "$p" ] && GODOT="$p" && break
  done
fi
if [ -z "${GODOT:-}" ]; then
  echo "No Godot binary: install Godot 4.7.2 or set GODOT=..." >&2
  exit 2
fi
# Per-test time limit in seconds.
TEST_TIMEOUT="${TEST_TIMEOUT:-600}"
case "$TEST_TIMEOUT" in
  *[!0-9.]*|*.*.*) echo "TEST_TIMEOUT must be a number of seconds (got '$TEST_TIMEOUT')" >&2; exit 2 ;;
esac
# Linux/CI has coreutils `timeout`; stock macOS has neither it nor `gtimeout`,
# so run_one watches the clock itself there.
if command -v timeout >/dev/null 2>&1; then TIMEOUT=(timeout "$TEST_TIMEOUT")
elif command -v gtimeout >/dev/null 2>&1; then TIMEOUT=(gtimeout "$TEST_TIMEOUT")
else TIMEOUT=(); fi
SLOW=(test_world)                         # the whole map: minutes, not seconds

# Import when anything changed since the last import: new scripts (class
# names) or assets that aren't imported yet fail tests for no real reason.
STAMP=.godot/.tests_imported
if [ ! -f "$STAMP" ] || [ -n "$(find scripts scenes resources assets shaders tests project.godot \
    -newer "$STAMP" \( -name '*.gd' -o -name '*.tscn' -o -name '*.tres' -o -name '*.png' -o -name '*.wav' \
    -o -name '*.ogg' -o -name '*.gdshader' -o -name '*.ttf' -o -name project.godot \) -print -quit 2>/dev/null)" ]; then
  echo "Importing (scripts or assets changed)..."
  "$GODOT" --headless --disable-crash-handler --path . --import >/dev/null 2>&1
  touch "$STAMP"
fi

mode=all
tests=()
for a in "$@"; do
  case "$a" in
    --quick) mode=quick ;;
    --slow) mode=slow ;;
    *) tests+=("${a%.gd}") ;;
  esac
done
if [ ${#tests[@]} -eq 0 ]; then
  for f in tests/test_*.gd; do
    t="$(basename "$f" .gd)"
    slow=0
    for s in "${SLOW[@]}"; do [ "$t" = "$s" ] && slow=1; done
    if [ $mode = all ] || { [ $mode = quick ] && [ $slow = 0 ]; } || { [ $mode = slow ] && [ $slow = 1 ]; }; then
      tests+=("$t")
    fi
  done
  # The slow ones first, so the quick ones run alongside them.
  ordered=()
  for t in "${tests[@]}"; do for s in "${SLOW[@]}"; do [ "$t" = "$s" ] && ordered+=("$t"); done; done
  for t in "${tests[@]}"; do
    slow=0
    for s in "${SLOW[@]}"; do [ "$t" = "$s" ] && slow=1; done
    [ $slow = 0 ] && ordered+=("$t")
  done
  tests=("${ordered[@]}")
fi

jobs="${JOBS:-$(nproc 2>/dev/null || echo 2)}"
[ "$jobs" -gt 4 ] && jobs=4
dir="$(mktemp -d)"
trap 'rm -rf "$dir"' EXIT

# Stop a process and everything it started. The test is not a process-group
# leader here (job control is off in scripts), so walk the tree; when it does
# lead a group, kill the whole group at once.
kill_tree() {
  local sig="$1" pid="$2" child pgid
  pgid="$(ps -o pgid= -p "$pid" 2>/dev/null | tr -d ' ')"
  if [ -n "$pgid" ] && [ "$pgid" = "$pid" ]; then
    kill -"$sig" -"$pid" 2>/dev/null
    return
  fi
  for child in $(pgrep -P "$pid" 2>/dev/null); do kill_tree "$sig" "$child"; done
  kill -"$sig" "$pid" 2>/dev/null
}

run_one() {
  local t="$1" pid code watchdog
  if [ "${#TIMEOUT[@]}" -gt 0 ]; then
    "${TIMEOUT[@]}" "$GODOT" --headless --disable-crash-handler --path . --script "res://tests/$t.gd" >"$dir/$t.log" 2>&1
    echo $? >"$dir/$t.code"
    return
  fi
  # No `timeout`: run the test in the background, and a watchdog that kills it
  # when the bound fires. The marker is written before the kill, so a timeout
  # can be told apart from a crash.
  "$GODOT" --headless --disable-crash-handler --path . --script "res://tests/$t.gd" >"$dir/$t.log" 2>&1 &
  pid=$!
  (
    child=""
    trap 'kill "$child" 2>/dev/null; exit 0' TERM
    sleep "$TEST_TIMEOUT" &
    child=$!
    wait "$child" || exit 0
    : >"$dir/$t.timeout"
    kill_tree TERM "$pid"
    sleep 2 &
    child=$!
    wait "$child"
    kill_tree KILL "$pid"
  ) &
  watchdog=$!
  wait "$pid" 2>/dev/null; code=$?
  kill "$watchdog" 2>/dev/null
  wait "$watchdog" 2>/dev/null
  # 124 is what `timeout` reports when the bound fires; keep it the same here.
  if [ -f "$dir/$t.timeout" ] && [ "$code" -ne 0 ]; then code=124; fi
  echo "$code" >"$dir/$t.code"
}

start=$SECONDS
running=0
for t in "${tests[@]}"; do
  run_one "$t" &
  running=$((running + 1))
  if [ $running -ge "$jobs" ]; then
    # bash 3.2 (macOS) has no `wait -n`; fall back to waiting for all.
    wait -n 2>/dev/null || wait
    running=$((running - 1))
  fi
done
wait

failed=()
for t in "${tests[@]}"; do
  code="$(cat "$dir/$t.code" 2>/dev/null || echo 1)"
  log="$dir/$t.log"
  # Tests exit 1 on a failed check; most also print "FAILURES: n".
  if [ "$code" -eq 124 ] && [ -f "$dir/$t.timeout" ]; then
    echo "FAIL  $t (timeout: no result within ${TEST_TIMEOUT}s)"
    grep -E "FAIL|SCRIPT ERROR|FAILURES" "$log" | head -40
    failed+=("$t")
  elif [ "$code" -eq 0 ] && ! grep -qE "FAILURES: [1-9]" "$log"; then
    echo "PASS  $t ($(grep -cE '^ +(ok|PASS) ' "$log") checks)"
  else
    echo "FAIL  $t (exit $code)"
    grep -E "FAIL|SCRIPT ERROR|FAILURES" "$log" | head -40
    failed+=("$t")
  fi
done

if [ ${#failed[@]} -gt 0 ]; then
  echo "${#failed[@]} of ${#tests[@]} tests failed: ${failed[*]} ($((SECONDS - start)) s)"
  exit 1
fi
echo "All ${#tests[@]} tests passed ($((SECONDS - start)) s)."
