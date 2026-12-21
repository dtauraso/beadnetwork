import Foundation

extension Scenes {
    static func goV(_ d: Double) -> String {
        d.rounded() == d && abs(d) < 1e21 ? String(Int64(d)) : String(d)
    }

    public static func frame(_ f: Package.SceneFile) throws -> polarindex.SceneConstants {
        if f.constantR == 0 || f.maxIndexPhi <= 0 || f.maxIndexTheta <= 0 {
            throw SceneError(description: "scene.json: constantR is zero, or maxIndexPhi/maxIndexTheta is not a positive step count")
        }
        return polarindex.SceneConstants(constantR: f.constantR, maxIndexPhi: f.maxIndexPhi, maxIndexTheta: f.maxIndexTheta)
    }

    public static func checkBeadGrid(_ c: polarindex.SceneConstants) throws {
        if c.maxIndexPhi % 2 != 0 || c.maxIndexTheta % 2 != 0 {
            throw SceneError(description: "scene.json: maxIndexPhi=\(c.maxIndexPhi) maxIndexTheta=\(c.maxIndexTheta) must be EVEN — a half turn is maxIndex/2 steps, and an odd ring has no exact half")
        }
        if abs(c.constantR - lattice.slotR) > 1e-9 {
            throw SceneError(description: "scene.json: constantR=\(goV(c.constantR)) is not lattice.SlotR=\(goV(lattice.slotR)) — one radial index IS one slot, so the scene grid and the bead lattice are the same grid; a scene whose every node has an `at` polar is on its own frame and skips this")
        }
    }
}

extension Startup {
    public static func sphere(_ f: Package.SceneFile) -> SceneSphere? {
        f.sphere.map { SceneSphere(center: Link.Vec3($0.x, $0.y, $0.z), radius: $0.radius) }
    }

    public static func isNetwork(_ doc: Package.Doc) -> Bool {
        doc.nodes.values.contains { $0.file.kind != "PhiTheta" }
    }

    public static func tickMs(_ f: Package.SceneFile) -> Int { max(1, f.tickMs ?? clock.msPerTick) }
}

extension Topology {
    static func sortedIDs(_ nodes: [String: Package.Node]) -> [String] {
        nodes.keys.sorted { $0.utf8.lexicographicallyPrecedes($1.utf8) }
    }

    public static func spec(_ doc: Package.Doc, top: Int) throws -> Spec {
        var spec = Spec()
        let nodes = doc.nodes(top)
        let ids = sortedIDs(nodes)
        spec.rowCount = try validateNodeIDs(ids)
        spec.constants = try Scenes.frame(doc.scene)
        spec.rho = doc.scene.rho
        var placed = !ids.isEmpty
        for id in ids {
            let f = nodes[id]!.file
            let at = f.at.map { Links.PolarCounts(phi: $0.phi, theta: $0.theta, r: $0.r) }
            if at == nil {
                placed = false
            }
            let ref = f.ref.map { Links.Ref(phi: $0.phi, theta: $0.theta, s: $0.s) } ?? Links.Ref()
            spec.nodes.append(Node(id: id, type: f.kind, at: at, ref: ref))
            for (from, l) in nodes[id]!.links.sorted(by: { $0.key.utf8.lexicographicallyPrecedes($1.key.utf8) }) {
                let link = Link.Link(from: from, to: id, delta: Link.Sum(phi: l.phi, theta: l.theta, r: l.r, s: l.s), chainedFrom: l.chainedFrom, place: l.place)
                spec.links.append(link)
                if f.selected == from {
                    spec.selected[id] = link.name
                }
            }
        }
        if !placed {
            try Scenes.checkBeadGrid(spec.constants)
        }
        return spec
    }

    public static func kindNodes(_ doc: Package.Doc, _ sc: polarindex.SceneConstants) throws -> [KindNode] {
        let ids = sortedIDs(doc.nodes)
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
