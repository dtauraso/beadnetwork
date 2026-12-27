# Model

Read this before changing anything in the **network** (`swift/BeadNetworkKit/Sources/BeadNetworkKit/Node/`,
`swift/BeadNetworkKit/Sources/BeadNetworkKit/NodeKinds/`,
`swift/BeadNetworkKit/Sources/BeadNetworkKit/Scene/Startup/`) or anything that schedules or orders work.
If your reasoning slips out of the vocabulary at the bottom of this page, you are in the wrong
frame. Stop, re-read this file, and re-derive from the model.

The editor is one Swift 6 app (`swift/BeadNetwork/`) over one package (`swift/BeadNetworkKit/`).
The network runs as Swift tasks, and SwiftUI and RealityKit draw it in the same process.

## The network

The network is **nodes and the edges between them**. A node id NAMES a thing that is drawn.
**A node is THREE tasks, paced by three different things**, because it does three jobs that
have three different clocks. Each task reads its own `AsyncStream` inbox and owns its own state:

- The **kind task** (`NodeRun.KindTask`, `swift/BeadNetworkKit/Sources/BeadNetworkKit/Node/Run/NodeTasks.swift`) is paced by the
  display's pulse. It owns the kind's logic and its held values. It runs the kind's `step`
  once per NEW tick (a second pulse in the same tick is skipped). It takes `.bead` values
  arriving on its inputs, and it learns each out-edge's step count from `.outSteps`.
- The **animation task** (`BeadAnimation.Animation`, `swift/BeadNetworkKit/Sources/BeadNetworkKit/Node/BeadAnimation/Animation.swift`) is
  also paced by the pulse, but it counts SLOTS, not ticks. It owns the node's beads. It is
  not the kind's loop: when beads moved only on the kind's own cycle, how smoothly a bead drew
  was tied to how fast the network was set to run.
- The **geometry task** (`NodeRun.GeomTask`) is paced by nothing. It BLOCKS on its inbox
  (`.derive`, `.drag`, `.neighborMoved`) and runs when a message arrives, so a drag is served
  at the rate of the hand that is dragging. It owns the node's own polar position, its stored
  vector to each neighbour, and **its own out-edges**. It saves what it changes to its own files (`node.json`, `edges/`).

**A press goes to the edge, node or step it is for.** That thing changes, and saves the change
to its own file. Nothing keeps a copy of the whole scene while it runs.

**This is deliberately NOT one clock per node.** When geometry was done in the kind's paced
loop, a node accepted at most one move per cycle (up to ~1 s at low speed), while a hand
produces sixty. A hand movement must not be paced by a simulated one.

**The tasks share no memory.** Where one needs what another derived, it is a message: the
geometry task sends the animation task each edge's `.geom` placement (segment and step
count), and sends the kind task `.outSteps`. There is no lock, no actor shared between nodes
and no atomic in the network (`swift/BeadNetworkKit/Sources/BeadNetworkKit/Node/check-swift-no-locks.sh`).

**An edge has NO task.** Its segment, its step count and its saved offset are all
derived by the SOURCE node's geometry task, from the node's own polar position composed with
the stored vector to that neighbour. Nothing holds a copy of the far end's absolute position:
when a neighbour moves, the node is told how far it moved (`.neighborMoved`) and shifts its
own stored vector by that much. An `EdgeTable.Edge` is a plain record of endpoints and
plumbing, not an actor.

**A bead is node behaviour.** The SOURCE node's animation task owns the whole of it: it
accepts the value, holds it at a slot, advances that slot on its own pulse, computes the
position as `slot × slotR` along the segment, decides arrival when the slot reaches the step
count, and hands the value to the destination's kind task. One task owns that state from
placement to delivery.

**A node's input is fed by exactly one edge.** Fan-in is not part of the model; several
sources into one node use distinct inputs. The loader refuses a fan-in topology
(`checkEdges`, `swift/BeadNetworkKit/Sources/BeadNetworkKit/Scene/Startup/LoadNetwork.swift`). An inbox between two nodes is the task
boundary, nothing more. The network is self-scheduling: there is no central runner and no
walker. The network IS the running program.

A send does NOT wait. `NodeRun.send` yields into the destination's inbox and returns; the
source never waits on the destination. Behaviour emerges from wiring: the topology is the
logic.

## What things are

