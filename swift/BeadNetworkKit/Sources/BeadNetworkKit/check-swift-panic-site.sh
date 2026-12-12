#!/usr/bin/env bash

# PLACEMENT: swift/**/*.swift | every preconditionFailure, precondition, fatalError and assert names its site first: "Type.func: what went wrong"
set -euo pipefail

REPO_ROOT="$(git rev-parse --show-toplevel)"
cd "$REPO_ROOT"

CALL='\b(preconditionFailure|fatalError|assertionFailure|precondition|assert)\('
SITE='"([A-Za-z_][A-Za-z0-9_]*|\\\([A-Za-z_][A-Za-z0-9_]*\))(\.([A-Za-z_][A-Za-z0-9_]*|\\\([A-Za-z_][A-Za-z0-9_]*\)))*: '
NAMED="\\b(preconditionFailure|fatalError|assertionFailure)\\($SITE|\\b(precondition|assert)\\(.*, $SITE"

bad="$(grep -rnE "$CALL" --include='*.swift' --exclude-dir=.build --exclude-dir=DerivedData swift | grep -vE "$NAMED" || true)"

if [[ -z "$bad" ]]; then
  exit 0
fi

echo "PANIC WITHOUT ITS SITE: a failure that stops the app is read once, in a crash log, by"
echo "someone who did not write it. Start the message with the site that fired it, as"
echo "\"clock.Source.start: the display link is already running\" does, then say what broke,"
echo "on the one line with the call:"
printf '  %s\n' "$bad"
exit 1
