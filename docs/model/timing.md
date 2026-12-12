# Model — geometry, time, and the driver

[← MODEL.md](../../MODEL.md)

## Geometry and time

- Geometry sets traversal in SLOTS, not in ticks: a bead crosses `steps` of them, where
  `steps` is `EdgeGeom.stepCount`, computed by the SOURCE node from its own live distance to
  the target. It is one integer, not an arc length divided by a speed. Geometry has no other
  effect on timing.
- A slot is one radial step (`slotR`), the distance a bead covers in one slot period.
- A bead's position is its slot: `slot × slotR` along the segment, arithmetic, with no fraction
  of elapsed time in it, so nothing drifts and a skipped frame costs nothing. Reaching the last
  slot IS arrival.
- A bead in flight does not hear about a drag. It keeps the placement it was given to the end,
  so a node that moves afterwards changes nothing about it. Only beads placed after the move
  use the new geometry. There is no in-flight revision and no fractional progress to preserve.
- The animation task publishes the absolute bead position, and the view draws it
  (`swift/BeadNetworkKit/Sources/BeadNetworkKit/Node/BeadAnimation/BeadView.swift`). The view does
  not interpolate and does not own positions.
- Durations are counted in slots at `pulsesPerSlot` ticks each, scaled by the scene's clock
  divisor. The animation task steps once per slot, and the timed kinds (Time, TimeStart, input's
  cadence) multiply their own step count by the same number, so a window and the traversal it
  waits for move together by construction.

## Driver

**Self-scheduling node tasks.** A node is three tasks, each paced by a different thing:

- the **kind** task, `NodeRun.KindTask`: steps the kind once per new tick; it decides values
- the **animation** task, `BeadAnimation.Animation`: advances every bead the node owns by one
  slot per slot period, and publishes them
- the **geometry** task, `NodeRun.GeomTask`: runs when a message arrives

A `BeadLine` is state the animation task owns, not a fourth task.

There is no central walker and no play/pause gate. Speed is how fast `scaledMs` advances:
at speed 0 it stops, so the pulse still arrives and nothing steps. A speed change takes
hold on the next frame.

Every task gets the same pulse from the display link, but there is no lockstep round: each
task decides for itself what that pulse means (a new tick, a new slot, or nothing), and the
network does not count rounds. Coordination between nodes happens through the values they
emit and the topology, not through round alignment or a delivery handshake.
