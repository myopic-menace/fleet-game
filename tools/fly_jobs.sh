#!/bin/bash
# The robot flies jobs from the notice board without a picture, a few at a time.
#   tools/fly_jobs.sh ["job:Hob Marrow:2" "job:+7:reef:glass:4711:5" ...]
# Without names: every job of every tale.
set -uo pipefail
ulimit -f 60000 # a broken script repeats its error every frame; stop before that fills the disk
cd "$(dirname "$0")/.."
export OUT=$(mktemp -d)
IDS=("$@"); [ $# -gt 0 ] || mapfile -t IDS < <(python3 -c 'import json;[print(f"job:{w}:{i}") for w,p in json.load(open("game/board-SPOILERS.json"))["people"].items() for i in range(len(p["tale"]))]')
name() { echo "$1" | tr ' :+' '___'; }
fly() { L="$OUT/$(name "$1")"; mkdir -p "$L.d"; XDG_DATA_HOME="$L.d" timeout 600 godot --headless --path game --fixed-fps 60 -- --robot "--sortie=$1" > "$L.log" 2>&1; }
export -f fly name
printf '%s\0' "${IDS[@]}" | xargs -0 -P "$(nproc)" -I{} bash -c 'fly "$0"' "{}"
BAD=0
for s in "${IDS[@]}"; do L="$OUT/$(name "$s").log"
  if grep -q "ROBOT WON" "$L" && ! grep -q "SCRIPT ERROR" "$L"; then echo "$s: won"; else BAD=1; echo "$s failed"; grep -A3 "SCRIPT ERROR" "$L" | head -12; tail -3 "$L"; fi
done
exit $BAD
