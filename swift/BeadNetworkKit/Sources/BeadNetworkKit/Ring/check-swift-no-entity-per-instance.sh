#!/usr/bin/env bash

# PLACEMENT: swift/BeadNetworkKit/Sources/BeadNetworkKit/{Ring,Node/BeadAnimation,Node/Interior,Node/Edge}/**/*.swift | no Entity made per bead, node or edge; each draws as one instanced entity written in place (P45, P46)
set -euo pipefail

REPO_ROOT="$(git rev-parse --show-toplevel)"
cd "$REPO_ROOT"

PKG=swift/BeadNetworkKit/Sources/BeadNetworkKit
DIRS=("$PKG/Ring" "$PKG/Node/BeadAnimation" "$PKG/Node/Interior" "$PKG/Node/Edge")
ALLOWED_INSTANCE="$PKG/Ring/NodeShape/NodeRings.swift:            entity = ModelEntity(mesh: mesh, materials: [material])"

fail=0
hits="$(grep -rnE '\b(Model)?Entity\(|\.clone\(' --include='*.swift' "${DIRS[@]}" || true)"
bad=""
instance_seen=0
while IFS= read -r line; do
  [[ -z "$line" ]] && continue
  file="${line%%:*}"
  rest="${line#*:}"
  text="${rest#*:}"
  if [[ "$file:$text" == "$ALLOWED_INSTANCE" ]]; then
    instance_seen=1
    continue
  fi
  if [[ "$text" =~ ^[[:space:]]*let[[:space:]]+root[[:space:]]*=[[:space:]]*Entity\(\)[[:space:]]*$ ]]; then
    continue
  fi
  bad+="$line"$'\n'
done <<< "$hits"

if [[ -n "$bad" ]]; then
  echo "ENTITY MADE PER INSTANCE: beads, node rings and edges each draw as ONE instanced"
  echo "ModelEntity (NodeShape.Instanced) whose transforms are rewritten in place each frame, under"
  echo "one root Entity. Making an entity per bead, node or edge rebuilds the scene graph as the"
  echo "network runs — add a transform to the instance list instead:"
  printf '  %s' "$bad"
  fail=1
fi

if [[ $instance_seen -eq 0 ]]; then
  echo "STALE ALLOW: check-swift-no-entity-per-instance.sh allows the one ModelEntity in"
  echo "NodeShape.Instanced's init, and that line has moved or gone — update ALLOWED_INSTANCE:"
  echo "  $ALLOWED_INSTANCE"
  fail=1
fi

exit $fail
