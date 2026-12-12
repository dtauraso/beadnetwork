---
paths:
  - "swift/BeadNetworkKit/Sources/BeadNetworkKit/Node/Files/**"
  - "swift/BeadNetworkKit/Sources/BeadNetworkKit/Scene/Topology/**"
  - "topology/**"
---

# Persistence — each owner writes its own file

The network's rule applied to disk: per owner, no shared mutable state, no coordinator. A scene
is a folder in the app's Documents folder; `topology/`, `topology-phi-theta/` and
`topology-alpha/` in the repo are the seeds, copied there by hand (the Files app on the iPad, `xcrun simctl get_app_container` on the simulator).

## The layout is an adjacency list

Everything about a node lives under its own directory. There is no top-level `edges/`.

```
topology/
├── counts/                  nodes and edges, one integer each
├── constants/               constant-r, max-index-phi, max-index-theta — read once
├── nodes/<id>/
│   ├── base/                type, index-phi/-theta/-r: the authored position — TRACKED
│   ├── drag/                index-phi/-theta/-r: the node's position delta — written by the app
│   ├── data/                the kind's own data (init, repeat, send-rules/<port>)
│   ├── edges/<label>/       OUTGOING only: wiring and the authored delta — TRACKED
│   └── drag/edges/<label>/  that edge's accumulated delta — written by the app
└── view/                    camera, overlays, s.bin, tick-ms.bin — one value per file
```

**One primitive per file, and the directory hierarchy is the nested dict.** A directory is an
object, a file is a leaf holding one primitive, and numbered files are an array sorted
numerically. A non-integer name in an array directory is a load error, never a skipped element.
Files are written whole through a temporary file and a rename (`writeAtomicIfChanged`), and only
when the value changed.

**Base and drag are held separately, never summed into one stored value.** The authored position
is `base`; a drag only ever writes `drag`. A node's position is `base` composed with `drag`.

## The owner writes, and owns the path

- **One owner writes inside `nodes/<id>/`: that node's geometry task.** It writes its own
  `drag/` and the `drag/edges/<label>/` of every edge leaving it (`NodeRun.GeomTask.write`).
- Scene-level state (camera, overlays) belongs to the view.
- The selected scene is persisted at the anchor, the app's Application Support folder, never
  inside a scene, since a selection stored inside one scene cannot be read while another is
  loaded.

## A topology is a directory tree, always

Node ids ARE numbers; they are strings only because they are directory names. A node directory
name that is not a number, an id below 1, or a duplicate is a LOAD ERROR naming the directory
(`validateNodeIDs`), never a silent fallback. Edge directories are labels and sort
lexicographically.
