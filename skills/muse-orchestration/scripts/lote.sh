#!/usr/bin/env bash
# One lot: sequential tasks in an isolated worktree, each with implement -> suite gate -> review -> fix loop.
# usage: lote.sh <lot> <base-branch> <task-id>...
# env: RUN_DIR, PLAN_REL, WT_ROOT (required); REPO (default: git toplevel); TEST_CMD (default "cargo test --workspace --no-fail-fast");
#      RUN_NAME (worktree prefix, default run); FAIL_RE (default "FAILED|panicked"); FINDINGS=1 -> brief is $RUN_DIR/fix-wave/<task-id>.md and review is per-finding;
#      SEED_CMD (optional, run inside the new worktree, e.g. reflink of target/); MAX_ROUNDS (default 3); STEPS_IMPL (300)
set -uo pipefail
: "${RUN_DIR:?}" "${PLAN_REL:?}" "${WT_ROOT:?}"
lot=$1; base=$2; shift 2
HERE=$(cd "$(dirname "$0")" && pwd); TPL=$(cd "$HERE/../templates" && pwd)
REPO=${REPO:-$(git rev-parse --show-toplevel)}
TEST_CMD=${TEST_CMD:-cargo test --workspace --no-fail-fast}; FAIL_RE=${FAIL_RE:-FAILED|panicked}
MAX_ROUNDS=${MAX_ROUNDS:-3}; STEPS_IMPL=${STEPS_IMPL:-300}
WT=$WT_ROOT/${RUN_NAME:-run}-$lot
BR=work/$lot; ST=$RUN_DIR/lotes/$lot.status
mkdir -p "$RUN_DIR"/{lotes,briefs,reports,reviews,prompts,packages}
log(){ echo "$(date +%H:%M:%S) $*" >> "$ST"; }
fill(){ local t=$1; shift; local s; s=$(cat "$t"); while [ $# -gt 1 ]; do s=${s//"$1"/"$2"}; shift 2; done; printf '%s\n' "$s"; }
constraints(){ [ -f "$RUN_DIR/global-constraints.md" ] && cat "$RUN_DIR/global-constraints.md"; }
suite(){ (cd "$WT" && ${DEVSHELL:-} bash -c "$TEST_CMD" 2>&1 | grep -E "^test result|$FAIL_RE") > "$1" 2>&1; ! grep -qE "$FAIL_RE" "$1"; }
verdict(){ grep -aoE 'VERDICT: (CLEAN|OPEN)' "$1" 2>/dev/null | tail -1 | awk '{print $2}'; }

if [ ! -d "$WT" ]; then
  git -C "$REPO" worktree add -b "$BR" "$WT" "$base" >/dev/null 2>&1 || git -C "$REPO" worktree add "$WT" "$BR" >/dev/null 2>&1 || { log "ERROR worktree"; exit 2; }
  [ -n "${SEED_CMD:-}" ] && (cd "$WT" && bash -c "$SEED_CMD")
  log "worktree $WT branch $BR base $(git -C "$WT" rev-parse --short HEAD)"
fi
cd "$WT"
for n in "$@"; do
  brief=$RUN_DIR/briefs/task-$n-brief.md; report=$RUN_DIR/reports/task-$n-report.md
  if [ -n "${FINDINGS:-}" ]; then cp "$RUN_DIR/fix-wave/$n.md" "$brief"; itpl=$TPL/fix-implementer.md; rtpl=$TPL/rereview.md
  else "$HERE/brief.sh" "$WT/$PLAN_REL" "$n" "$brief" || { log "Task $n: ERROR brief"; continue; }; itpl=$TPL/implementer.md; rtpl=$TPL/reviewer.md; fi
  BASE=$(git rev-parse HEAD); sid=$(cat /proc/sys/kernel/random/uuid 2>/dev/null || uuidgen)
  ip=$RUN_DIR/prompts/task-$n-impl.md
  { fill "$itpl" @N@ "$n" @BRIEF@ "$brief" @REPORT@ "$report" @WT@ "$WT" @BR@ "$BR"; constraints; } > "$ip"
  log "Task $n: implementer start base=${BASE:0:7} session=$sid model=${MUSE_MODEL:-default}"
  SESSION_ID=$sid "$HERE/muse-run.sh" "task-$n-impl" "$WT" "$ip" "$STEPS_IMPL" high
  HEAD=$(git rev-parse HEAD)
  [ "$HEAD" = "$BASE" ] && { log "Task $n: NO COMMIT (see $report)"; continue; }
  log "Task $n: implementer done ${BASE:0:7}..${HEAD:0:7}"
  prev=$BASE; findings=$brief; round=0
  while :; do
    pkg=$RUN_DIR/packages/task-$n-r$round.diff; "$HERE/review-package.sh" "$prev" "$HEAD" "$pkg"
    st=$RUN_DIR/reports/task-$n-suite-r$round.txt; green=1
    if suite "$st"; then log "Task $n: suite green r$round"; else green=0; log "Task $n: SUITE RED r$round ($st)"
      { echo; echo "## Full suite run by the orchestrator"; echo '```'; cat "$st"; echo '```'; echo "Each failure is a Critical finding unless the diff shows the test is unaffected."; } >> "$pkg"; fi
    out=$RUN_DIR/reviews/task-$n-r$round.md; rp=$RUN_DIR/prompts/task-$n-review-r$round.md
    t=$rtpl; [ $round -gt 0 ] && t=$TPL/rereview.md
    { fill "$t" @N@ "$n" @BRIEF@ "$brief" @REPORT@ "$report" @BASE@ "$prev" @HEAD@ "$HEAD" @PKG@ "$pkg" @OUT@ "$out" @FINDINGS@ "$findings"; constraints; } > "$rp"
    "$HERE/muse-run.sh" "task-$n-review-r$round" "$WT" "$rp" 120 high
    v=$(verdict "$out"); [ $green = 0 ] && v=OPEN
    log "Task $n: review r$round VERDICT=${v:-?}"
    [ "$v" = CLEAN ] && { log "Task $n: complete (${BASE:0:7}..${HEAD:0:7}, clean)"; break; }
    [ $round -ge "$MAX_ROUNDS" ] && { log "Task $n: OPEN AT CAP -> escalate (fresh implementer, stronger MUSE_MODEL) — findings $out"; break; }
    round=$((round+1)); prev=$HEAD; findings=$out
    fp=$RUN_DIR/prompts/task-$n-fix$round.md; fill "$TPL/fix.md" @N@ "$n" @FINDINGS@ "$findings" @REPORT@ "$report" @BRIEF@ "$brief" > "$fp"
    SESSION_ID=$sid "$HERE/muse-run.sh" "task-$n-fix$round" "$WT" "$fp" 200 high
    HEAD=$(git rev-parse HEAD)
    [ "$HEAD" = "$prev" ] && { log "Task $n: fix round $round NO COMMIT -> escalate — findings $findings"; break; }
  done
done
log "LOT $lot END head=$(git rev-parse --short HEAD)"
