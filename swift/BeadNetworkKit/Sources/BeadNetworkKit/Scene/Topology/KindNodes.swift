import Foundation

extension Topology {
    public struct KindData: Sendable, Hashable {
        public var initList: [Int] = []
        public var repeats = false
        public var held: Int?
        public var sendRules: [String: String] = [:]
    }

    public struct KindNode: Sendable, Hashable {
        public var id: String
        public var type: String
        public var base: polarindex.Index
        public var drag: polarindex.Offset
        public var edges: [EdgeTable.Edge]
        public var data: KindData
    }

    static func readData(_ nodeDir: URL) -> KindData {
        let data = nodeDir.appending(path: "data", directoryHint: .isDirectory)
        let initDir = data.appending(path: "init", directoryHint: .isDirectory)
        let names = (try? FileManager.default.contentsOfDirectory(atPath: initDir.path)) ?? []
        let ordered = names.compactMap { n -> (Int, String)? in
            guard n.hasSuffix(".bin"), let i = Int(n.dropLast(4)) else { return nil }
            return (i, n)
        }.sorted { $0.0 < $1.0 }
        let rulesDir = data.appending(path: "send-rules", directoryHint: .isDirectory)
        var rules: [String: String] = [:]
        for n in (try? FileManager.default.contentsOfDirectory(atPath: rulesDir.path)) ?? [] where n.hasSuffix(".bin") {
            rules[String(n.dropLast(4))] = Files.read(rulesDir.appending(path: n), as: String.self) ?? ""
        }
        return KindData(
            initList: ordered.compactMap { Files.read(initDir.appending(path: $0.1), as: Int.self) },
            repeats: Files.read(data.appending(path: "repeat.bin"), as: Bool.self) ?? false,
            held: Files.read(data.appending(path: "state/held.bin"), as: Int.self),
            sendRules: rules)
    }

    public static func loadKindNodes(_ root: URL, _ sc: polarindex.SceneConstants) throws -> [KindNode] {
        let nodesDir = Files.nodesDir(Scenes.nodesRoot(root))
        let ids = try dirNames(nodesDir) ?? []
        _ = try validateNodeIDs(ids)
        return try ids.map { id in
            let nodeDir = nodesDir.appending(path: id, directoryHint: .isDirectory)
            let (drag, base) = Files.placeDirs(nodeDir)
            guard let type = Files.read(base.appending(path: Files.fileType), as: String.self) else {
                throw LoadError(description: "loadKindNodes: node \"\(id)\" has no \(Files.fileType)")
            }
            guard let at = EdgeTable.offset(base, "") else {
                throw LoadError(description: "loadKindNodes: node \"\(id)\" has no base/index-{phi,theta,r}.bin — a bead node stands at a lattice index, and has nowhere to stand without one")
            }
            return KindNode(
                id: id, type: type,
                base: polarindex.canonical(polarindex.Index(phi: at.phi, theta: at.theta, r: at.r), sc),
                drag: EdgeTable.offset(drag, "") ?? polarindex.Offset(),
                edges: try EdgeTable.read(nodeDir, id),
                data: readData(nodeDir))
        }
    }
}
