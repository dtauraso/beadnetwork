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

    struct Refusal: Error, CustomStringConvertible {
        let why: String
        init(_ why: String) { self.why = why }
        var description: String { why }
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

    static func sourceHandle(_ src: RingFiles.Node, _ id: String, _ srcPort: String, broadcast: Bool) -> Result<String, Refusal> {
        let used = src.edges.values.filter { handleIsOn($0.handle, srcPort) }.count
        if broadcast {
            return .success("\(srcPort)\(used)")
        }
        if used > 0 {
            return .failure(Refusal("\(id)'s \(srcPort) is already connected, and it carries one edge"))
        }
        return .success(srcPort)
    }

    static func index(_ i: RingFiles.Index?) -> polarindex.Index? {
        i.map { polarindex.Index(phi: $0.phi, theta: $0.theta, r: $0.r) }
    }

    static func nearest(_ drop: Vectors.Vec3, _ nodes: [String: Block.NodeShown]) -> (id: String, kind: String)? {
        nodes.min { a, b in
            let da = a.value.center.sub(drop).length(), db = b.value.center.sub(drop).length()
            return da != db ? da < db : a.key.utf8.lexicographicallyPrecedes(b.key.utf8)
        }.map { ($0.key, $0.value.kind) }
    }

    static func createNode(_ scene: URL, kind: String, drop: Vectors.Vec3, nodes: [String: Block.NodeShown], center: Vectors.Vec3) throws -> @MainActor () throws -> Void {
        if let why = refuseStructural(scene, kind: kind) { throw Refusal(why) }
        guard NodeKind(rawValue: kind) != nil else { throw Refusal("unknown kind \(kind)") }
        if drop == .zero { throw Refusal("could not resolve where the drop landed") }
        let target = newNodeID(Array(nodes.keys))
        var link: (src: String, handle: String, port: String)?
        if let near = nearest(drop, nodes) {
            let ports = try linkRefusal(near.id, near.kind, kind).get()
            let src = try RingFiles.readNode(scene, near.id)
            link = (near.id, try sourceHandle(src, near.id, ports.srcPort, broadcast: ports.broadcast).get(), ports.targetPort)
        }
        let sc = try RingFiles.get(RingFiles.sceneFile(scene), as: RingFiles.SceneFile.self).constants()
        let off = drop.sub(center)
        let d = Camera.worldDirToAngles(off)
        let idx = polarindex.measureIndex(polar.Polar(r: off.length(), phi: d.phi, theta: d.theta), sc)
        return {
            if let link {
                guard let a = index(try RingFiles.readNode(scene, link.src).file.index) else {
                    throw Refusal("could not read the index of \(link.src)")
                }
                let o = polarindex.delta(idx, a)
                let edge = RingFiles.EdgeFile(target: target, handle: link.handle, targetPort: link.port, offset: RingFiles.Index(phi: o.phi, theta: o.theta, r: o.r))
                try RingFiles.put(RingFiles.edgeFile(scene, link.src, "\(link.src)To\(target)"), edge)
            }
            try RingFiles.put(RingFiles.nodeFile(scene, target), RingFiles.NodeFile(kind: kind, index: RingFiles.Index(phi: idx.phi, theta: idx.theta, r: idx.r)))
        }
    }
}
