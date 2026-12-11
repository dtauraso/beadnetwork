import Foundation

extension Startup {
    public struct Network: Sendable {
        public let path: URL
        public let ids: [String]
        public let published: Block.Inbox
        public let kindInboxes: [AsyncStream<NodeRun.KindMsg>.Continuation]
        public let animInboxes: [AsyncStream<NodeRun.AnimMsg>.Continuation]
        public let geomInboxes: [String: AsyncStream<NodeRun.GeomMsg>.Continuation]
        public let tasks: [Task<Void, Never>]
        public let edgeEnds: [EdgeEnds]
    }

    public struct EdgeEnds: Sendable, Hashable {
        public let src: String
        public let dst: String
    }

    public static func isNetwork(_ scene: URL) -> Bool {
        let nodesDir = Files.nodesDir(Scenes.nodesRoot(scene))
        let ids = (try? FileManager.default.contentsOfDirectory(atPath: nodesDir.path)) ?? []
        return ids.contains { id in
            let t = Files.read(nodesDir.appending(path: "\(id)/base/\(Files.fileType)"), as: String.self)
            return t != nil && t != "PhiTheta"
        }
    }

    static func checkEdges(_ nodes: [Topology.KindNode], _ kinds: [String: NodeKind]) throws {
        var fed: [String: String] = [:]
        for n in nodes {
            for (port, rule) in n.data.sendRules.sorted(by: { $0.key < $1.key }) where !["", "consumeGated", "fireAndForget"].contains(rule) {
                throw LoadError(description: "node \(n.id) port \(port): invalid sendRule \"\(rule)\": must be one of \"consumeGated\", \"fireAndForget\"")
            }
            for e in n.edges {
                guard let src = kinds[n.id], src.outPort(e.handle) != nil else {
                    throw LoadError(description: "edge \(e.label): node \(n.id) (\(n.type)) has no out port \"\(e.handle)\" in its kind's ## Ports table")
                }
                guard let dst = kinds[e.target] else {
                    throw LoadError(description: "edge \(e.label): node \(n.id) aims at node \"\(e.target)\", which the scene does not hold")
                }
                guard dst.hasIn(e.targetPort) else {
                    throw LoadError(description: "edge \(e.label): node \(e.target) (\(dst.rawValue)) has no in port \"\(e.targetPort)\" in its kind's ## Ports table")
                }
                let key = "\(e.target).\(e.targetPort)"
                if let other = fed[key] {
                    throw LoadError(description: "edges \(other) and \(e.label) both feed \(key) — one edge per input, so a bead line has one source")
                }
                fed[key] = e.label
            }
        }
    }

    static func reportEdgeClosure(_ nodes: [Topology.KindNode], _ sc: polarindex.SceneConstants) {
        let at = Dictionary(uniqueKeysWithValues: nodes.map { ($0.id, $0.base) })
        for n in nodes {
            for e in n.edges {
                guard let dst = at[e.target] else { continue }
                let got = polarindex.compose(n.base, e.base, sc)
                if got != dst {
                    FileHandle.standardError.write(Data("loadNetwork: edge \"\(e.label)\" does not close: node \(n.id) index \(n.base) composed with delta \(e.base) gives \(got), but node \(e.target) is at \(dst) — an edge delta must be the exact index difference of its endpoints (target minus source), so the edge is drawn to where the node actually is\n".utf8))
                    return
                }
            }
        }
    }

    public static func loadNetwork(_ scene: URL) throws -> Network {
        try Scenes.oldSequences(scene)
        let constants = try Scenes.loadSceneFrame(scene)
        let nodes = try Topology.loadKindNodes(scene, constants)
        var kinds: [String: NodeKind] = [:]
        for n in nodes {
            guard let k = NodeKind(rawValue: n.type) else {
                throw LoadError(description: "scene names node type \"\(n.type)\" (node \"\(n.id)\"), which no kind builds — NodeKind has no case for it")
            }
            kinds[n.id] = k
        }
        try checkEdges(nodes, kinds)
        reportEdgeClosure(nodes, constants)
        let center = loadSceneSphere(scene)?.center ?? .zero
        let divisor = Scenes.scene(for: scene).clockDivisor
        let (published, publish) = Block.Inbox.makeStream(bufferingPolicy: .unbounded)
        let kindBoxes = nodes.map { _ in NodeRun.inbox(NodeRun.KindMsg.self) }
        let animBoxes = nodes.map { _ in NodeRun.inbox(NodeRun.AnimMsg.self) }
        let geomBoxes = nodes.map { _ in NodeRun.inbox(NodeRun.GeomMsg.self) }
        let index = Dictionary(uniqueKeysWithValues: nodes.enumerated().map { ($1.id, $0) })
        let kindNames = kinds.mapValues(\.rawValue)
        let nodesDir = Files.nodesDir(Scenes.nodesRoot(scene))
        var tasks: [Task<Void, Never>] = []
        for (i, n) in nodes.enumerated() {
            let kind = kinds[n.id]!
            var handles: [String: [String]] = [:]
            for e in n.edges {
                handles[kind.outPort(e.handle)!, default: []].append(e.handle)
            }
            for e in nodes.flatMap(\.edges) where e.target == n.id {
                handles[e.targetPort, default: []].append(e.label)
            }
            handles = handles.mapValues { $0.sorted { $0.utf8.lexicographicallyPrecedes($1.utf8) } }
            let targets = Dictionary(uniqueKeysWithValues: n.edges.map {
                ($0.handle, BeadAnimation.Target(inbox: kindBoxes[index[$0.target]!].1, port: $0.targetPort))
            })
            var partnerIDs = Set(n.edges.map(\.target))
            for m in nodes where m.edges.contains(where: { $0.target == n.id }) {
                partnerIDs.insert(m.id)
            }
            partnerIDs.remove(n.id)
            let partners = Dictionary(uniqueKeysWithValues: partnerIDs.map { ($0, geomBoxes[index[$0]!].1) })
            let geom = NodeRun.GeomTask(node: n, nodeDir: nodesDir.appending(path: n.id, directoryHint: .isDirectory), kinds: kindNames, center: center, constants: constants, inbox: geomBoxes[i].0, toKind: kindBoxes[i].1, toAnim: animBoxes[i].1, publish: publish, partners: partners)
            geom.derive()
            let anim = BeadAnimation.Animation(id: n.id, inbox: animBoxes[i].0, edges: n.edges, targets: targets, publish: publish, clockDivisor: divisor)
            let kt = NodeRun.KindTask(inbox: kindBoxes[i].0, kind: kind.build(n.data), ports: BeadAnimation.Ports(id: n.id, handles: handles, toAnim: animBoxes[i].1, publish: publish))
            tasks.append(Task(priority: .userInitiated) { await kt.run() })
            tasks.append(Task(priority: .userInitiated) { await anim.run() })
            tasks.append(Task { await geom.run() })
        }
        return Network(path: scene, ids: nodes.map(\.id), published: published, kindInboxes: kindBoxes.map(\.1), animInboxes: animBoxes.map(\.1), geomInboxes: Dictionary(uniqueKeysWithValues: nodes.enumerated().map { ($1.id, geomBoxes[$0].1) }), tasks: tasks,
                       edgeEnds: nodes.flatMap { n in n.edges.map { EdgeEnds(src: n.id, dst: $0.target) } })
    }
}
