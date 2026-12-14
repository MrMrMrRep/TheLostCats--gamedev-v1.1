#!/bin/bash
# Runs the headless tests in tests/ (or the ones named) and fails if any fails.
#   tools/run_tests.sh                 all tests, in parallel
#   tools/run_tests.sh --quick         all but the slow ones (test_world)
#   tools/run_tests.sh --slow          only the slow ones
#   tools/run_tests.sh test_world      the ones named
# JOBS sets how many run at once (default: CPU count, at most 4).
# GODOT overrides the binary (default: godot, then Summer).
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
# macOS has no `timeout`; run bare when neither timeout nor gtimeout exists.
if command -v timeout >/dev/null 2>&1; then TIMEOUT="timeout 600"
elif command -v gtimeout >/dev/null 2>&1; then TIMEOUT="gtimeout 600"
else TIMEOUT=""; fi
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

run_one() {
  local t="$1"
  $TIMEOUT "$GODOT" --headless --disable-crash-handler --path . --script "res://tests/$t.gd" >"$dir/$t.log" 2>&1
  echo $? >"$dir/$t.code"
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
  if [ "$code" -eq 0 ] && ! grep -qE "FAILURES: [1-9]" "$log"; then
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
