import Foundation

extension Topology {
    public struct KindData: Sendable, Hashable {
        public var initList: [Int] = []
        public var repeats = false
        public var held: Int?
    }

    public struct KindNode: Sendable, Hashable {
        public var id: String
        public var type: String
        public var base: polarindex.Index
        public var drag: polarindex.Offset
        public var edges: [EdgeTable.Edge]
        public var data: KindData
    }

    static func kindNodes(_ doc: RingFiles.Doc, _ sc: polarindex.SceneConstants) throws -> [KindNode] {
        let ids = doc.nodes.keys.sorted { $0.utf8.lexicographicallyPrecedes($1.utf8) }
        _ = try validateNodeIDs(ids)
        return try ids.map { id in
            let n = doc.nodes[id]!
            guard let at = n.file.index else {
                throw LoadError(description: "kindNodes: node \"\(id)\" has no index — a bead node stands at a lattice index, and has nowhere to stand without one")
            }
            let edges = n.edges.sorted { $0.key.utf8.lexicographicallyPrecedes($1.key.utf8) }.map { label, e in
                EdgeTable.Edge(label: label, source: id, handle: e.handle, target: e.target, targetPort: e.targetPort,
                               base: polarindex.Offset(phi: e.offset.phi, theta: e.offset.theta, r: e.offset.r), drag: polarindex.Offset())
            }
            return KindNode(id: id, type: n.file.kind,
                            base: polarindex.canonical(polarindex.Index(phi: at.phi, theta: at.theta, r: at.r), sc),
                            drag: polarindex.Offset(), edges: edges,
                            data: KindData(initList: n.sends, repeats: n.file.repeats ?? false, held: n.file.held))
        }
    }
}
