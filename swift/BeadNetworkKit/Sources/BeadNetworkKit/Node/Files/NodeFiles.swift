import Foundation

extension Files {
    public static let fileType = "type.bin"
    public static let fileGate = "gate.bin"
    public static let fileIndexPhi = "index-phi.bin"
    public static let fileIndexTheta = "index-theta.bin"
    public static let fileIndexR = "index-r.bin"
    public static let fileAtPhi = "at-phi.bin"
    public static let fileAtTheta = "at-theta.bin"
    public static let fileAtR = "at-r.bin"
    public static let fileS = "s.bin"
    public static let fileRefPhi = "ref-phi.bin"
    public static let fileRefTheta = "ref-theta.bin"
    public static let fileRefS = "ref-s.bin"
    public static let fileTiltIdx = "top-tilt-vector-phi-idx.bin"

    public struct UnsafeID: Error, CustomStringConvertible {
        public let description: String
    }

    public static func nodesDir(_ root: URL) -> URL { root.appending(path: "nodes", directoryHint: .isDirectory) }

    public static func nodeDir(_ root: URL, _ id: String) -> URL {
        nodesDir(root).appending(path: id, directoryHint: .isDirectory)
    }

    public static func baseDir(_ nodeDir: URL) -> URL { nodeDir.appending(path: "base", directoryHint: .isDirectory) }

    static func dragDir(_ root: URL, _ id: String) -> URL {
        nodeDir(root, id).appending(path: "drag", directoryHint: .isDirectory)
    }

    public static func placeDirs(_ nodeDir: URL) -> (drag: URL, base: URL) {
        (nodeDir.appending(path: "drag", directoryHint: .isDirectory), baseDir(nodeDir))
    }

    public struct DragIndex: Sendable, Hashable {
        public var phi = 0
        public var theta = 0
        public var r = 0
        public var topTiltVectorPhiIdx: Int32 = 0

        public init(phi: Int = 0, theta: Int = 0, r: Int = 0, topTiltVectorPhiIdx: Int32 = 0) {
            self.phi = phi
            self.theta = theta
            self.r = r
            self.topTiltVectorPhiIdx = topTiltVectorPhiIdx
        }
    }

    public static func readDragIndex(_ root: URL, _ id: String) -> DragIndex? {
        let dir = dragDir(root, id)
        var ok = false
        func read(_ name: String) -> Int {
            guard let v = Files.read(dir.appending(path: name), as: Int.self) else { return 0 }
            ok = true
            return v
        }
        let d = DragIndex(phi: read(fileIndexPhi), theta: read(fileIndexTheta), r: read(fileIndexR),
                          topTiltVectorPhiIdx: Int32(truncatingIfNeeded: read(fileTiltIdx)))
        return ok ? d : nil
    }

    public static func writeDragIndex(_ root: URL, _ id: String, _ d: DragIndex) throws {
        if id.isEmpty || id == "." || id == ".." || id.contains("/") || id.contains("\\") {
            throw UnsafeID(description: "unsafe node id \"\(id)\"")
        }
        let dir = dragDir(root, id)
        for (name, v) in [(fileIndexPhi, d.phi), (fileIndexTheta, d.theta), (fileIndexR, d.r), (fileTiltIdx, Int(d.topTiltVectorPhiIdx))] {
            try writeAtomicIfChanged(dir.appending(path: name), v)
        }
    }

    public static func writeNewNodeFiles(_ root: URL, _ id: String, _ kind: String, _ p: polar.Polar, _ sc: polarindex.SceneConstants) throws {
        try FileManager.default.createDirectory(at: nodeDir(root, id).appending(path: "edges"), withIntermediateDirectories: true)
        let idx = polarindex.measureIndex(p, sc)
        let base = baseDir(nodeDir(root, id))
        try writeAtomic(base.appending(path: fileType), kind)
        for (name, v) in [(fileIndexPhi, idx.phi), (fileIndexTheta, idx.theta), (fileIndexR, idx.r)] {
            try writeAtomic(base.appending(path: name), v)
        }
    }

    public static func writeNewPlaceNode(_ root: URL, _ id: String, _ kind: String, _ p: polarindex.Place) throws {
        let base = baseDir(nodeDir(root, id))
        try writeAtomic(base.appending(path: fileType), kind)
        for (name, v) in [(fileAtR, p.r), (fileAtPhi, p.phi), (fileAtTheta, p.theta)] {
            try writeAtomic(base.appending(path: name), v)
        }
    }

    public static func removeNodeDir(_ root: URL, _ id: String) throws {
        let dir = nodeDir(root, id)
        guard FileManager.default.fileExists(atPath: dir.path) else { return }
        try FileManager.default.removeItem(at: dir)
    }
}
