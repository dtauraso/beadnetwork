import Foundation

public enum EdgeTable {
    public struct LoadError: Error, CustomStringConvertible {
        public let description: String
    }

    public struct Edge: Sendable, Hashable {
        public var label: String
        public var source: String
        public var handle: String
        public var target: String
        public var targetPort: String
        public var base: polarindex.Offset
        public var drag: polarindex.Offset

        public var delta: polarindex.Offset { polarindex.sum(base, drag) }
    }

    static func offset(_ dir: URL, _ prefix: String) -> polarindex.Offset? {
        guard let phi = Files.read(dir.appending(path: "\(prefix)index-phi.bin"), as: Int.self),
              let theta = Files.read(dir.appending(path: "\(prefix)index-theta.bin"), as: Int.self),
              let r = Files.read(dir.appending(path: "\(prefix)index-r.bin"), as: Int.self) else { return nil }
        return polarindex.Offset(phi: phi, theta: theta, r: r)
    }

    public static func read(_ nodeDir: URL, _ source: String) throws -> [Edge] {
        let edgesDir = nodeDir.appending(path: "edges", directoryHint: .isDirectory)
        let labels = ((try? FileManager.default.contentsOfDirectory(atPath: edgesDir.path)) ?? [])
            .sorted { $0.utf8.lexicographicallyPrecedes($1.utf8) }
        return try labels.map { label in
            let dir = edgesDir.appending(path: label, directoryHint: .isDirectory)
            guard let handle = Files.read(dir.appending(path: "source-handle.bin"), as: String.self),
                  let target = Files.read(dir.appending(path: "target.bin"), as: String.self),
                  let port = Files.read(dir.appending(path: "target-handle.bin"), as: String.self) else {
                throw LoadError(description: "EdgeTable.read: edge \(label) of node \(source) lacks source-handle.bin, target.bin or target-handle.bin")
            }
            guard let base = offset(dir, "delta-") else {
                throw LoadError(description: "EdgeTable.read: edge \(label) of node \(source) has no delta-index-{phi,theta,r}.bin — the source keeps its vector to the target there, and has no target to aim at without it")
            }
            let drag = offset(nodeDir.appending(path: "drag/edges/\(label)", directoryHint: .isDirectory), "") ?? polarindex.Offset()
            return Edge(label: label, source: source, handle: handle, target: target, targetPort: port, base: base, drag: drag)
        }
    }
}