See [docs/model/entities.md](docs/model/entities.md) for the bead, the bead line, the node
task, the node's input and the display's pulse.

## Bead lifecycle, node lifecycle, and sending

See [docs/model/lifecycle.md](docs/model/lifecycle.md).

## Geometry, time, and the driver

See [docs/model/timing.md](docs/model/timing.md) for how edge geometry sets traversal slots,
why a bead in flight ignores a drag, and why there is no central walker.

## Drawing

The network publishes; the view draws. Every task sends what it shows as a `Block.Value`
(`.node`, `.edges`, `.beads`, `.interior`) into the scene's one `published` stream. The view
(`swift/BeadNetworkKit/Sources/BeadNetworkKit/Scene/NetworkView.swift`) reads that stream on the main actor into `Block.Latest`, which
holds the latest value per node and bumps a version, and the RealityKit entities are rebuilt
from it. The view computes no positions, no geometry and no traversal timing, and it never
tells a node when a bead arrived.

Input goes the other way as messages: a drag is a `.drag` to the grabbed node's geometry task,
which turns the world point into polar (`polar.cart2polar`, then `polarindex.measureIndex`).
See [docs/model/editor-surface.md](docs/model/editor-surface.md).

## Scenes

See [docs/model/scenes.md](docs/model/scenes.md) for what a scene is and how a tab switch works. The scene list and each scene's
fields are in `swift/BeadNetworkKit/Sources/BeadNetworkKit/Scene/SceneList/Scenes.swift`.

**Exception: the φ, θ scene.** It has no beads, so the bead sections do not apply. It has one
kind of task, the node, blocking on its own inbox and not running on the pulse; the speed slider
never reaches it ([docs/model/entities.md](docs/model/entities.md)).

- **The node** (`Places.Runner`): one task per node, holding that node's polar and ref, once.
  It publishes them, and they are written into its record. A Δφ or Δθ edit goes to the node it names.
- **The pair**: its now vector is its counts, drawn solid from a. Its next vector is the now plus its
  step's delta, drawn dotted from a. A press changes only the delta. `Pairs.Runner`, the pair's task, is
  still in the code, but nothing sends to it now, so none is started.

**Play and reset.** Play visits each step, first to last, and makes each next the now. Reset visits
each step, last to first, and takes its delta off as many times as it was played. The top step's
record holds that one count. Both go one pair at a time: a→b turns, b goes to its tip from where a is
by then, and then the next pair goes. The screen is drawn once, at the end.

**A task starts the first time it is used.** Opening a scene starts none, however many nodes and links
it has: they are drawn from their records. The first message to a node starts its task from its
record. A ref and a pair's counts each keep the s they were made in, so changing the scene's s changes no
node and no link.

**The last pair into a node places it.** Several pairs may end at one node, and it can go to only one
tip: the one of the last pair in step order. A pair's arrow is always its own vector: from a as a is
now, along the pair's counts turned by a's ref. So if a later pair moves a or b, it need not touch b.

**Adding a link between two nodes moves neither.** A link's φ, θ, r say where play puts b,
not where b is, so a new a→b is never checked against b's place, aimed at it or fitted to it.
b moves when a→b is first played.

