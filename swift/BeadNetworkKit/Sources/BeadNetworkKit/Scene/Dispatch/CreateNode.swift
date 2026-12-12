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

    static func sourceHandle(_ src: Package.Node?, _ id: String, _ srcPort: String, broadcast: Bool) -> Result<String, Refusal> {
        let used = (src?.edges.values ?? [:].values).filter { handleIsOn($0.handle, srcPort) }.count
        if broadcast {
            return .success("\(srcPort)\(used)")
        }
        if used > 0 {
            return .failure(Refusal("\(id)'s \(srcPort) is already connected, and it carries one edge"))
        }
        return .success(srcPort)
    }

    static func index(_ i: Package.Index?) -> polarindex.Index? {
        i.map { polarindex.Index(phi: $0.phi, theta: $0.theta, r: $0.r) }
    }

    static func nearest(_ drop: Vectors.Vec3, _ nodes: [String: Block.NodeShown]) -> (id: String, kind: String)? {
        nodes.min { a, b in
            let da = a.value.center.sub(drop).length(), db = b.value.center.sub(drop).length()
            return da != db ? da < db : a.key.utf8.lexicographicallyPrecedes(b.key.utf8)
        }.map { ($0.key, $0.value.kind) }
    }

    @MainActor
    static func createNode(_ live: Package.Live, kind: String, drop: Vectors.Vec3, nodes: [String: Block.NodeShown], center: Vectors.Vec3) -> String? {
        if let why = refuseStructural(live.url, kind: kind) { return why }
        guard NodeKind(rawValue: kind) != nil else { return "unknown kind \(kind)" }
        if drop == .zero { return "could not resolve where the drop landed" }
        let doc = live.doc
        let target = newNodeID(doc.nodes)
        var link: (src: String, handle: String, port: String)?
        if let near = nearest(drop, nodes) {
            let ports: EdgePorts
            switch linkRefusal(near.id, near.kind, kind) {
            case .success(let p): ports = p
            case .failure(let r): return r.why
            }
            switch sourceHandle(doc.nodes[near.id], near.id, ports.srcPort, broadcast: ports.broadcast) {
            case .success(let h): link = (near.id, h, ports.targetPort)
            case .failure(let r): return r.why
            }
        }
        let sc: polarindex.SceneConstants
        do {
            sc = try Scenes.frame(doc.scene)
        } catch {
            return "could not load scene constants: \(error)"
        }
        let off = drop.sub(center)
        let d = Camera.worldDirToAngles(off)
        let idx = polarindex.measureIndex(polar.Polar(r: off.length(), phi: d.phi, theta: d.theta), sc)
        var edge: Package.EdgeFile?
        if let link {
            guard let a = index(doc.nodes[link.src]?.file.index) else {
                return "could not read the index of \(link.src)"
            }
            let o = polarindex.delta(idx, a)
            edge = Package.EdgeFile(target: target, handle: link.handle, targetPort: link.port, offset: Package.Index(phi: o.phi, theta: o.theta, r: o.r))
        }
        live.edit { d in
            var n = Package.Node()
            n.file.kind = kind
            n.file.index = Package.Index(phi: idx.phi, theta: idx.theta, r: idx.r)
            d.nodes[target] = n
            if let link, let edge {
                d.nodes[link.src]?.edges["\(link.src)To\(target)"] = edge
            }
        }
        return nil
    }
}
