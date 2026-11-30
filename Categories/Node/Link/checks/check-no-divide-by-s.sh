#!/usr/bin/env bash

# PLACEMENT: Categories/Node/Link/**/*.go, Categories/Vectors/Axis/*.go, Categories/Node/Links/**/*.go, Categories/Chrome/Pills/Builder/**/*.go | amounts, increment and the reference are whole numbers (Ints, Ref), the Δ sum is whole ticks (Sum), and s only multiplies: no float increment/reference, no division by s

set -euo pipefail

REPO_ROOT="$(git rev-parse --show-toplevel)"
cd "$REPO_ROOT"

report="$(python3 - <<'PY'
import os, re

hits = []
axis = "Categories/Vectors/Axis/axis.go"
if not re.search(r'^type Ints struct\{ Phi, Theta, R, S int \}$', open(axis, encoding="utf-8").read(), re.M):
    hits.append(f"{axis}: Ints is not `struct{{ Phi, Theta, R, S int }}` — Δ and increment numbers are whole")
place = "Categories/Node/Links/place.go"
if not re.search(r'^type Ref struct\{ Phi, Theta, S int \}$', open(place, encoding="utf-8").read(), re.M):
    hits.append(f"{place}: Ref is not `struct{{ Phi, Theta, S int }}` — the reference Δφ and Δθ are whole")
link = "Categories/Node/Link/link.go"
src = open(link, encoding="utf-8").read()
if not re.search(r'^type Link struct \{\n\tFrom, To string\n\tDelta    Sum\n\}$', src, re.M):
    hits.append(f"{link}: Link is not From, To and Delta Sum — a link is its Δ sum alone; increments and locks live on the step, play state on the peer")
if not re.search(r'^type Sum struct\{ Phi, Theta, R, S int \}$', src, re.M):
    hits.append(f"{link}: Sum is not `struct{{ Phi, Theta, R, S int }}` — the Δ sum holds whole ticks, S per step, for φ, θ and r")

divide = re.compile(r'/\s*(float64\()?\s*(s|S|[\w.]*\.S|ShownS\([^)]*\)|ScaleOf\([^)]*\)|SOf\([^)]*\))\b\)?')
for root in ("Categories/Node/Link", "Categories/Node/Links","Categories/Chrome/Pills/Builder", "Categories/Scene/Dispatch"):
    for p in sorted(os.path.join(d, f) for d, _, fs in os.walk(root) for f in fs):
        if not p.endswith(".go"):
            continue
        for i, line in enumerate(open(p, encoding="utf-8"), 1):
            code = line.split("//", 1)[0]
            if divide.search(code):
                hits.append(f"{p}:{i}: divides by s: {line.strip()}")
print("\n".join(hits))
PY
)"

if [ -n "$report" ]; then
  echo "check-no-divide-by-s: s only multiplies (shown = number × s); a number is never divided by s and Δ/increment are never floats:" >&2
  echo "$report" >&2
  exit 1
fi
