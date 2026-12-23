#!/bin/bash
# The robot flies campaign missions without a picture, all at the same time.
#   tools/fly_sorties.sh [mission names]
set -uo pipefail
ulimit -f 60000 # a broken script repeats its error every frame; stop before that fills the disk
cd "$(dirname "$0")/.."
OUT=$(mktemp -d)
FLAGS=${FLAGS:-$(grep -o '"flags": "[a-z_]*"' game/story-SPOILERS.json | cut -d'"' -f4 | paste -sd,)} # as if every choice had been made, so that every line is tried
IDS=("$@"); [ $# -gt 0 ] || mapfile -t IDS < <(python3 -c 'import json;[print(k) for k,m in json.load(open("game/story-SPOILERS.json"))["missions"].items() if "steps" in m]')
for s in "${IDS[@]}"; do
  mkdir -p "$OUT/h$s"
  XDG_DATA_HOME="$OUT/h$s" timeout 240 godot --headless --path game --fixed-fps 60 -- --robot "--sortie=$s" "--flags=$FLAGS" > "$OUT/$s.log" 2>&1 &
done
wait
BAD=0
for s in "${IDS[@]}"; do
  grep -E "^ROBOT" "$OUT/$s.log" | sed "s/^/$s: /"
  if ! grep -q "ROBOT WON" "$OUT/$s.log" || grep -q "SCRIPT ERROR" "$OUT/$s.log"; then BAD=1; echo "$s failed"; grep -A3 "SCRIPT ERROR" "$OUT/$s.log" | head -12; tail -3 "$OUT/$s.log"; fi
done
exit $BAD
