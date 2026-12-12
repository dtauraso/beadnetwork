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
        public let mesh: Links.Mesh
        public let pairs: Pairs.Handle
        public let drawn: AsyncStream<Pairs.Drawn>
        public let tasks: [Task<Void, Never>]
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
        let edits = live.begin(top: top)
        var mesh = Links.Mesh()
        let inboxes = spec.nodes.map { mesh.claim($0.id) }
        let made = Pairs.Runner.make(seed: seed, edits: edits, sceneCenter: sphere(doc.scene)?.center ?? .zero, mesh: mesh)
        var nodes: [PhiTheta.Node] = []
        for (n, inbox) in zip(spec.nodes, inboxes) {
            do {
                nodes.append(try PhiTheta.Node(id: n.id, seed: seed, inbox: inbox, mesh: mesh, toPairs: made.toPairs, edits: edits))
            } catch {
                throw LoadError(description: "wiring: build node \"\(n.id)\": \(error)")
            }
        }
        let tasks = [Task { await made.runner.run() }] + nodes.map { nd in Task { await nd.run() } }
        return Scene(path: live.url, live: live, top: top, seed: seed, ids: spec.nodes.map(\.id), mesh: mesh, pairs: made.handle, drawn: made.drawn, tasks: tasks)
    }
}
