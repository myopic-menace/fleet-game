#!/bin/bash
# Before every release: measures every page and everything written in flight on four sizes of screen, goes back from every
# page, tries every setting, and compares the numbers that stand in two places. About three minutes.
set -uo pipefail
cd "$(dirname "$0")/.."
OUT=$(mktemp -d)
fly() { L="$1/$2-$3"; mkdir -p "$L"; XDG_DATA_HOME="$L" timeout 600 godot --headless --path game --fixed-fps 60 res://tests/looks.tscn -- "--size=$2" "--part=$3" > "$L.log" 2>&1; }
export -f fly
{ echo "$OUT 1280x800 ways"; for z in 1280x800 1920x1080 1024x768 3440x1440; do echo "$OUT $z pages"; echo "$OUT $z flight"; done; } | xargs -P "$(nproc)" -L1 bash -c 'fly "$0" "$1" "$2"'
BAD=0
for L in "$OUT"/*.log; do
  grep "^WRONG" "$L"
  if ! grep -q "LOOKS PASSED" "$L" || grep -q "SCRIPT ERROR" "$L"; then BAD=1; echo "$(basename "$L" .log) failed"; grep -A3 "SCRIPT ERROR" "$L" | head -12; fi
done
[ $BAD = 0 ] && echo "LOOKS PASSED"
exit $BAD
