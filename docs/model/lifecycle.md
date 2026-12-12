# Model — bead and node lifecycle

[← MODEL.md](../../MODEL.md)

## Bead lifecycle

A bead crosses in one direction, and one task owns it the whole way:

1. The source node's kind decides a value and places it on an out-port (`Ports.place`). That
   sends `.place` to the node's own animation task, which puts the bead on the line with the
   placement it currently holds for that edge. The hand-off does not wait for the destination.
2. While in flight, that same animation task advances the bead one slot per slot period of
   pulse (`BeadLine.step`). A bead keeps the placement it was given, so a node moving
   mid-flight does not touch it.
3. When the bead reaches its last slot, that same step sends the value to the destination's
   kind task as `.bead`. Arrival IS the last slot; no clock is compared against a deadline.
4. The destination node takes it and holds it in node-local state.

What the VIEW is told is the bead's position, `slot × slotR` along the segment, published as
`.beads`. The view draws what arrives and interpolates nothing. The source node times its own
delivery; the view is never asked when a bead arrived.

## Node lifecycle

- A destination node takes values on its inputs and holds them in node-local state.
- When the node's firing rule is satisfied, it fires.
- **One edge per input.** An input is a role named in the kind's SPEC.md `## Ports` table, and
  it is fed by EXACTLY ONE edge. Fan-in is not part of the model. A node that needs several
  sources declares distinct inputs (e.g. a gate's separate left and right inputs). Several
  beads may still be in flight toward one input at once, each with its own placement. The
  loader refuses a fan-in topology (`checkEdges`).

## Sending

A node emits a bead whenever its own rule says to. It does not check anything downstream and
does not wait on the destination: there is no busy state, no acknowledgment, no back-pressure.
An inbox is NOT a blocking handshake. `NodeRun.send` yields and returns, and a full inbox is a
`preconditionFailure`, never a wait. Coordination between nodes is the topology and each node's
local rule, not a delivery guarantee between the two.

A node's port may carry a send rule (`consumeGated` or `fireAndForget`). The loader validates
the name; the rules themselves are not built.

Nodes time their processing in **ticks**: a firing rule may span a tick-count window (e.g. a
gate's inhibit window is K ticks), compared against the `tick` of the pulse the kind is
stepped on.