**The scene is one mapped file of records** (`Records`; `nodes.records` in the scene's folder). Every
step, turn, link and node is a record, and a pointer is another record's position in the file.
Changing a record is the save, and opening the file is the load. The main actor owns the file; the
node and pair tasks only publish. Every list is a `Line`: joining or leaving one touches the record,
its neighbours and the list's owner, however large the scene is. A scene saved as folders is
converted once, when it is first opened, and its folders are then removed.

**A step is a node in a list, and it keeps its number.** It points to its parent, the step before
it, the step after it and its inner steps. A new step takes the next number its parent has not
used, so moving or deleting a step changes no other step's number.

**A step turns the links it refers to, and each link points back to its steps.** A turn is a record
in its step's `turns` and in its link's `uses`, so linking and unlinking go straight to them. Links form a linked list: each link's `followers` are the links after it. Linking or unlinking moves no other link to another
step: the links after an unlinked one start their own chain where they are. A step that unlinking
leaves with no links is deleted, unless it is the only one.

## Drift rule

Traversal-timing or firing-rule logic outside the node tasks is drift: move it back into the
tasks. Likewise any domain state (node, edge, bead, geometry) authored by the view, or any
position or timing the view computes, is drift. The tasks own the model and publish it; the
view reads `Block.Latest` and draws.

## Node positions & movement locks (the polar model)

Node geometry is **pure polar**. The scene sphere's centre is the only cartesian value that is
**persisted and authoritative**: the world anchor.

A node is a **point** and an edge is the **vector that closes the triangle**:

```
A = scene centre -> node        D = node -> neighbour        B = scene centre -> neighbour
A + D = B
```

**`D` starts AT THE NODE.** Because the vector starts there, its `phi` IS the angle from that
node's own +y pole to its neighbour, so an out-angle constraint is read off the number it is
applied to. `D` is **not** `B − A` component-wise: a difference of two coordinates that both
start at the scene centre is a different quantity.

A move is the same triangle: a node's move takes `Δ` off every side it touches, and the node at
the other end is TOLD `Δ` and takes it onto its own side (`NodeRun.GeomTask.drag`,
`neighborMoved`). Neither reads the other's position.

See [docs/model/polar-model.md](docs/model/polar-model.md) for the full statement.

## Tori (node rings and beads): one canonical surface, one matrix each

A torus is drawn from **one canonical surface, evaluated once** for each tube ratio
(`canonicalTorusSurfacePoints`, `swift/BeadNetworkKit/Sources/BeadNetworkKit/Ring/RingSurface.swift`), plus **one instance matrix per
torus** (`ringInstanceMatrix`). Every torus of a given tube ratio is the SAME SHAPE; only centre,
radius and axis vary, so a surface per instance would destroy instancing
(`swift/BeadNetworkKit/Sources/BeadNetworkKit/Ring/check-swift-no-entity-per-instance.sh`).

The surface is the unit torus at `rho = 1`, tube `a` = the kind's tube ratio, on the
`theta == 0` disk:

```
w   = rho + a*cos(v)
R   = sqrt(rho^2 + a^2 + 2*rho*a*cos(v))            # v only
psi = atan2(a*sin(v), w)                            # v only
phi   = atan2( sqrt(cos(psi)^2*sin(u)^2 + sin(psi)^2), cos(psi)*cos(u) )
theta = atan2( sin(psi), cos(psi)*sin(u) )
```

`u` sweeps the ring, `v` the tube, both as `index * step`, and never re-derived from a
position, because `cart2polar` returns `phi` in `[0, pi]` and would fold the ring's second half.

**Why the instance basis has no convention.** The matrix rotates `+Z` onto the torus's axis
through an arbitrary but consistent orthonormal frame. Any frame with `bz == axis` is correct,
because the canonical torus is fully revolved about that axis. Do not add an "up" convention
to constrain it; there is nothing for one to fix.

## Assertions

A `preconditionFailure` in the network is an **assertion**, not error handling. It fires only
through a code bug, never through ordinary traffic, malformed input or load. Input the network
cannot trust is refused at load with a `LoadError`. By the time a value reaches a task's own
state, a violated bound means the code is wrong, and the fix is to the code, not the bound.

**Fail rather than drop, grow or block.** An inbox is bounded, and a dropped yield is a
`preconditionFailure` (`NodeRun.send`). Dropping hides the broken drain the bound exists to
catch, growing defers the same crash to a worse place, and blocking couples one task's pacing
to another's, which is the coupling the model exists to avoid.

**The message is the whole value.** It is read once, by whoever is debugging. It must:

1. **Open with a site tag**, then a colon, so it greps back to its source:
   `NodeRun.GeomTask.write: `, `BeadAnimation.Animation: `.
2. **Name the invariant and the actual values**, not a category.
3. **Name the mechanism that should have prevented it**, which turns a crash into a
   diagnosis.

Guard: `check-swift-panic-site.sh` (the site tag). It enforces the shape, not the content.

## Allowed vocabulary

- bead, in-flight, held (node-local) state, bead line
- inbox, node input, node output (one edge per input, no fan-in)
- slot, slot length (`slotR`), pulses per slot, step count
- tick, the display's pulse (`clock.Pulse`), speed, human tick (`humanTick`)
- task: kind task, animation task, geometry task
- publish, published value (`Block.Value`, `Block.Latest`)
- node receives, node holds, node fires, the node advances its beads, delivers, and publishes
  their positions
