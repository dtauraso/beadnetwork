# Model — entities

[← MODEL.md](../../MODEL.md)

## What things are

- **Bead.** A value in transit from a source node to a destination node, holding the slot it
  stands on. Its position is `slot × slotR` along the segment it was placed on, and reaching
  the last slot IS arrival. A bead is data (`Inflight`,
  `swift/BeadNetworkKit/Sources/BeadNetworkKit/Node/BeadAnimation/BeadLine.swift`) carried by the
  task that owns it, never a task itself.

  A bead carries its OWN geometry: the `Placement` (segment, step count, slot length) it was
  placed with, kept to the end. Several beads may be in flight along one line at once, each
  with its own, so the source node moving mid-flight changes nothing about any of them.

- **Bead behaviour is node behaviour.** The SOURCE node's animation task
  (`BeadAnimation.Animation`) owns the whole of it: it accepts the value, holds it at a slot,
  advances that slot on its own pulse, computes the position, decides arrival when the slot
  reaches the step count, and hands the value on. One task owns that state from placement to
  delivery, which is why none of it is guarded by a lock: ownership replaces locking. Do not
  add one "for safety". If two tasks ever need to touch this state, the ownership model broke,
  and a lock hides that rather than fixing it.

- **Bead line (`BeadLine`).** The line beads travel along: the edge between two nodes, plus the
  beads currently on it. It holds state, not behaviour. The source node's animation task steps
  it, and it has no task, no clock and no send policy of its own. Its step count comes from
  `EdgeGeom.stepCount`, which the geometry task works out from the live distance.

- **Node task.** One of THREE serving the same node id, not "the" task for that node: a node id
  is a referent, and each task owns one job (the kind's logic, the beads, the geometry) and
  its own state. They are peers sharing nothing but the id. The kind task receives values on
  its inputs, holds them in node-local state until its firing rule is satisfied, then fires.

- **Node input.** A ROLE, not a place: declared by the node kind in its SPEC.md `## Ports`
  table and in the kind's own `ports` list, checked at load, never drawn and never hit. **One
  input is fed by exactly one edge**; a node that needs several sources declares several
  inputs. Inputs carry no geometry of their own: an edge attaches at its two nodes' surfaces.

  The inbox between two nodes is the task boundary, and nothing more. It is the real
  connection and is never drawn; what is drawn is the beads.

- **The display's pulse (`clock.Pulse`).** There is one clock: the display link
  (`clock.Source`, a `CADisplayLink` on the main actor). Each frame it makes one pulse and
  yields it to every task that paces on it. A pulse carries the frame number, the elapsed
  `ms`, and `scaledMs`, which advances by elapsed time × speed. Its `tick` is
  `scaledMs / msPerTick` (`msPerTick` = 16, so ≈62.5 ticks a second at speed 1). Speed 0 stops
  `scaledMs`, so ticks and slots stop, but pulses still come, at 4–15 fps while nothing is being
  dragged. All timing is counted in ticks or slots, never in wall time, and no task sleeps
  (`swift/BeadNetworkKit/Sources/BeadNetworkKit/Clock/check-swift-no-time-wait.sh`).

  **Exception: the φ, θ nodes (`PhiTheta.Node`).** They do not take the pulse at all. A node
  blocks on its own inbox and applies, persists and publishes a change when a message arrives,
  so with nothing happening it never wakes. Its Δt (`tickMs`, from the scene's own file) is the
  human tick: the builder's play counts whole Δt periods of `ms` with `humanTick`, which speed
  does not change.

## Position is arithmetic, and no position waits on the pulse

A bead's position is its slot, and a node's position is its index. A drag is applied when its
message arrives, not on the next tick: `msPerTick` exists so a person can watch a bead cross,
and geometry must never run on it. One propagation hop per tick would make even a straight
drag visibly slow.
