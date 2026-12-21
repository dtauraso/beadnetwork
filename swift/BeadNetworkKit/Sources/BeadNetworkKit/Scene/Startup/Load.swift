import Foundation

public enum Startup {
    public struct LoadError: Error, CustomStringConvertible {
        public let description: String
    }

    public struct Scene: Sendable {
        public let path: URL
        public let live: Package.Live
        public let top: Int
        public let seed: Links.Seed
        public let ids: [String]
        public let edits: Package.Edits
        public let sceneCenter: Link.Vec3
        public let places: [String: Places.Handle]
        public let pairs: [Pairs.Handle]
        public let running: Running

        @MainActor
        public var tasks: [Task<Void, Never>] { running.tasks }
    }

    @MainActor
    public final class Running {
        public var tasks: [Task<Void, Never>] = []
    }

    @MainActor
    public static func load(_ live: Package.Live, top: Int) throws -> Scene {
        let doc = live.doc
        let spec = try Topology.spec(doc, top: top)
        for n in spec.nodes where n.type != "PhiTheta" {
            throw LoadError(description: "scene names node type \"\(n.type)\" (node \"\(n.id)\"), and a φ, θ scene holds only PhiTheta nodes — the other kinds load in a network scene, through loadNetwork")
        }
        let s = max(1, doc.step([top])?.file.s ?? 1)
        let seed = try Topology.linkSeed(spec, s: s, tickMs: tickMs(doc.scene))
        for n in spec.nodes where seed.polars[n.id] == nil {
            throw LoadError(description: "node \"\(n.id)\" has no `at` polar in its node.json — a φ, θ node is placed on the scene sphere by its own polar, and has nowhere to stand without one")
        }
        let ids = spec.nodes.map(\.id)
        let edits = live.begin(top: top)
        let center = sphere(doc.scene)?.center ?? .zero
        let shownS = Link.shownS(seed.s)
        let running = Running()
        var places: [String: Places.Handle] = [:]
        for id in ids {
            var ref = seed.refs[id] ?? Links.Ref()
            ref.rescale(shownS)
            let (h, t) = Places.start(Places.Place(id: id, polar: seed.polars[id]!, ref: ref), frame: seed.frame)
            places[id] = h
            running.tasks.append(t)
        }
        var pairs: [Pairs.Handle] = []
        for l in seed.links {
            guard let a = places[l.from], let b = places[l.to] else {
                continue
            }
            let (h, t) = Pairs.start(Pairs.Pair(frame: seed.frame, link: Link.normalized(l, shownS), a: a, b: b), edits: edits)
            pairs.append(h)
            running.tasks.append(t)
        }
        return Scene(path: live.url, live: live, top: top, seed: seed, ids: ids, edits: edits, sceneCenter: center, places: places, pairs: pairs, running: running)
    }
}
