#!/usr/bin/env bash
# Commit list + stat + diff with context, in one file for the reviewer.
# usage: review-package.sh <base> <head> <out>
set -euo pipefail
{ echo "# Review package $1..$2"; echo; echo '## Commits'; git log --oneline "$1..$2"; echo; echo '## Stat'; git diff --stat "$1" "$2"; echo; echo '## Diff'; git diff -U10 "$1" "$2"; } > "$3"
