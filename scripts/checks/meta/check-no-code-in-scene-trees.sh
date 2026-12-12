#!/usr/bin/env bash

# PLACEMENT: none | a scene tree is data the loader enumerates; one stray script in it and the loader refuses the whole scene, which presents as a blank editor

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(git rev-parse --show-toplevel)"
cd "$REPO_ROOT"

python3 - <<'PY'
import json
import pathlib
import sys

scenes = sorted(p for p in pathlib.Path(".").glob("*.scene")
                if p.is_dir() and (p / "scene.json").is_file())

if not scenes:
    print("check-no-code-in-scene-trees: MISCONFIGURED — found no scene package (a *.scene "
          "directory with scene.json); this would check nothing", file=sys.stderr)
    sys.exit(1)

CODE = {".sh", ".py", ".go", ".ts", ".tsx", ".mjs", ".js"}

offenders = []
for scene in scenes:
    for f in scene.rglob("*"):
        if f.is_file() and f.suffix in CODE:
            offenders.append(f)

bad_ids = []
for scene in scenes:
    for nodes in [scene / "nodes", *scene.rglob("steps/*/nodes")]:
        if not nodes.is_dir():
            continue
        for entry in nodes.iterdir():
            if not entry.name.isdigit():
                bad_ids.append(entry)

if offenders or bad_ids:
    print("CODE INSIDE A SCENE TREE — the loader reads these directories as data:")
    for f in sorted(set(offenders) | set(bad_ids)):
        print(f"  {f}")
    print()
    print("  Package.read reads every entry under a nodes/ directory as a node id and refuses")
    print("  the whole scene when one does not, so a single script dropped in here stops the")
    print("  scene from loading.")
    print("  A guard belongs next to the CODE that depends on the data, not inside the data.")
    sys.exit(1)

counted = sum(1 for s in scenes for _ in s.rglob("*"))
print(f"check-no-code-in-scene-trees: clean ({len(scenes)} scene(s), {counted} entries, no code)")
PY
