#!/bin/bash
# Lets the robot pilot fly parts of the mission without a picture, each stage on its own at the same time.
#   tools/play_through.sh [path to an exported game] [stage numbers]
set -uo pipefail
ulimit -f 60000 # a broken script repeats its error every frame; stop before that fills the disk
cd "$(dirname "$0")/.."
OUT=$(mktemp -d)
RUN=(godot --headless --path game)
if [ $# -gt 0 ] && [ -x "$1" ]; then RUN=("$(readlink -f "$1")" --headless); shift; fi
STAGES=("$@"); [ $# -gt 0 ] || STAGES=(0 1 2 3 4 5 6)
fly() {
  mkdir -p "$OUT/h$1"
  XDG_DATA_HOME="$OUT/h$1" timeout 500 "${RUN[@]}" --fixed-fps 60 -- --robot --one "--stage=$1" > "$OUT/$1.log" 2>&1
  echo "$?" > "$OUT/$1.code"
}
for s in "${STAGES[@]}"; do fly "$s" & done
wait
BAD=0
for s in "${STAGES[@]}"; do
  if [ "$(cat "$OUT/$s.code")" = 0 ] && grep -q "ROBOT WON" "$OUT/$s.log" && ! grep -q "SCRIPT ERROR" "$OUT/$s.log"; then
    grep "^STAGE" "$OUT/$s.log"
  else
    BAD=1; echo "Stage $s failed, exit $(cat "$OUT/$s.code")"; tail -20 "$OUT/$s.log"
  fi
done
exit $BAD
