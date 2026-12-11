import Foundation

extension Dispatch {
    struct EdgePorts {
        var srcPort: String
        var targetPort: String
        var broadcast: Bool
    }

    static func firstPort(_ kind: String, _ dir: NodeKind.Dir) -> String? {
        NodeKind(rawValue: kind)?.ports.first { $0.dir == dir }?.name
    }

    static func linkRefusal(_ src: String, _ srcKind: String?, _ kind: String) -> Result<EdgePorts, Refusal> {
        guard let targetPort = firstPort(kind, .in) else {
            return .failure(Refusal("\(kind) takes no input, so nothing can connect to it"))
        }
        guard let srcKind else {
            return .failure(Refusal("no geometry for \(src)"))
        }
        if let out = firstPort(srcKind, .out) {
            return .success(EdgePorts(srcPort: out, targetPort: targetPort, broadcast: false))
        }
        if let out = firstPort(srcKind, .broadcast) {
            return .success(EdgePorts(srcPort: out, targetPort: targetPort, broadcast: true))
        }
        return .failure(Refusal("\(srcKind) has no output to connect from"))
    }

    struct Refusal: Error {
        let why: String
        init(_ why: String) { self.why = why }
    }

    static func handleIsOn(_ handle: String, _ srcPort: String) -> Bool {
        if handle == srcPort {
            return true
        }
        guard handle.hasPrefix(srcPort) else {
            return false
        }
        let rest = handle.dropFirst(srcPort.count)
        return !rest.isEmpty && rest.allSatisfy { $0 >= "0" && $0 <= "9" }
    }

    static func sourceHandle(_ root: URL, _ src: String, _ srcPort: String, broadcast: Bool) -> Result<String, Refusal> {
        let edges = Files.nodeDir(root, src).appending(path: "edges", directoryHint: .isDirectory)
        let labels = (try? FileManager.default.contentsOfDirectory(atPath: edges.path)) ?? []
        let used = labels.filter { label in
            let h = Files.read(edges.appending(path: "\(label)/source-handle.bin"), as: String.self) ?? ""
            return handleIsOn(h, srcPort)
        }.count
        if broadcast {
            return .success("\(srcPort)\(used)")
        }
        if used > 0 {
            return .failure(Refusal("\(src)'s \(srcPort) is already connected, and it carries one edge"))
        }
        return .success(srcPort)
    }

    static func readIndex(_ root: URL, _ id: String) -> polarindex.Index? {
        let base = Files.baseDir(Files.nodeDir(root, id))
        guard let phi = Files.read(base.appending(path: Files.fileIndexPhi), as: Int.self),
              let theta = Files.read(base.appending(path: Files.fileIndexTheta), as: Int.self),
              let r = Files.read(base.appending(path: Files.fileIndexR), as: Int.self) else { return nil }
        return polarindex.Index(phi: phi, theta: theta, r: r)
    }

    static func writeEdge(_ root: URL, _ src: String, _ handle: String, _ target: String, _ targetPort: String, _ delta: polarindex.Offset) throws {
        let dir = Files.nodeDir(root, src).appending(path: "edges/\(src)To\(target)", directoryHint: .isDirectory)
        try Files.writeAtomic(dir.appending(path: "source-handle.bin"), handle)
        try Files.writeAtomic(dir.appending(path: "target.bin"), target)
        try Files.writeAtomic(dir.appending(path: "target-handle.bin"), targetPort)
        try Files.writeAtomic(dir.appending(path: "kind.bin"), "chain")
        try Files.writeAtomic(dir.appending(path: "delta-index-phi.bin"), delta.phi)
        try Files.writeAtomic(dir.appending(path: "delta-index-theta.bin"), delta.theta)
        try Files.writeAtomic(dir.appending(path: "delta-index-r.bin"), delta.r)
        if let d = Files.readDragIndex(root, src), d.phi != 0 || d.theta != 0 || d.r != 0 {
            let drag = Files.nodeDir(root, src).appending(path: "drag/edges/\(src)To\(target)", directoryHint: .isDirectory)
            try FileManager.default.createDirectory(at: drag, withIntermediateDirectories: true)
            try Files.writeAtomic(drag.appending(path: "index-phi.bin"), -d.phi)
            try Files.writeAtomic(drag.appending(path: "index-theta.bin"), -d.theta)
            try Files.writeAtomic(drag.appending(path: "index-r.bin"), -d.r)
        }
    }

    static func nearest(_ drop: Vectors.Vec3, _ nodes: [String: Block.NodeShown]) -> (id: String, kind: String)? {
        nodes.min { a, b in
            let da = a.value.center.sub(drop).length(), db = b.value.center.sub(drop).length()
            return da != db ? da < db : a.key.utf8.lexicographicallyPrecedes(b.key.utf8)
        }.map { ($0.key, $0.value.kind) }
    }

    static func createNode(_ scene: URL, kind: String, drop: Vectors.Vec3, nodes: [String: Block.NodeShown], center: Vectors.Vec3) -> String? {
        if let why = refuseStructural(scene, kind: kind) { return why }
        guard NodeKind(rawValue: kind) != nil else { return "unknown kind \(kind)" }
        if drop == .zero { return "could not resolve where the drop landed" }
        let root = Scenes.nodesRoot(scene)
        let target = newNodeID(root)
        var link: (src: String, handle: String, port: String)?
        if let near = nearest(drop, nodes) {
            let ports: EdgePorts
            switch linkRefusal(near.id, near.kind, kind) {
            case .success(let p): ports = p
            case .failure(let r): return r.why
            }
            switch sourceHandle(root, near.id, ports.srcPort, broadcast: ports.broadcast) {
            case .success(let h): link = (near.id, h, ports.targetPort)
            case .failure(let r): return r.why
            }
        }
        let sc: polarindex.SceneConstants
        do {
            sc = try Scenes.loadSceneFrame(scene)
        } catch {
            return "could not load scene constants: \(error)"
        }
        let off = drop.sub(center)
        let d = Camera.worldDirToAngles(off)
        let p = polar.Polar(r: off.length(), phi: d.phi, theta: d.theta)
        do {
            try Files.writeNewNodeFiles(root, target, kind, p, sc)
        } catch {
            return "could not write node \(target): \(error)"
        }
        var edges = countEdgeFiles(root)
        if let link {
            guard let a = readIndex(root, link.src), let b = readIndex(root, target) else {
                return "could not read the indices of \(link.src) and \(target)"
            }
            do {
                try writeEdge(root, link.src, link.handle, target, link.port, polarindex.delta(b, a))
            } catch {
                return "could not write edge \(link.src)->\(target): \(error)"
            }
            edges += 1
        }
        do {
            try writeCounts(scene, nodes: largestNodeID(root), edges: edges)
        } catch {
            return "could not update the counts: \(error)"
        }
        return nil
    }
}
