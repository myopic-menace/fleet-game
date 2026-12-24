#!/bin/bash
# The robot flies simulator modes without a picture, a few at a time.
#   tools/fly_modes.sh [race:reef siege run:fight:5 daily:2026-12-25 ...]
set -uo pipefail
ulimit -f 60000 # a broken script repeats its error every frame; stop before that fills the disk
cd "$(dirname "$0")/.."
OUT=$(mktemp -d)
ALL=(race:home race:reef race:ice race:dusk race:quiet race:storm race:rings race:ocean skirmish:mixed:many:ocean siege line guns hunt hunt:home:hive hunt:reef:needle hunt:dusk:all hunt:ocean:house hare:home draw:reef pods:reef hush:quiet wander:home wander:ocean skirmish:mixed:many skirmish:fleet:few war:bells:1 war:moor:9 war:citadel:12 war:rest:10 run:fight:4 run:race:3:dusk run:skim:4:ocean run:rescue:5 run:sneak:4:quiet run:escort:4:ice run:hold:6 daily:2026-12-25 daily:2027-02-14 daily:2026-12-25:mined daily:2026-12-25:flares week:2972:guard+bare run:lamps:5)
M=("$@"); [ $# -gt 0 ] || M=("${ALL[@]}")
fly() { mkdir -p "$2/$3"; XDG_DATA_HOME="$2/$3" timeout 600 godot --headless --path game --fixed-fps 60 -- --robot "--mode=$1" > "$2/$3.log" 2>&1; }
export -f fly
i=0; for m in "${M[@]}"; do i=$((i+1)); echo "$m $OUT $i"; done | xargs -P "$(nproc)" -L1 bash -c 'fly "$0" "$1" "$2"'
BAD=0; i=0
for m in "${M[@]}"; do i=$((i+1)); L="$OUT/$i.log"
  grep "^ROBOT" "$L" || { BAD=1; echo "$m did not finish"; tail -3 "$L"; }
  if grep -q "SCRIPT ERROR" "$L"; then BAD=1; grep -A4 "SCRIPT ERROR" "$L" | head -12; fi
done
exit $BAD
