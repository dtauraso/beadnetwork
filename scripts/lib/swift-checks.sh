#!/usr/bin/env bash

run_swift_checks() {
  [ -z "$swift_changed" ] && return
  if ! command -v xcodebuild >/dev/null 2>&1; then
    out+="swift: xcodebuild is not installed, so the Swift package and app were not built\n\n"
    fail=1
    return
  fi

  phase_start "swift build"
  if ! sw_out=$(cd swift/BeadNetworkKit && swift build 2>&1); then
    out+="swift build failed:\n$(printf '%s\n' "$sw_out" | sed 's/\x1b\[[0-9;]*m//g' | grep -E ' error:' | sort -u | head -40)\n\n"
    fail=1
  fi
  phase_end

  phase_start "xcodebuild"
  if ! xc_out=$(xcodebuild -quiet -project swift/BeadNetwork/BeadNetwork.xcodeproj -scheme BeadNetwork \
      -destination 'generic/platform=iOS Simulator' \
      -derivedDataPath "${TMPDIR:-/tmp}/beadnetwork-stop-checks-dd" build 2>&1); then
    out+="xcodebuild failed:\n$(printf '%s\n' "$xc_out" | grep -E ' error' | sort -u | head -40)\n\n"
    fail=1
  fi
  phase_end
}
