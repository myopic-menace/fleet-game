#!/bin/bash
# The robot flies campaign missions without a picture, a few at a time.
#   tools/fly_sorties.sh [mission names]
# MORE=--clumsy makes it do the special ways to play wrong; then most of them should be lost.
set -uo pipefail
ulimit -f 60000 # a broken script repeats its error every frame; stop before that fills the disk
cd "$(dirname "$0")/.."
export OUT=$(mktemp -d)
export FLAGS=${FLAGS:-$(grep -o '"flags": "[a-z_]*"' game/story-SPOILERS.json | cut -d'"' -f4 | paste -sd,),fleet_plain,fleet_kettle,fleet_sorry,fleet_night} # as if every choice had been made, so that every line is tried
IDS=("$@"); [ $# -gt 0 ] || mapfile -t IDS < <(python3 -c 'import json;[print(k) for k,m in sorted(json.load(open("game/story-SPOILERS.json"))["missions"].items(),key=lambda x:-x[1].get("par",0)) if "steps" in m]')
if [ -n "${PART:-}" ]; then # PART=2/3 flies every third one, starting with the second
  IDS=($(printf '%s\n' "${IDS[@]}" | awk -v i="${PART%/*}" -v n="${PART#*/}" 'NR % n == i % n'))
fi
fly() { mkdir -p "$OUT/h$1"; XDG_DATA_HOME="$OUT/h$1" timeout 600 godot --headless --path game --fixed-fps 60 -- --robot "--sortie=$1" "--flags=$FLAGS" ${MORE:-} > "$OUT/$1.log" 2>&1; }
export -f fly
export MORE
printf '%s\n' "${IDS[@]}" | xargs -P "$(nproc)" -I{} bash -c 'fly {}'
BAD=0
for s in "${IDS[@]}"; do
  grep -E "^ROBOT" "$OUT/$s.log" | sed "s/^/$s: /"
  if ! grep -q "ROBOT WON" "$OUT/$s.log" || grep -q "SCRIPT ERROR" "$OUT/$s.log"; then BAD=1; echo "$s failed"; grep -A3 "SCRIPT ERROR" "$OUT/$s.log" | head -12; tail -3 "$OUT/$s.log"; fi
done
exit $BAD
