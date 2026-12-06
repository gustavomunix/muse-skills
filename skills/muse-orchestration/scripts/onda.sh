#!/usr/bin/env bash
# Run lots in parallel with a cap.  usage: onda.sh <base-branch> "lot:task task" ...
# env: MAX_LOTS (default 6) + everything lote.sh needs.
HERE=$(cd "$(dirname "$0")" && pwd); base=$1; shift; max=${MAX_LOTS:-6}
for spec in "$@"; do
  while [ "$(jobs -rp | wc -l)" -ge "$max" ]; do sleep 10; done
  lot=${spec%%:*}; tasks=${spec#*:}
  "$HERE/lote.sh" "$lot" "$base" $tasks > "$RUN_DIR/logs/lot-$lot.out" 2>&1 &
  sleep 5
done
wait
for spec in "$@"; do tail -1 "$RUN_DIR/lotes/${spec%%:*}.status"; done
