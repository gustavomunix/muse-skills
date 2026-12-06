#!/usr/bin/env bash
# Extract "### Task <N>: ..." (up to the next heading of the same or higher level) from a plan.
# usage: brief.sh <plan> <N> <out>
set -euo pipefail
awk -v n="$2" '
  /^#{1,3} / { if (on) exit }
  $0 ~ "^#{2,3} Task " n ":" { on=1 }
  on { print }' "$1" > "$3"
[ -s "$3" ] || { echo "task $2 not found in $1" >&2; exit 1; }
