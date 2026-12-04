#!/usr/bin/env bash
set -euo pipefail
acts=$1 runs=$2
shift 2
repo=$(git rev-parse --show-toplevel)
case $acts in /*) ;; *) acts=$PWD/$acts ;; esac
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
go build -o "$scratch/bn" "$repo/Start"
for sc in "$@"; do
	for i in $(seq "$runs"); do
		rm -rf "$scratch/run"
		mkdir -p "$scratch/run"
		cp -R "$repo/topology" "$repo/$sc" "$scratch/run/"
		printf '%s' "$sc" >"$scratch/run/topology/view/scene/selected.bin"
		rm -f "$scratch/in"
		mkfifo "$scratch/in"
		sleep 600 >"$scratch/in" 2>/dev/null </dev/null &
		keep=$!
		(cd "$scratch/run" && "$scratch/bn" -topology "$scratch/run/topology" -duration "${DURATION:-20s}" -acts "$acts" <"$scratch/in" >/dev/null 2>"$scratch/err") || true
		kill "$keep" 2>/dev/null || true
		wait "$keep" 2>/dev/null || true
		echo "== $sc, run $i"
		grep -v '^$' "$scratch/err" | tail -3 || true
		go run "$repo/scripts/readtrace" "$scratch/run/$sc/view/pairs/trace.bin" |
			sed 's/.*label=\([a-z-]*\).*text=/\1 /'
	done
done
