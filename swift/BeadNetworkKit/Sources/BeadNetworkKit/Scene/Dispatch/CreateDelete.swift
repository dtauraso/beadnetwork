import Foundation

enum Dispatch {
    static let kindPhiTheta = "PhiTheta"

    static func nodeIDs(_ root: URL) -> [Int] {
        let names = (try? FileManager.default.contentsOfDirectory(atPath: Files.nodesDir(root).path)) ?? []
        return names.compactMap { Int($0) }.sorted()
    }

    static func largestNodeID(_ root: URL) -> Int { nodeIDs(root).last ?? 0 }

    static func newNodeID(_ root: URL) -> String { String(largestNodeID(root) + 1) }

    static func countEdgeFiles(_ root: URL) -> Int {
        nodeIDs(root).reduce(0) { total, id in
            let dir = Files.nodeDir(root, String(id)).appending(path: "edges", directoryHint: .isDirectory)
            return total + ((try? FileManager.default.contentsOfDirectory(atPath: dir.path))?.count ?? 0)
        }
    }

    static func writeCounts(_ scene: URL, nodes: Int, edges: Int) throws {
        let dir = scene.appending(path: "counts", directoryHint: .isDirectory)
        try Files.writeAtomic(dir.appending(path: "nodes.bin"), nodes)
        try Files.writeAtomic(dir.appending(path: "edges.bin"), edges)
    }

    static func refuseStructural(_ scene: URL, kind: String?) -> String? {
        let s = Scenes.scene(for: scene)
        if !s.editable { return "this scene does not take structural edits" }
        if let kind, !s.kinds.isEmpty, !s.kinds.contains(kind) { return "this scene does not take \(kind) nodes" }
        return nil
    }

    static func addLinkNode(_ scene: URL, at: Links.Place) -> String? {
        if let why = refuseStructural(scene, kind: kindPhiTheta) { return why }
        let root = Scenes.nodesRoot(scene)
        let id = newNodeID(root)
        do {
            try Files.writeNewPlaceNode(root, id, kindPhiTheta, at)
        } catch {
            return "could not write node \(id): \(error)"
        }
        do {
            try writeCounts(scene, nodes: largestNodeID(root), edges: countEdgeFiles(root))
        } catch {
            return "could not update the counts: \(error)"
        }
        return nil
    }

    static func removeEdgesTo(_ root: URL, _ id: String) throws {
        let fm = FileManager.default
        for n in nodeIDs(root).map(String.init) {
            let node = Files.nodeDir(root, n)
            let edges = node.appending(path: "edges", directoryHint: .isDirectory)
            for label in (try? fm.contentsOfDirectory(atPath: edges.path)) ?? [] {
                let dir = edges.appending(path: label, directoryHint: .isDirectory)
                guard Files.read(dir.appending(path: "target.bin"), as: String.self) == id else { continue }
                try fm.removeItem(at: dir)
                let drag = node.appending(path: "drag/edges/\(label)", directoryHint: .isDirectory)
                if fm.fileExists(atPath: drag.path) {
                    try fm.removeItem(at: drag)
                }
            }
        }
    }

    static func deleteNode(_ scene: URL, _ id: String) -> String? {
        if let why = refuseStructural(scene, kind: nil) { return why }
        let root = Scenes.nodesRoot(scene)
        do {
            try Files.removeNodeDir(root, id)
        } catch {
            return "could not remove node \(id): \(error)"
        }
        do {
            try removeEdgesTo(root, id)
        } catch {
            return "could not remove edges into \(id): \(error)"
        }
        do {
            try writeCounts(scene, nodes: largestNodeID(root), edges: countEdgeFiles(root))
        } catch {
            return "could not update the counts: \(error)"
        }
        return nil
    }

    static func removeLinkNode(_ scene: URL, _ id: String, others: [String]) -> String? {
        if let why = refuseStructural(scene, kind: nil) { return why }
        let root = Scenes.nodesRoot(scene)
        for other in others where other != id {
            do {
                try Store.removeLinksTo(Files.nodeDir(root, other), from: id)
            } catch {
                return "could not remove \(id)→\(other): \(error)"
            }
        }
        do {
            try Files.removeNodeDir(root, id)
        } catch {
            return "could not remove node \(id): \(error)"
        }
        do {
            try writeCounts(scene, nodes: largestNodeID(root), edges: countEdgeFiles(root))
        } catch {
            return "could not update the counts: \(error)"
        }
        return nil
    }
}
