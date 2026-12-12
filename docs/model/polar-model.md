# Model — node positions & movement locks (the polar model)

[← MODEL.md](../../MODEL.md)

## Node positions & movement locks (the polar model)

Node geometry is **pure polar**. The scene sphere's centre is the only cartesian value that is
**persisted and authoritative**: the world anchor. It is not the only cartesian value that
exists (the camera pose, bead segments and node world centres are cartesian too), but every
other one is **derived** from this anchor (`sceneCenter + polar2cart(…)`, `EdgeGeom.worldPos`)
or lives only in the view. None is persisted, and none is a source of truth.

- **Scene sphere.** A persisted reference (`swift/BeadNetworkKit/Sources/BeadNetworkKit/Scene/Startup/SceneSphere.swift`), not the
  centroid of the nodes, which moves with them. It has a cartesian centre and a radius that
  fits the diagram. **It is established once and never moves.** It is a separate thing from the
  camera pivot, and orbit, pan and pinch all leave it alone.

  > **Rejected: pan moves the sphere.** Coupling a camera move to the sphere once left the two
  > out of step until a later update reconciled them with a jump. The cost of a fixed sphere,
  > stated so it is a choice: the polar frame is best conditioned near the centre it was fitted
  > to. Pan far away and drag there, and you work at large `r`, where a small angular step moves
  > a node a long way. If that becomes real friction, a scene pan is its own gesture, never a
  > side effect of a camera move.

- **A centre is a sum of polar vectors from ONE centre, the scene sphere's.** There is NO
  hierarchy between nodes: every node hangs off the scene centre directly, one hop.

- **A node is a point and an edge is the triple that closes the triangle.** A node's own point
  is a quantised index (`polarindex.Index`: φ, θ and r indexes × the scene's own constants,
  `swift/BeadNetworkKit/Sources/BeadNetworkKit/Vectors/PolarIndex/PolarIndex.swift`), persisted as its `base` plus its `drag` offset. That
  is the sole authored position: the value IS index × constant, never a second stored copy. An
  edge carries `D`, the triple from its source to its target, persisted the same way in that
  edge's own files under its source (integer steps).

  ```
  A = the source's own point       D = the edge's triple       B = the target's point
  A + D = B
  ```

  **`D` starts AT THE SOURCE.** Its `φ` IS the angle from that node's own +y pole to its
  neighbour, its `θ` the turn around that pole, its `r` the distance. At load each edge is
  checked to close (`reportEdgeClosure`), and one that does not is reported with both ids and
  all three triples.

- **A move is the same triangle.** Drag a node by `Δ`: every edge it owns loses `Δ`, and each
  partner is TOLD `Δ` (`.neighborMoved`) and adds it to its own edges toward the mover
  (`NodeRun.GeomTask.drag`, `neighborMoved`). No node reads another node's position. Each task
  persists its own changed offsets and derives its edges again.

  **Do not "tidy" a triple after arithmetic.** Folding a result back into canonical ranges
  (`r ≥ 0`, `φ ∈ [0,π]`) removes nothing: each fold pays for itself by rewriting the other two
  components, so the triple points somewhere the arithmetic never said. One such fold broke
  `A + (B − A) = B` and walked a node outward 118 → 373 → 1891 across reloads.

  **This is not the rejected double-link.** An earlier model had each endpoint of an edge
  holding its OWN quantised bearing and distance to the other, re-quantised on every drag, and
  the two were measured disagreeing with the node's own position. Here there is ONE record of a
  node's position, and an edge's triple is maintained by composition, never re-derived.

- **Every bead on an edge is a placement along that edge's segment**: `slot × slotR` from the
  source's rim. It is never stored as an independent absolute position. The animation task
  publishes the world position itself, so the view sums nothing.

- **No blow-up, by construction.** An offset is STORED and only carried through composition or
  shifted by a told `Δ`. It is NEVER re-derived as `cart2polar(node − center)` from a live
  world while a move is spreading. That reconstruction against a moving reference is what once
  sent positions to infinity, and it has no call site to write. The one place a cartesian point
  becomes polar is a drag's target, measured once against the fixed sphere.
