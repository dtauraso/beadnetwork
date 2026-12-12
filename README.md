# beadnetwork

## The vision

An animated network in three dimensions, modeling `1 * 2 = 2 * 1`.

Arithmetic is normally written on a line and evaluated a step at a time, or drawn as a flat diagram that holds still. Here each side of the equation is a network in 3D space, where multiplication is expressed through geometry and timing rather than as a step to execute. Running the network plays out the arithmetic. Equality is a structure too. Its own nodes connect both sides into one network.

## What this is

One Swift 6 iPad app, holding two things:

1. **A concurrent dataflow runtime.** Behaviour emerges from how nodes are wired together, not from procedural code. Each node is a few Swift tasks talking through `AsyncStream` inboxes, in place of conventional control flow. [MODEL.md](MODEL.md) pins the model.

2. **A visual editor** (SwiftUI and RealityKit). The scene on disk is the spec for the topology: a tree of folders and one-value files, read at load. A node kind's behaviour is Swift code beside its own SPEC.md.

## Running it

[SETUP.md](SETUP.md) sets up a new Mac, and [EDITOR.md](EDITOR.md) builds and runs the app.

```sh
cd swift/BeadNetworkKit && swift build          # the package
swift run ReadScene ../../topology              # print a scene
```

## Layout

```
swift/
  BeadNetworkKit/   the Swift package: the library and the ReadScene command
    Sources/BeadNetworkKit/
      Node/           a node's tasks, its beads, edges, interior, files
      NodeKinds/      the node kinds, each with its SPEC.md
      Scene/          loading a scene, the view, camera, gestures, the scene list
      Chrome/         the UI that is not the diagram
      Clock/  Ring/  Vectors/  Trace/
  BeadNetwork/      the iPad app (BeadNetwork.xcodeproj)
  checks/           the Swift strictness guard

topology*/          the seed scenes
scripts/            what serves the repo rather than one concern
docs/  memory/
```

## License

See [LICENSE](LICENSE).
