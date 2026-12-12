# How it works

The properties in [summary_ideas.md](summary_ideas.md), described by mechanism.

## The parts

The software is a 3D simulation system. It is a network of nodes joined by links. Each
link is held by the node it goes into, and a node holds one link in. A link holds only
its Δ sum: whole ticks for φ, θ and r, counted at S ticks per step. There is no start
under it; the Δ sum is the whole link.

- **To read it:** `swift/BeadNetworkKit/Sources/BeadNetworkKit/Node/Link/Link.swift`, type `Link`: `from`, `to`, `delta`
  (a `Sum`: `phi`, `theta`, `r`, `s`). `swift/BeadNetworkKit/Sources/BeadNetworkKit/Node/Links/Peer.swift`, `Peer`: the one
  link in.

## Steps

Angles are counted in steps: a whole turn is 12 steps, and a node's s splits each step
into s ticks. Integers are the main control numbers, so a rotation is a count of steps
rather than an arbitrary decimal value.

What a step does to each link is held by the UI, not by the link. Each leaf step holds,
for each link, an amount: a whole-number Δ and the increment one press adds to it. A
parent step holds no amounts; it is the sum of the steps under it. To show a step, the UI
sums the amounts of every step up to it, and sends each link's node only the difference
from what it sent before. The node adds that to its link's Δ sum and nothing else. A play
is the UI sending a step's amount a press at a time.

- **To read it:**
  - `swift/BeadNetworkKit/Sources/BeadNetworkKit/Chrome/Pills/Builder/AmountEdits.swift`, `Amount.step`: a press adds
    sign × increment to one whole-number Δ, and nothing else.
  - `swift/BeadNetworkKit/Sources/BeadNetworkKit/Chrome/Pills/Builder/StepAmounts.swift`: the difference sent
    to each link's node.
  - `swift/BeadNetworkKit/Sources/BeadNetworkKit/Node/Links/Peer+Edits.swift`, `amount`: the node adds it to its link.
  - `swift/BeadNetworkKit/Sources/BeadNetworkKit/Node/Link/Link.swift`, `Sum.add`: an amount in steps becomes S ticks per step.

## Two angles

A link's direction is its Δφ and Δθ sums, each wrapped on its own, turned into x, y, z
once, from the totals, and then turned by the reference of the node the link comes from.
No step is applied on top of another step, so the order the steps were made in never
reaches the result.

- **To read it:** `Link.swift`, `dir`: one sum per angle; `Frame.swift`, `vec`: x,
  y, z made once, from those two sums; `Turn.swift`, `linkVec`: turned by the sender's
  reference.

## Moving nodes

