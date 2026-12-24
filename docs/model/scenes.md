# Model — scenes

[← MODEL.md](../../MODEL.md)

## Scenes

A **scene** is a complete, independently loadable topology tree, with its own `counts/`,
`nodes/` and `view/`. There is more than one: they are SIBLING folders in the app's Documents
folder (e.g. `topology/` and `topology-phi-theta/`), not one topology with variants inside it.
`Scenes.all` (`swift/BeadNetworkKit/Sources/BeadNetworkKit/Scene/SceneList/Scenes.swift`) declares
the known ones: each `Scenes.Scene` holds its name, which is its tab, and its own capabilities
(speed slider, angles pill, node palette, overlays dock, which kinds it offers, its clock
divisor). There is no separate tab table to keep in sync with it.

**The tab strip lists the scene folders that are present**, in `Scenes.all` order, then any
other folder under its own name with the `Scenes.unlisted` capabilities (`Scenes.list`). A
declared scene whose folder is missing has no tab. Which one is selected is persisted at the
anchor, the app's Application Support folder, never inside a scene, since a selection stored
inside scene B could not be read while scene A is loaded.

A tab switch cancels the open scene's tasks, waits for them to end, and loads the selected
scene from its files (`ContentView.swift`'s `reload` and `open`). Only one scene runs at a
time, so the scenes share no state. Creating or deleting a node writes the scene's files and
reloads it the same way: its in-memory state (beads in flight) starts over, because a running
scene cannot take on or drop a node.

A scene is either a network (the bead kinds, `Startup.loadNetwork`) or a φ, θ card scene
(`Startup.load`, one `Places.Runner` task per node and one `Pairs.Runner` task per pair). Each has
its own file code, which the other never uses: `RingFiles` for a network, `Package` for φ, θ.

**There is no drag-mode fork.** Every scene drags CONTINUOUSLY: a node is one point, an edge
is the distance between two of them, and a drag says where the point went. Do not add a
per-scene quantised drag that steps the node one `beadStepR` at a time. It reads as smooth only
when the step is small against the scene, and a two-node scene ~40 across would move a fifth of
itself per step.
