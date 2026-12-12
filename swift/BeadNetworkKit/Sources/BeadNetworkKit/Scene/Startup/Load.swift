import Foundation

public enum Startup {
    public struct LoadError: Error, CustomStringConvertible {
        public let description: String
    }

    public struct Scene: Sendable {
        public let path: URL
        public let nodesRoot: URL
        public let seed: Links.Seed
        public let ids: [String]
        public let mesh: Links.Mesh
        public let pairs: Pairs.Handle
        public let drawn: AsyncStream<Pairs.Drawn>
        public let tasks: [Task<Void, Never>]
    }

    public static func fitTopStepsS(_ scene: URL) throws {
        for root in Scenes.stepRoots(scene) {
            do {
                try fitS(root)
            } catch {
                throw LoadError(description: "Startup.FitTopStepsS: \(root.path): \(error)")
            }
        }
    }

    static func fitS(_ root: URL) throws {
        let sPath = Scenes.sFilePath(root)
        let was = Scalar.load(sPath, 1, 1)
        let nodesDir = Files.nodesDir(root)
        let ids = (try? FileManager.default.contentsOfDirectory(at: nodesDir, includingPropertiesForKeys: [.isDirectoryKey]))?
            .filter { (try? $0.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true }
            .map(\.lastPathComponent) ?? []
        let want = max(was, dropNodeS(root, ids))
        if want != was {
            try Scalar.write(sPath, Int32(want))
        }
    }

    static func dropNodeS(_ root: URL, _ ids: [String]) -> Int {
        var top = 1
        for id in ids {
            let (drag, base) = Files.placeDirs(Files.nodeDir(root, id))
            for path in [drag.appending(path: Files.fileS), base.appending(path: Files.fileS)] {
                if let s = Files.read(path, as: Int.self) {
                    top = max(top, Link.shownS(s))
                    try? FileManager.default.removeItem(at: path)
                }
            }
        }
        return top
    }

    public static func load(_ scene: URL) throws -> Scene {
        try Scenes.oldSequences(scene)
        try fitTopStepsS(scene)
        let spec = try Topology.loadTree(scene)
        for n in spec.nodes where n.type != "PhiTheta" {
            throw LoadError(description: "scene names node type \"\(n.type)\" (node \"\(n.id)\"), and a φ, θ scene holds only PhiTheta nodes — the other kinds load in a network scene, through loadNetwork")
        }
        let s = Scalar.load(Scenes.openSFilePath(scene), 1, 1)
        let tickMs = Scalar.load(Scenes.tickMsFilePath(scene), clock.msPerTick, 1)
        let seed = try Topology.linkSeed(spec, s: s, tickMs: tickMs)
        let nodesRoot = Scenes.nodesRoot(scene)
        var mesh = Links.Mesh()
        let inboxes = spec.nodes.map { mesh.claim($0.id) }
        let made = Pairs.Runner.make(seed: seed, stepRoot: nodesRoot, sceneCenter: loadSceneSphere(scene)?.center ?? .zero, mesh: mesh)
        var nodes: [PhiTheta.Node] = []
        for (n, inbox) in zip(spec.nodes, inboxes) {
            do {
                nodes.append(try PhiTheta.Node(id: n.id, seed: seed, inbox: inbox, mesh: mesh, toPairs: made.toPairs, persistRoot: nodesRoot))
            } catch {
                throw LoadError(description: "wiring: build node \"\(n.id)\": \(error)")
            }
        }
        let tasks = [Task { await made.runner.run() }] + nodes.map { nd in Task { await nd.run() } }
        return Scene(path: scene, nodesRoot: nodesRoot, seed: seed, ids: spec.nodes.map(\.id), mesh: mesh, pairs: made.handle, drawn: made.drawn, tasks: tasks)
    }
}
