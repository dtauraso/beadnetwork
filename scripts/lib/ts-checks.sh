#!/usr/bin/env bash

# Sourced by scripts/stop-checks.sh. Reads/writes the orchestrator's globals
# ($ts_changed, $css_changed, $out, $fail) directly.

run_ts_checks() {
  if [ -z "$ts_changed" ] && [ -z "$css_changed" ]; then
    return
  fi

  if [ -n "$ts_changed" ]; then
    phase_start "tsc"
    if ! tsc_out=$(npx --no-install tsc --noEmit --incremental --tsBuildInfoFile .beadnetwork-cache/tsc.tsbuildinfo 2>&1); then
      out+="tsc --noEmit failed:\n$tsc_out\n\n"
      fail=1
    fi
    phase_end
  fi

  phase_start "eslint"
  if ! eslint_out=$(bash scripts/checks/lang/check-eslint.sh 2>&1); then
    out+="check-eslint failed:\n$eslint_out\n\n"
    fail=1
  fi
  phase_end
}
