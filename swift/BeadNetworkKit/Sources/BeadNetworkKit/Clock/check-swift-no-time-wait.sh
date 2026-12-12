#!/usr/bin/env bash

# PLACEMENT: swift/**/*.swift | nothing waits on time: no Task.sleep, Timer, asyncAfter, sleep or clock wait; time is the pulse Clock/Source.swift sends from the display link
set -euo pipefail

REPO_ROOT="$(git rev-parse --show-toplevel)"
cd "$REPO_ROOT"

PATTERN='Task\.sleep|\bTimer\b|asyncAfter|\busleep\(|\bnanosleep\(|Thread\.sleep|\bsleep\(|ContinuousClock|SuspendingClock|\.sleep\(for:|\.sleep\(until:|DispatchSourceTimer|makeTimerSource|NSTimer'

hits="$(grep -rnE "$PATTERN" --include='*.swift' swift || true)"

if [[ -z "$hits" ]]; then
  exit 0
fi

echo "TIME WAIT IN THE SWIFT APP: time is the pulse the clock (Clock/Source.swift) sends each"
echo "display-link frame. A task that sleeps or sets a timer keeps time of its own and stops taking"
echo "its inbox while it waits. Wait on the pulse, or on the thing you are waiting for (await a task):"
printf '  %s\n' "$hits"
exit 1
