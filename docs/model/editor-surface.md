# Model — editor surface

[← MODEL.md](../../MODEL.md)

## Editor surface

The model lives in the node tasks. The view (SwiftUI and RealityKit, on the main actor) is
**draw and forward only**: it reads what the tasks published and draws it, and it turns
touches, the Pencil and keys into messages. It holds no domain state, never sets node state
and never tells a node when a bead arrived.

- **The scene is PUBLISHED VALUES, not files.** Each task sends what it shows, as a
  `Block.Value`, into the scene's one `published` stream: the geometry task sends `.node` and
  `.edges`, the animation task sends `.beads`, and the kind sends `.interior` through its
  `Ports`. Each value is the whole current value for that node, so the newest one wins.
- **`Block.Latest`** holds the newest value per node id, and bumps `nodesVersion` or
  `beadsVersion`. `NetworkView` reads the stream into it on the main actor, and rebuilds the
  RealityKit entities (`NetworkEntities.swift`) when a version moves. Nothing in the view owns
  traversal timing, positions or geometry.
- **Input is messages.** A drag is `.drag(target:)` to the grabbed node's geometry task: the
  world point under the finger, which the task measures against the scene sphere and works with
  in polar from there. The point is hit by a ray–sphere test in the view, since the view holds
  the entities. Orbit, pan and pinch move the camera in the view (`NetworkGestures.swift`,
  `swift/BeadNetworkKit/Sources/BeadNetworkKit/Scene/Gesture/Orbit.swift`, `swift/BeadNetworkKit/Sources/BeadNetworkKit/Scene/Drag/TwoFingerPan.swift`). Create and delete write the
  scene's files and reload it (`Scene/Dispatch/`).
- **The chrome** (`swift/BeadNetworkKit/Sources/BeadNetworkKit/Chrome/`) is the UI that is not the
  diagram: the tab strip, the pills, the panels, the dock. It does not edit the topology except
  through the scene's own files and a reload.
- **Persisted view state** sits beside its scene: the camera (`swift/BeadNetworkKit/Sources/BeadNetworkKit/Scene/Camera/CameraFile.swift`),
  and the overlays. The selected node is not saved.
