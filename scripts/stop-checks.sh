#!/usr/bin/env bash

set -u

MODE="hook"
if [ "${1:-}" = "--cli" ]; then
  MODE="cli"
fi

CALLER_CWD="$PWD"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)" || {
  echo "stop-checks: MISCONFIGURED — cannot resolve script directory." >&2
  exit 1
}
LIB_DIR="$SCRIPT_DIR/lib"

# Each lib below is sourced (not exec'd) into THIS shell on purpose: the phases share
# $MODE/$ROOT/$out/$fail as plain globals, and the always-exit-0 JSON-block protocol below
# has to run in the one process that decides pass/fail.
source "$LIB_DIR/env.sh"
source "$LIB_DIR/changed-files.sh"
source "$LIB_DIR/go-checks.sh"
source "$LIB_DIR/ts-checks.sh"
source "$LIB_DIR/swift-checks.sh"
source "$LIB_DIR/guards.sh"
source "$LIB_DIR/branch-name.sh"

resolve_repo_root_or_block
cd_to_root_or_die

if [ "$MODE" = "cli" ] && tree_already_verified; then
  echo "stop-checks: clean (tree $(git rev-parse --short HEAD^{tree}) already verified)" >&2
  exit 0
fi

if [ "$MODE" = "cli" ]; then
  changed="$(collect_changed_files)"
else
  changed="$(collect_changed_since_last_check)"
fi
go_changed=$(echo "$changed" | grep -E '\.go$' || true)
ts_changed=$(echo "$changed" | grep -E '\.' | grep -E '\.(ts|tsx)$' || true)
css_changed=$(echo "$changed" | grep -E '\.' | grep -E '\.css$' || true)
swift_changed=$(echo "$changed" | grep -E '(\.swift|\.pbxproj)$' || true)

fail=0
out=""
TOTAL_T0=$SECONDS

run_go_checks
run_ts_checks
run_swift_checks

if [ "$MODE" = "cli" ] || [ -n "$(printf '%s' "$changed" | tr -d '[:space:]')" ]; then
  run_guards
fi

if [ $fail -ne 0 ]; then
  if [ "$MODE" = "cli" ]; then

    printf 'stop-checks: FAILED\n\n%b\n' "$out" >&2
    exit 1
  fi

  python3 -c "
import json, sys
reason = 'Pre-stop checks failed. Fix before stopping:\n\n' + sys.stdin.read()
print(json.dumps({'decision': 'block', 'reason': reason}))
" <<< "$(printf '%b' "$out")"
  exit 0
fi

mark_stop_check_done
nudge_branch_name

if [ "$MODE" = "cli" ]; then
  mark_tree_verified
  echo "stop-checks: clean in $((SECONDS - TOTAL_T0))s" >&2
fi
exit 0
