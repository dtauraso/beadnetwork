# Plan: a scene is one saved document

## Intent

A scene's authored content survives a relaunch as one `Codable` file, `scene.json`, kept in the
app's Documents. The per-value `.bin` files, their byte formats and the layered folders they sit
in leave the app.

## Why

The `.bin` layout was built as a channel: Go wrote a value, TS watched the file and drew it. One
value per file let each side see exactly what changed. The editor is now one Swift process. The
tasks own the running state and publish it, and the view reads what they publish, so no reader
on another side is left. What has to outlive the process is the content you author: the network
and the φ, θ steps. That is a document, and it is kept as one.

## What the document holds

```
scene.json
  constants     ρ, constant r, max index φ, max index θ
  nodes         id, kind, polar index (φ, θ, r), gate, initial values, repeat, held
  edges         from, to, kind, delta index (φ, θ, r), source handle, target handle
  steps         the step tree: each step's name, its nodes (kind, at φ θ r, press locks,
                play scale) and its amounts (from, to, φ θ r, increments, picked),
                with its child steps
```

The field list is drawn from the files each scene holds today. The implementation reads every
file kind a loader reads and gives each its field. No field holds anything Go or TS needed.

Three things in today's files have no field:

- **Counts** (`counts/nodes.bin`, `counts/edges.bin`). They are the lengths of `nodes` and `edges`.
- **Base and drag as two layers.** A node's tracked `base/` and ignored `drag/` exist so git kept
  the authored position while your moves stayed local. In the document a node has one position,
  and a drag changes it.
- **Running state.** Beads in flight and values a kind holds while it runs stay in the tasks, as
  they do now. The document holds a node's initial `held`, not its live one.

## Who writes it

Each node's position, out-edges and stored vectors are owned by its geometry task (MODEL.md), so
no task holds the whole network. The document gets one owner: the scene's **saver**, a task that
blocks on its own `AsyncStream` inbox, paced by nothing, like the geometry task.

- At load it is given the decoded document, and it is the only code that writes `scene.json`.
- Each place that writes `.bin` files today sends the saver a message instead:
  - `Dispatch` create and delete: `.created(node, edges)`, `.deleted(node)`.
  - The geometry task, where it persists the drag index files: `.moved(node, index, outEdges)`,
    with the node's own index and the delta of each out-edge it owns.
  - The frame popover's Apply: `.constants`.
  - The step store's writes (name, heads, amounts, nodes): `.steps(tree)`.
- The saver applies the message to its copy and rewrites `scene.json` atomically, at most once
  each time its inbox runs dry, so a drag's sixty moves a second become one write when the hand
  stops.

No task reads the saver's copy. The saver only receives, so it adds no path by which one task
waits on another. A send to it does not wait, like every send in the network (MODEL.md, "A send
does NOT wait").

## Load

`Startup` decodes `scene.json` once, validates it as the loaders do today (an unknown kind, an
unknown port and fan-in are refused with a `LoadError`), and gives each node's three tasks their
own part. An undecodable file is refused at load with its path and the decoder's message. The app
does not start that scene from a partial document.

## View state

View preferences are not part of the document. The camera, speed, overlays, open step and selected
tab move to SwiftUI's `@SceneStorage` and `@AppStorage`, which keep them without files of ours.

## Migration

A scene folder with no `scene.json` is read once by the readers that exist today and written out
as `scene.json`. This runs in the app at launch, so the iPad's own steps, which differ from the
repo's, are carried over where they are. The folder stays beside the new file until you have
checked the scene in the editor, and a later commit deletes the folders and the readers together.

Then these leave the app: the `Files.Leaf` types and `ValueFile.swift`'s readers and writers,
`Bytes.swift`, the `pairs.bin` and node-file byte formats, `NodeFiles.swift`, and the folder walks
in `StepStore` and `Startup`.

## Verification

- The saver's write failure is logged through `Trace` with the path and error. A message the saver
  cannot apply (an unknown node id, say) is a `preconditionFailure` opening with its site tag,
  because no edit path can name a node the document lacks.
- Driving the editor: author a step, drag a node, place and delete a node, change the constants,
  relaunch, and see each one come back. Done on the simulator, then on the iPad after its
  migration.

## Open question

Whether `scene.json` is tracked in git. Tracked, the steps you author get history and a backup
off the device. Ignored, they live only on each device, as the `steps/` folders do now.
