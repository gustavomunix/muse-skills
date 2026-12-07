#!/usr/bin/env bash
# One Muse agent, headless, every parameter declared.
# usage: muse-run.sh <id> <workdir> <prompt-file> [max-steps=250] [effort=high]
# env: RUN_DIR (required), SESSION_ID (resume),
#      MUSE_MODEL (default muse-spark-1.3). -contributor variants (e.g. muse-spark-1.3-contributor)
#        let Meta use the run content for training -- pick one explicitly if you want it.
#      MUSE_CONTRIBUTOR_MODE (default off) -> --contributor-mode for the run,
#      DEVSHELL (e.g. "nix develop /repo -c"),
#      MUSE_MODE (default --disable-approval, sandbox kept; --yolo when agents must commit)
set -uo pipefail
: "${RUN_DIR:?set RUN_DIR}"
id=$1; wd=$2; pf=$3; steps=${4:-250}; effort=${5:-high}
SESSION_ID=${SESSION_ID:-}; MODEL=${MUSE_MODEL:-muse-spark-1.3}; MODE=${MUSE_MODE:---disable-approval}; CONTRIBUTOR=${MUSE_CONTRIBUTOR_MODE:-off}
case "$MODE" in --yolo|--disable-approval) ;; *) echo "muse-run.sh: bad MUSE_MODE=$MODE (want --yolo or --disable-approval)" >&2; exit 2;; esac
case "$CONTRIBUTOR" in on|off) ;; *) echo "muse-run.sh: bad MUSE_CONTRIBUTOR_MODE=$CONTRIBUTOR (want on or off)" >&2; exit 2;; esac
mkdir -p "$RUN_DIR/logs"; log=$RUN_DIR/logs/$id
cd "$wd" || exit 2
echo "$(date -Is) START $id model=$MODEL effort=$effort steps=$steps wd=$wd" >> "$RUN_DIR/logs/runs.log"
${DEVSHELL:-} muse exec \
  --model "$MODEL" \
  --contributor-mode "$CONTRIBUTOR" \
  --reasoning-effort "$effort" \
  $MODE \
  -c agents.execution_capacity=1 \
  --max-model-steps "$steps" \
  --json \
  --no-foreign-personal-context \
  ${SESSION_ID:+--session-id "$SESSION_ID"} \
  --prompt-file "$pf" >> "$log.jsonl" 2>> "$log.stderr"
rc=$?
echo "$(date -Is) END $id rc=$rc" >> "$RUN_DIR/logs/runs.log"
exit $rc
