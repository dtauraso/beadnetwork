import Foundation

public enum Startup {
    public typealias Reload = @MainActor (_ change: @escaping @MainActor () throws -> Void) -> Void

    public struct LoadError: Error, CustomStringConvertible {
        public let description: String
    }

    public struct Scene: Sendable {
        public let path: URL
        let steps: Package.Doc
        public let top: Int
        public let seed: Links.Seed
        public let ids: [String]
        public let sceneCenter: Link.Vec3
        public let places: [String: Places.Handle]
        let links: [Held]
        let running: Running

        public func stop() async { await running.stop() }
    }

    struct Held: Sendable {
        let link: Link.Link
        let at: [Int]
    }

    @MainActor
    final class Running {
        var places: [(Places.Handle, Task<Void, Never>)] = []
        var pairs: [(Pairs.Handle, Task<Void, Never>)] = []

        func stop() async {
            for (h, _) in pairs {
                h.stop()
            }
            for (_, t) in pairs {
                await t.value
            }
            for (h, _) in places {
                h.stop()
            }
            for (_, t) in places {
                await t.value
            }
        }
    }

    @MainActor
    public static func load(_ path: URL, _ doc: Package.Doc, top: Int) throws -> Scene {
        let spec = try Topology.spec(doc, top: top)
        for n in spec.nodes where n.type != "PhiTheta" {
            throw LoadError(description: "scene names node type \"\(n.type)\" (node \"\(n.id)\"), and a φ, θ scene holds only PhiTheta nodes — the other kinds load in a network scene, through loadNetwork")
        }
        let s = max(1, doc.step([top])?.file.s ?? 1)
        let seed = try Topology.linkSeed(spec, s: s, tickMs: tickMs(doc.scene))
        for n in spec.nodes where seed.polars[n.id] == nil {
            throw LoadError(description: "node \"\(n.id)\" has no `at` polar in its node.json — a φ, θ node is placed on the scene sphere by its own polar, and has nowhere to stand without one")
        }
        let shownS = Link.shownS(seed.s), base = top == 0 ? [] : [top], dir = Package.dir(path, base)
        let running = Running()
        for n in spec.nodes {
            var ref = seed.refs[n.id] ?? Links.Ref()
            ref.rescale(shownS)
            let place = Places.Place(id: n.id, polar: seed.polars[n.id]!, ref: ref)
            running.places.append(Places.start(place, frame: seed.frame, file: doc.nodes(top)[n.id]!.file, at: Package.nodeFile(dir, n.id)))
        }
        var links: [Held] = []
        for p in doc.world(base) {
            for (to, n) in doc.nodes(at: p) {
                for (from, f) in n.links {
                    links.append(Held(link: Link.normalized(Link.Link(from: from, to: to, file: f), shownS), at: p))
                }
            }
        }
        let steps = Package.Doc(scene: doc.scene, steps: doc.steps.mapValues(\.bare))
        return Scene(path: path, steps: steps, top: top, seed: seed, ids: spec.nodes.map(\.id), sceneCenter: sphere(doc.scene)?.center ?? .zero,
                     places: Dictionary(uniqueKeysWithValues: running.places.map { ($0.0.id, $0.0) }), links: links, running: running)
    }
}

extension Package.Step {
    var bare: Package.Step { Package.Step(file: file, amounts: amounts, steps: steps.mapValues(\.bare)) }
}
