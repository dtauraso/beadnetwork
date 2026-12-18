---
paths:
  - "swift/BeadNetworkKit/Sources/BeadNetworkKit/NodeKinds/**"
---

# Node kind registration — detail

The landing rule is in CLAUDE.md. This file carries the detail behind it.

**The registry is `NodeKind`** (`swift/BeadNetworkKit/Sources/BeadNetworkKit/NodeKinds/NodeKind.swift`): one case per kind, whose raw value is
the kind's name as the scene's `base/type` file spells it, and two switches, `ports` and `build`.
A missing arm is a compile error.

**A kind is a struct conforming to `Kind`**, in its own directory: one `mutating func step` that
runs once per new tick, with the node's `BeadAnimation.Ports` to take values from (`recv`),
place beads on (`place`), read an out-edge's step count from (`steps`), and show its held values
through (`show`). It owns its state, and nothing else touches it.

**A kind's ports are its static `ports` list**, the one declaration of them. Each has a name
and a direction: `in`, `out`, or `broadcast` (an out that fans to every downstream
edge, whose handles are the port name plus a number). The loader
checks every edge against them (`checkEdges`): an edge from a port the kind does not list as an
out, or into one it does not list as an in, is a `LoadError`.

**Do not derive ports from field types.** A generator once took any field of a port type as a
port, and a helper struct that merely held one grew a phantom port on every kind it served. The
`ports` list is the one declaration.

The φ, θ node type (`PhiTheta` in a scene file) is not a `Kind`: it has no beads, no pulse and
no task of its own. Its tasks are its pairs (`Pairs.Runner`), loaded by `Startup.load`.