Each node keeps a global place, which is polar too (r, φ, θ around the scene's centre),
held as floats and saved to a file. A local-to-global adaptor turns places and links into
x, y, z. A node goes to its sender's place plus its link when its link changes and when a
round starts. When its sender moves, the node notes the sender's new place and does not
move until one of those two happens. Places are never turned back into links; the Δ sum
is the only thing a link stores.

- **To read it:** this section was written against the Go editor, where each node moved
  itself. In Swift the places are kept by one task, `Pairs.Runner`
  (`swift/BeadNetworkKit/Sources/BeadNetworkKit/Node/Pairs/Pairs.swift`, `take` and `move`), which
  each node tells of its changes.

## The network

Each node runs as its own task, with its own inbox.

1. A round starts when the UI sends it to every node, right after it sends the amounts.
2. Each node moves to the end of its link, if it is not there. A node with no link in counts as
   placed at once; a node with one counts as placed when it hears its sender's place for
   that round.
3. Each placed node sends its place on to the nodes its links go to, and shows the round
   only once it has heard that round from all its neighbours.

Each change is checked where it is made:

- A length below zero is refused, by the UI, before any amount is sent.
- A node holds one link in. Connecting another node to it replaces that link, and a saved
  scene that stores two links into one node stops the load with a panic naming both.
- Nothing ties the angles of different links together. Each link turns by its own amount.

- **To read it:**
  - The round was the Go editor's. In Swift, `Pairs.Runner`
    (`swift/BeadNetworkKit/Sources/BeadNetworkKit/Node/Pairs/Run.swift`) takes each node's change
    and places the nodes it moves.
  - `swift/BeadNetworkKit/Sources/BeadNetworkKit/Chrome/Pills/Builder/AmountEdits.swift`: a length below
    zero is refused.
  - `Peer+Edits.swift`, `connect`: one link in.

## Time

Every node counts ticks from one shared clock, each with its own copy. The tick length is
set from the UI, and a step is shown a couple of ticks after it is sent.

- **To read it:** `swift/BeadNetworkKit/Sources/BeadNetworkKit/Clock/Pulse.swift`, `humanTick`: every node counts ticks
  from one shared start.

## Top steps

Each top step is its own folder of nodes and links, one value per file, and holds its inner
steps under its own `steps/`.

- **To read it:** `swift/BeadNetworkKit/Sources/BeadNetworkKit/Scene/Scenes/TopSteps.swift`, `topStepDir`: one folder per
  top step.

## The screen

The simulation writes each place, each link and everything drawn to files, one writer per
file. The screen reads those files and draws them; it works out no positions of its own.
A UI sits on top of this for setting the angles and the many other settings that control
the 3D rotations.

- **To read it:** `swift/BeadNetworkKit/Sources/BeadNetworkKit/Node/Links/Store/NodeFile.swift`,
  `writeNode`: each node's links in one file,
  written by the node that owns it.

## The rules, to check without the screen

These rules are enough to recompute every position from the saved values, with no code
from this repo. `swift run ReadScene -json <scene dir>` prints most of them: the
frame (ρ, constant-r, max-index-φ, max-index-θ), each node's s and place, and each link's
Δ, in steps, with its S. A node's reference is in its own ref file.

The rules are what the editor's Swift does: the link in `swift/BeadNetworkKit/Sources/BeadNetworkKit/Node/Link/`, the node in
`swift/BeadNetworkKit/Sources/BeadNetworkKit/Node/Links/`, and the step amounts in `swift/BeadNetworkKit/Sources/BeadNetworkKit/Chrome/Pills/Builder/`.

For a link, S is its ticks per step, and one turn is T = 12·S ticks.

1. **Where a link points.** φ, θ and r are the link's Δ sums. φ and θ are each wrapped
   into 0 ≤ angle < T; r is not wrapped.
2. **A step.** The UI adds the increment, plus or minus, to one amount (φ, θ or r), or
   with the "both" button to all three, and sends the node the change; the node adds it,
   times S, to its link's Δ sum and changes nothing else. A step that would take r below 0
   is refused.
3. **A link's vector.** With a(t) = t · 2π / T and length r/S · ρ:
   x = length·sin a(φ)·cos a(θ), y = length·cos a(φ), z = length·sin a(φ)·sin a(θ).
   One case differs: when φ is past half a turn (φ > T/2) and φ = θ, z is negated. There
   both angles count as negative, and without the flip sin φ · sin θ would be a square
   that never lets the link reach the negative-z side.
   The vector is then turned by the sender's reference (Δφ, Δθ, in steps of 12 a turn):
   first about y by Δθ, then about z by Δφ.
4. **A node's position.** The same formula with r · constant-r for the length,
   φ · 2π / max-index-φ and θ · 2π / max-index-θ for the angles, no z flip and no turn.
5. **A link closes after each round.** A node sits at position(sender) + vector(link), to
   floating-point rounding, once it has moved for its link's change or for a round. Between
   those, a sender's move leaves the link open.
6. **What a step changes.** Only the links whose amounts changed get a new Δ. Their nodes
   move to position(sender) + vector(link) with the new Δ, and the round that follows
   moves each node whose sender's place it has heard to the end of its own link.
7. **The order of steps does not change Δ.** Steps add whole-number amounts to Δ, and
   addition does not depend on order, so any order of the same presses leaves every link
   with the same Δ.
