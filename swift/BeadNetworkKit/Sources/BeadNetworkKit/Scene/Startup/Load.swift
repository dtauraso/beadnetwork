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
        public let net: Pairs.Net

        @MainActor
        public var tasks: [Task<Void, Never>] { net.tasks }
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
        var into: [String: String] = [:]
        for l in seed.links {
            if let was = into[l.to] {
                throw LoadError(description: "scene step \(top) has both \(was)→\(l.to) and \(l.name): a node takes one pair in, so the step lists one pair too many into \(l.to)")
            }
            into[l.to] = l.from
        }
        for n in spec.nodes where seed.places[n.id] == nil {
            throw LoadError(description: "node \"\(n.id)\" has no `at` place in its node.json — a φ, θ node is placed on the scene sphere by its own place, and has nowhere to stand without one")
        }
        let ids = spec.nodes.map(\.id)
        let net = Pairs.Net(seed: seed, ids: ids, edits: live.begin(top: top), sceneCenter: sphere(doc.scene)?.center ?? .zero)
        return Scene(path: live.url, live: live, top: top, seed: seed, ids: ids, net: net)
    }
}
