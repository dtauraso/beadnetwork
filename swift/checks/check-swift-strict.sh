#!/usr/bin/env bash

# PLACEMENT: swift/**/*.swift | Swift 6 strict concurrency in both halves: no @unchecked Sendable, nonisolated(unsafe) or @preconcurrency; package and app stay in Swift 6 mode

set -euo pipefail

REPO_ROOT="$(git rev-parse --show-toplevel)"
cd "$REPO_ROOT"

PACKAGE=swift/BeadNetworkKit/Package.swift
PROJECT=swift/BeadNetwork/BeadNetwork.xcodeproj/project.xcproj

fail=0

for f in "$PACKAGE" "$PROJECT"; do
  if [ ! -f "$f" ]; then
    echo "SWIFT STRICT: $f is missing — this guard reads it to confirm Swift 6 mode."
    fail=1
  fi
done

if [ -f "$PACKAGE" ] && ! grep -Eq '^// swift-tools-version: *([6-9]|[1-9][0-9])\.' <<< "$(head -1 "$PACKAGE")"; then
  echo "SWIFT STRICT: $PACKAGE must declare swift-tools-version 6.0 or later (Swift 6 language mode):"
  echo "  $(head -1 "$PACKAGE")"
  fail=1
fi

if [ -f "$PROJECT" ]; then
  bad="$(grep -n '"SWIFT_VERSION"' "$PROJECT" | grep -Ev '"SWIFT_VERSION": *"([6-9]|[1-9][0-9])(\.[0-9]+)?"' || true)"
  if [ -n "$bad" ] || ! grep -q '"SWIFT_VERSION"' "$PROJECT"; then
    echo "SWIFT STRICT: the app must build in Swift 6 mode (SWIFT_VERSION 6 or later) in $PROJECT:"
    printf '  %s\n' "${bad:-no SWIFT_VERSION setting}"
    fail=1
  fi
fi

hits="$(git ls-files -co --exclude-standard -- swift \
  | grep '\.swift$' \
  | while IFS= read -r f; do
      [ -f "$f" ] || continue
      sed 's|//.*||' "$f" | grep -nE '@unchecked[[:space:]]+Sendable|nonisolated[[:space:]]*\([[:space:]]*unsafe[[:space:]]*\)|@preconcurrency' \
        | sed "s|^|$f:|" || true
    done)"

if [ -n "$hits" ]; then
  echo "SWIFT STRICT: an escape hatch from Swift 6 strict concurrency. The allowlist is empty:"
  echo "make the value Sendable, or give the state one owning task or actor, instead:"
  printf '  %s\n' "$hits"
  fail=1
fi

exit $fail
